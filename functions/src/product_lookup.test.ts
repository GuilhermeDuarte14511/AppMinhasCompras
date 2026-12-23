import assert from "node:assert/strict";
import test from "node:test";
import {createProductLookupHandler, mapReferencePrices, safePhotoUrl} from "./product_lookup";

const gtin = "7898067340404";
const offProduct = {code: gtin, product_name: "Pão de alho", brands: "Santa Massa", quantity: "400 g", image_front_url: "https://images.openfoodfacts.org/example.jpg"};
const credentials = {username: "test-user", password: "test-password"};

void test("primary lookup preserves photo and package, without a purchase price", async () => {
  const calls: string[] = [];
  const handler = createProductLookupHandler({
    getKodebarKey: () => "test-key", getGtinCredentials: () => credentials,
    fetchImpl: async (url) => {
      await Promise.resolve();
      calls.push((url instanceof Request ? url.url : url.toString()));
      return (url instanceof Request ? url.url : url.toString()).includes("/prices?") ? Response.json({items: []}) : Response.json({status: 1, product: offProduct});
    },
  });
  const result = await handler({gtin});
  assert.equal(result.product?.name, "Pão de alho");
  assert.equal(result.product?.quantity, "400 g");
  assert.equal(result.product?.photo?.sourceName, "Open Food Facts");
  assert.equal("unitPrice" in (result.product ?? {}), false);
  assert.equal(calls.some((url) => url.includes("kodebar")), false);
});

void test("missing primary product falls back to Kodebar with key only in header", async () => {
  const handler = createProductLookupHandler({
    getKodebarKey: () => "test-key", getGtinCredentials: () => credentials,
    fetchImpl: async (url, init) => {
      await Promise.resolve();
      if ((url instanceof Request ? url.url : url.toString()).includes("kodebar")) {
        assert.equal(new Headers(init?.headers).get("X-API-Key"), "test-key");
        assert.equal((url instanceof Request ? url.url : url.toString()).includes("test-key"), false);
        return Response.json({gtin, nome: "Pão de Alho Santa Massa Tradicional 400g", thumbnail: "https://pub-example.r2.dev/product.jpg"});
      }
      return Response.json((url instanceof Request ? url.url : url.toString()).includes("/prices?") ? {items: []} : {status: 0});
    },
  });
  const result = await handler({gtin});
  assert.equal(result.product?.source, "kodebar");
  assert.equal(JSON.stringify(result).includes("test-key"), false);
});

void test("Kodebar failure falls back to GTIN v3 OAuth and exact barcode endpoint", async () => {
  const handler = createProductLookupHandler({
    getKodebarKey: () => "test-key", getGtinCredentials: () => credentials,
    fetchImpl: async (url, init) => {
      await Promise.resolve();
      const address = (url instanceof Request ? url.url : url.toString());
      if (address.includes("/oauth/token")) {
        assert.equal(init?.method, "POST");
        assert.equal(new Headers(init?.headers).get("Authorization"), `Basic ${Buffer.from("test-user:test-password").toString("base64")}`);
        return Response.json({access_token: "test-access", expires_in: 3600});
      }
      if (address.includes(`/api/v3/gtin/${gtin}`)) {
        assert.equal(new Headers(init?.headers).get("Authorization"), "Bearer test-access");
        return Response.json({ean: gtin, nome_acento: "PAO ALHO STA MASSA 400G", marca: "Santa Massa", link_foto: `https://gtin.rscsistemas.com.br/api/v3/gtin/${gtin}/image`});
      }
      if (address.includes("kodebar")) return new Response("private upstream error", {status: 429});
      return Response.json(address.includes("/prices?") ? {items: []} : {status: 0});
    },
  });
  assert.equal((await handler({gtin})).product?.source, "gtin");
});

void test("enriches a primary product missing its photo without replacing its name", async () => {
  const handler = createProductLookupHandler({
    getKodebarKey: () => "test-key", getGtinCredentials: () => credentials,
    fetchImpl: (url) => {
      const address = url instanceof Request ? url.url : url.toString();
      return Promise.resolve(address.includes("kodebar") ? Response.json({gtin, nome: "PAO ALHO", thumbnail: "https://pub-example.r2.dev/product.jpg"}) : Response.json(address.includes("/prices?") ? {items: []} : {status: 1, product: {...offProduct, image_front_url: null}}));
    },
  });
  const result = await handler({gtin});
  assert.equal(result.product?.name, "Pão de alho");
  assert.equal(result.product?.photo?.sourceName, "Kodebar");
});

void test("authentication failures do not leak credentials or block a null result", async () => {
  const handler = createProductLookupHandler({getKodebarKey: () => "secret-key", getGtinCredentials: () => credentials, fetchImpl: () => Promise.resolve(new Response("private secret-key test-password", {status: 401}))});
  const result = await handler({gtin});
  assert.deepEqual(result, {product: null});
});

void test("invalid GTIN is rejected before network calls", async () => {
  const handler = createProductLookupHandler({getKodebarKey: () => "", getGtinCredentials: () => credentials, fetchImpl: async () => {await Promise.resolve(); throw new Error("Network must not be called");}});
  await assert.rejects(handler({gtin: "7898067340405"}));
});

void test("does not accept product metadata for another barcode", async () => {
  const handler = createProductLookupHandler({getKodebarKey: () => "", getGtinCredentials: () => ({username: "", password: ""}), fetchImpl: () => Promise.resolve(Response.json({status: 1, product: {...offProduct, code: "7891000100103"}}))});
  assert.deepEqual(await handler({gtin}), {product: null});
});

void test("Open Prices preserves units in dated BRL references, never personal history", () => {
  const result = mapReferencePrices({items: [
    {id: 123, product_code: gtin, price: 12.9, currency: "BRL", date: "2026-10-14", price_per: "UNIT"},
    {id: 124, product_code: gtin, price: 2, currency: "EUR", date: "2026-10-14", price_per: "UNIT"},
    {id: 125, product_code: "7891000100103", price: 8, currency: "BRL", date: "2026-10-14", price_per: "UNIT"},
    {id: 126, product_code: gtin, price: 30, currency: "BRL", date: "2026-10-14", price_per: "KILOGRAM"},
  ]}, gtin);
  assert.equal(result.length, 2);
  assert.equal(result[1]?.pricePer, "KILOGRAM");
  assert.equal(result[0]?.price, 12.9);
  assert.equal(result[0]?.observedAt, "2026-10-14");
  assert.equal(result[0]?.sourceUrl, "https://prices.openfoodfacts.org/prices/123");
});

void test("photo URLs forbid private hosts, credentials, SVG, and non-HTTPS", () => {
  for (const url of ["http://images.openfoodfacts.org/test.jpg", "https://127.0.0.1/a.jpg", "https://metadata.google.internal/a.jpg", "https://user:secret@images.openfoodfacts.org/a.jpg", "https://images.openfoodfacts.org/test.svg", "https://evil.example/a.jpg"]) assert.equal(safePhotoUrl(url), null);
  assert.equal(safePhotoUrl("https://images.openfoodfacts.org/a.jpg"), "https://images.openfoodfacts.org/a.jpg");
});

void test("cache hit avoids all provider calls", async () => {
  const handler = createProductLookupHandler({getKodebarKey: () => "", getGtinCredentials: () => credentials, readCache: () => Promise.resolve({hit: true, product: null}), fetchImpl: async () => {await Promise.resolve(); throw new Error("Unexpected request");}});
  assert.deepEqual(await handler({gtin}), {product: null});
});
