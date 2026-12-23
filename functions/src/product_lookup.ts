import {classifyCategory, parseCosmosLookupRequest, type FetchLike} from "./cosmos";

type RecordValue = Record<string, unknown>;
export interface ProductPhoto {
  readonly url: string;
  readonly sourceName: string;
  readonly sourceUrl: string;
}
export interface ReferencePrice {
  readonly price: number;
  readonly currency: "BRL";
  readonly observedAt: string;
  readonly sourceUrl: string;
  readonly pricePer: "UNIT" | "KILOGRAM" | null;
}
export interface LookupProduct {
  readonly gtin: string;
  readonly name: string;
  readonly brand: string | null;
  readonly quantity: string | null;
  readonly categoryKey: string | null;
  readonly source: "openFoodFacts" | "openProductsFacts" | "kodebar" | "gtin";
  readonly photo: ProductPhoto | null;
  readonly referencePrices: readonly ReferencePrice[];
}
interface LookupCache { readonly hit: boolean; readonly product: LookupProduct | null }
export interface ProductLookupDependencies {
  readonly getKodebarKey: () => string;
  readonly getGtinCredentials: () => {username: string; password: string};
  readonly fetchImpl?: FetchLike;
  readonly readCache?: (gtin: string) => Promise<LookupCache>;
  readonly writeCache?: (gtin: string, product: LookupProduct | null) => Promise<void>;
  readonly beforeProviderLookup?: (provider: "kodebar" | "gtin") => Promise<void>;
  readonly cachePhoto?: (photo: ProductPhoto, gtin: string, headers?: Record<string, string>) => Promise<ProductPhoto>;
  readonly reportFailure?: (provider: string, status: number) => void | Promise<void>;
}

const USER_AGENT = "MinhasCompras/1.0 (+https://minhascompras-3abbe.web.app)";
const OFF_FIELDS = "code,product_name,product_name_pt,product_name_br,generic_name,brands,quantity,categories,image_front_url";

