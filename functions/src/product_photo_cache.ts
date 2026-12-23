import {createHash} from "node:crypto";
import {boundedBytes, safePhotoUrl, type ProductPhoto} from "./product_lookup";
import {type FetchLike} from "./cosmos";

export async function cacheProductPhoto(
  photo: ProductPhoto,
  gtin: string,
  save: (path: string, bytes: Buffer, contentType: string) => Promise<string>,
  fetchImpl: FetchLike = fetch,
  headers: Record<string, string> = {},
): Promise<ProductPhoto> {
  const url = safePhotoUrl(photo.url);
  if (!url || !/^\d{8,14}$/.test(gtin)) throw new Error("Invalid product photo");
  if (Object.keys(headers).length && (new URL(url).origin !== "https://gtin.rscsistemas.com.br" || new URL(url).pathname !== `/api/v3/gtin/${gtin}/image`)) throw new Error("Credentials are restricted to GTIN image endpoint");
  const response = await fetchImpl(url, {headers, redirect: "error", signal: AbortSignal.timeout(5_000)});
  if (!response.ok || response.status === 204) throw new Error("Product photo unavailable");
  const bytes = await boundedBytes(response, 2 * 1024 * 1024);
  const mime = (response.headers.get("content-type") ?? "").split(";")[0]?.trim();
  const jpeg = mime === "image/jpeg" && bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255;
  const png = mime === "image/png" && bytes.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
  const webp = mime === "image/webp" && bytes.subarray(0, 4).toString() === "RIFF" && bytes.subarray(8, 12).toString() === "WEBP";
  if (!jpeg && !png && !webp) throw new Error("Unsupported product photo format");
  const extension = jpeg ? "jpg" : png ? "png" : "webp";
  const hash = createHash("sha256").update(bytes).digest("hex").slice(0, 24);
  const cachedUrl = await save(`product_photos/${gtin}/${hash}.${extension}`, bytes, mime);
  return {...photo, url: cachedUrl};
}
