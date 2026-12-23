import assert from "node:assert/strict";
import test from "node:test";
import {cacheProductPhoto} from "./product_photo_cache";

const photo = {url: "https://images.openfoodfacts.org/a.jpg", sourceName: "Open Food Facts", sourceUrl: "https://world.openfoodfacts.org/product/7898067340404"};
void test("caches only bounded raster images and preserves attribution", async () => {
  const result = await cacheProductPhoto(photo, "7898067340404", async (path, bytes, contentType) => {
    await Promise.resolve();
    assert.match(path, /^product_photos\/7898067340404\/[a-f0-9]+\.jpg$/);
    assert.equal(contentType, "image/jpeg");
    assert.equal(bytes[0], 255);
    return "https://firebasestorage.googleapis.com/v0/b/test/o/photo?alt=media&token=public-photo-token";
  }, () => Promise.resolve(new Response(new Uint8Array([255, 216, 255, 224, 0, 0]), {headers: {"Content-Type": "image/jpeg"}})));
  assert.equal(result.sourceName, photo.sourceName);
  assert.equal(result.sourceUrl, photo.sourceUrl);
  assert.match(result.url, /^https:\/\/firebasestorage/);
});
void test("does not fetch arbitrary hosts or store disguised non-images", async () => {
  await assert.rejects(cacheProductPhoto({...photo, url: "https://localhost/test.jpg"}, "7898067340404", () => Promise.resolve(""), async () => {await Promise.resolve(); throw new Error("Must not fetch");}));
  await assert.rejects(cacheProductPhoto(photo, "7898067340404", async () => {await Promise.resolve(); throw new Error("Must not store");}, () => Promise.resolve(new Response("<script>bad</script>", {headers: {"Content-Type": "image/jpeg"}}))));
});