export function createProductLookupHandler(deps: ProductLookupDependencies) {
  const fetchImpl = deps.fetchImpl ?? fetch;
  let gtinToken: {value: string; expiresAt: number} | null = null;

  async function json(url: string, init: RequestInit = {}): Promise<unknown> {
    const response = await fetchImpl(url, {
      ...init, redirect: "error", signal: AbortSignal.timeout(5_000),
      headers: {Accept: "application/json", "User-Agent": USER_AGENT, ...init.headers},
    });
    if (response.status === 404 || response.status === 204) return null;
    if (!response.ok) throw new ProviderFailure(response.status);
    const text = await boundedText(response, 256_000);
    return JSON.parse(text) as unknown;
  }

  async function attempt<T>(provider: string, action: () => Promise<T>): Promise<T | null> {
    try { return await action(); } catch (error: unknown) {
      await deps.reportFailure?.(provider, error instanceof ProviderFailure ? error.status : 0);
      return null;
    }
  }

  async function off(gtin: string): Promise<LookupProduct | null> {
    const url = new URL(`https://world.openfoodfacts.org/api/v3/product/${gtin}.json`);
    url.searchParams.set("product_type", "all");
    url.searchParams.set("fields", OFF_FIELDS);
    // The public unified API redirects to its Beauty/Pet/Products instance.
    const response = await fetchImpl(url.toString(), {
      signal: AbortSignal.timeout(6_000), redirect: "follow",
      headers: {Accept: "application/json", "User-Agent": USER_AGENT},
    });
    if (response.status === 404) return null;
    if (!response.ok) throw new ProviderFailure(response.status);
    const payload: unknown = JSON.parse(await boundedText(response, 256_000));
    if (!record(payload) || !record(payload.product)) return null;
    const p = payload.product;
    if (!sameGtin(p.code ?? payload.code, gtin)) return null;
    const name = string(p.product_name_pt) ?? string(p.product_name_br) ?? string(p.product_name) ?? string(p.generic_name);
    if (name === null) return null;
    const type = string(payload.product_type) ?? string(p.product_type);
    const source = type && type !== "food" ? "openProductsFacts" : "openFoodFacts";
    const sourceName = type === "beauty" ? "Open Beauty Facts" : type === "petfood" ? "Open Pet Food Facts" : source === "openProductsFacts" ? "Open Products Facts" : "Open Food Facts";
    const host = type === "beauty" ? "world.openbeautyfacts.org" : type === "petfood" ? "world.openpetfoodfacts.org" : source === "openProductsFacts" ? "world.openproductsfacts.org" : "world.openfoodfacts.org";
    return {gtin, name, brand: string(p.brands), quantity: string(p.quantity), categoryKey: classifyCategory(string(p.categories)) ?? classifyCategory(name), source,
      photo: photo(p.image_front_url, sourceName, `https://${host}/product/${gtin}`), referencePrices: []};
  }

  async function kodebar(gtin: string): Promise<LookupProduct | null> {
    const key = deps.getKodebarKey().trim();
    if (!key) return null;
    await deps.beforeProviderLookup?.("kodebar");
    const p = await json(`https://kodebar.korvensistemas.com.br/gtin/lookup?gtin=${gtin}`, {headers: {"X-API-Key": key}});
    if (!record(p) || !sameGtin(p.gtin, gtin)) return null;
    const name = string(p.nome);
    if (!name) return null;
    return {gtin, name, brand: string(p.marca), quantity: string(p.quantidade), categoryKey: classifyCategory(string(p.grupo)), source: "kodebar",
      photo: photo(p.thumbnail, "Kodebar", `https://kodebar.korvensistemas.com.br/produto/${gtin}`), referencePrices: []};
  }

  async function token(force = false): Promise<string | null> {
    if (!force && gtinToken && gtinToken.expiresAt > Date.now()) return gtinToken.value;
    const credentials = deps.getGtinCredentials();
    if (!credentials.username.trim() || !credentials.password) return null;
    const payload = await json("https://gtin.rscsistemas.com.br/api/v3/oauth/token", {
      method: "POST", headers: {Authorization: `Basic ${Buffer.from(`${credentials.username}:${credentials.password}`).toString("base64")}`},
    });
    if (!record(payload)) return null;
    const value = string(payload.access_token, 16_000) ?? string(payload.token, 16_000);
    if (!value) return null;
    const ttl = typeof payload.expires_in === "number" ? payload.expires_in : 300;
    gtinToken = {value, expiresAt: Date.now() + Math.max(30, Math.min(ttl - 30, 3600)) * 1000};
    return value;
  }

  async function gtinLookup(gtin: string): Promise<LookupProduct | null> {
    await deps.beforeProviderLookup?.("gtin");
    let bearer = await token();
    if (!bearer) return null;
    let payload: unknown;
    try { payload = await json(`https://gtin.rscsistemas.com.br/api/v3/gtin/${gtin}`, {headers: {Authorization: `Bearer ${bearer}`}}); } catch (error: unknown) {
      if (!(error instanceof ProviderFailure) || error.status !== 401) throw error;
      bearer = await token(true);
      if (!bearer) return null;
      payload = await json(`https://gtin.rscsistemas.com.br/api/v3/gtin/${gtin}`, {headers: {Authorization: `Bearer ${bearer}`}});
    }
    if (!record(payload)) return null;
    const p = record(payload.data) ? payload.data : record(payload.produto) ? payload.produto : payload;
    if (!sameGtin(p.ean ?? p.gtin ?? p.codigo_barras, gtin)) return null;
    const name = string(p.nome_acento) ?? string(p.descricao) ?? string(p.nome) ?? string(p.description);
    if (!name) return null;
    let productPhoto = photo(p.imagem ?? p.thumbnail ?? p.image_url, "API GTIN / OSCBR", "https://gtin.rscsistemas.com.br/");
    if (!productPhoto && deps.cachePhoto) {
      productPhoto = await attempt("gtin-photo", () => deps.cachePhoto!({url: `https://gtin.rscsistemas.com.br/api/v3/gtin/${gtin}/image`, sourceName: "API GTIN / OSCBR", sourceUrl: "https://gtin.rscsistemas.com.br/"}, gtin, {Authorization: `Bearer ${bearer}`}));
    }
    return {gtin, name, brand: string(p.marca), quantity: string(p.quantidade_embalagem), categoryKey: classifyCategory(string(p.categoria)), source: "gtin", photo: productPhoto, referencePrices: []};
  }

  return async (data: unknown): Promise<{product: LookupProduct | null}> => {
    const gtin = parseCosmosLookupRequest(data);
    const cached = await attempt("cache-read", async () => deps.readCache?.(gtin));
    if (cached?.hit) return {product: cached.product};
    const pricePromise = attempt("open-prices", () => json(`https://prices.openfoodfacts.org/api/v1/prices?product_code=${gtin}&currency=BRL&order_by=-date&size=10`));
    let product = await attempt("open-facts", () => off(gtin));
    if (!product || !product.photo) {
      const secondary = await attempt("kodebar", () => kodebar(gtin));
      product = mergeProductMetadata(product, secondary);
    }
    if (!product || !product.photo) {
      const secondary = await attempt("gtin", () => gtinLookup(gtin));
      product = mergeProductMetadata(product, secondary);
    }
    const referencePrices = mapReferencePrices(await pricePromise, gtin);
    if (product) {
      let productPhoto = product.photo;
      if (productPhoto && deps.cachePhoto && !productPhoto.url.startsWith("https://firebasestorage.googleapis.com/")) {
        productPhoto = await attempt("photo-cache", () => deps.cachePhoto!(productPhoto!, gtin)) ?? productPhoto;
      }
      product = {...product, photo: productPhoto, referencePrices};
      await attempt("cache-write", async () => deps.writeCache?.(gtin, product));
    }
    // Do not negatively cache a temporary provider outage or quota failure.
    return {product};
  };
}

function mergeProductMetadata(primary: LookupProduct | null, secondary: LookupProduct | null): LookupProduct | null {
  if (!primary) return secondary;
  if (!secondary) return primary;
  return {...primary, brand: primary.brand ?? secondary.brand, quantity: primary.quantity ?? secondary.quantity, categoryKey: primary.categoryKey ?? secondary.categoryKey, photo: primary.photo ?? secondary.photo};
}

export function mapReferencePrices(payload: unknown, gtin: string): ReferencePrice[] {
  if (!record(payload) || !Array.isArray(payload.items)) return [];
  const prices: ReferencePrice[] = [];
  for (const item of payload.items) {
    if (!record(item) || !sameGtin(item.product_code, gtin) || item.currency !== "BRL" || (item.price_per != null && item.price_per !== "UNIT" && item.price_per !== "KILOGRAM")) continue;
    const price = typeof item.price === "number" ? item.price : typeof item.price === "string" ? Number(item.price) : NaN;
    if (!Number.isFinite(price) || price <= 0 || price > 1_000_000 || typeof item.date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(item.date) || !Number.isSafeInteger(item.id)) continue;
    const observed = Date.parse(item.date);
    if (!Number.isFinite(observed) || observed > Date.now() + 86_400_000) continue;
    prices.push({price, currency: "BRL", observedAt: item.date, sourceUrl: `https://prices.openfoodfacts.org/prices/${String(item.id)}`, pricePer: item.price_per === "UNIT" ? "UNIT" : item.price_per === "KILOGRAM" ? "KILOGRAM" : null});
    if (prices.length === 3) break;
  }
  return prices;
}

export function safePhotoUrl(value: unknown): string | null {
  if (typeof value !== "string" || value.length > 2048) return null;
  try {
    const url = new URL(value);
    const hosts = ["images.openfoodfacts.org", "images.openproductsfacts.org", "images.openbeautyfacts.org", "images.openpetfoodfacts.org", "kodebar.korvensistemas.com.br", "gtin.rscsistemas.com.br"];
    const r2 = /^pub-[a-z0-9-]+\.r2\.dev$/.test(url.hostname);
    if (url.protocol !== "https:" || url.port || url.username || url.password || (!hosts.includes(url.hostname) && !r2) || /\.svg$/i.test(url.pathname)) return null;
    if ([...url.searchParams.keys()].some((key) => /token|secret|api.?key|password/i.test(key))) return null;
    return url.toString();
  } catch { return null; }
}
function photo(url: unknown, sourceName: string, sourceUrl: string): ProductPhoto | null {
  const safe = safePhotoUrl(url);
  return safe ? {url: safe, sourceName, sourceUrl} : null;
}
function record(value: unknown): value is RecordValue { return typeof value === "object" && value !== null && !Array.isArray(value); }
function string(value: unknown, limit = 160): string | null { return typeof value === "string" && value.trim() ? value.trim().replace(/\s+/g, " ").slice(0, limit) : null; }
function sameGtin(value: unknown, gtin: string): boolean { return (typeof value === "string" || typeof value === "number") && String(value).replace(/^0+/, "") === gtin.replace(/^0+/, ""); }
class ProviderFailure extends Error { constructor(readonly status: number) { super("Product provider unavailable"); } }
export async function boundedText(response: Response, limit: number): Promise<string> {
  return (await boundedBytes(response, limit)).toString("utf8");
}
export async function boundedBytes(response: Response, limit: number): Promise<Buffer> {
  if (!response.body) return Buffer.alloc(0);
  const reader = response.body.getReader();
  const chunks: Uint8Array[] = [];
  let length = 0;
  try {
    for (;;) {
      const result = await reader.read();
      if (result.done) break;
      length += result.value.byteLength;
      if (length > limit) throw new Error("Response too large");
      chunks.push(result.value);
    }
  } finally { await reader.cancel().catch(() => undefined); }
  return Buffer.concat(chunks);
}
