import {randomUUID} from "node:crypto";
import {getFirestore, Timestamp} from "firebase-admin/firestore";
import {getStorage} from "firebase-admin/storage";
import {logger} from "firebase-functions";
import {cacheProductPhoto} from "./product_photo_cache";
import {createProductLookupHandler, type LookupProduct} from "./product_lookup";

export function buildProductLookupRuntime(getKodebarKey: () => string, getGtinCredentials: () => {username: string; password: string}): ReturnType<typeof createProductLookupHandler> {
  const firestore = getFirestore();
  return createProductLookupHandler({
    getKodebarKey, getGtinCredentials,
    readCache: async (gtin) => {
      const snapshot = await firestore.collection("internal_product_lookup").doc(gtin).get();
      const data = snapshot.data();
      if (data?.schemaVersion !== 1 || !(data.expiresAt instanceof Timestamp) || data.expiresAt.toMillis() <= Date.now()) return {hit: false, product: null};
      const product = data.product as LookupProduct | undefined;
      return product?.gtin === gtin ? {hit: true, product} : {hit: false, product: null};
    },
    writeCache: async (gtin, product) => {
      await firestore.collection("internal_product_lookup").doc(gtin).set({schemaVersion: 1, product, expiresAt: Timestamp.fromMillis(Date.now() + 24 * 60 * 60 * 1000)});
    },
    beforeProviderLookup: async (provider) => {
      const day = new Intl.DateTimeFormat("en-CA", {timeZone: "America/Sao_Paulo", year: "numeric", month: "2-digit", day: "2-digit"}).format(new Date());
      const ref = firestore.collection("internal_product_quotas").doc(provider);
      await firestore.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(ref);
        const data = snapshot.data();
        const count = data?.day === day && typeof data.count === "number" ? data.count : 0;
        const blockedUntil = data?.blockedUntil instanceof Timestamp ? data.blockedUntil.toMillis() : 0;
        if (count >= 50 || blockedUntil > Date.now()) throw new Error("Provider quota unavailable");
        transaction.set(ref, {day, count: count + 1, expiresAt: Timestamp.fromMillis(Date.now() + 3 * 86_400_000)}, {merge: true});
      });
    },
    cachePhoto: async (photo, gtin, headers) => cacheProductPhoto(photo, gtin, async (path, bytes, contentType) => {
      const bucket = getStorage().bucket();
      const file = bucket.file(path);
      let downloadToken = randomUUID() as string;
      try {
        await file.save(bytes, {resumable: false, preconditionOpts: {ifGenerationMatch: 0}, metadata: {contentType, cacheControl: "public,max-age=31536000,immutable", metadata: {firebaseStorageDownloadTokens: downloadToken, sourceName: photo.sourceName, sourceUrl: photo.sourceUrl}}});
      } catch (error: unknown) {
        if (!(typeof error === "object" && error !== null && "code" in error && error.code === 412)) throw error;
        const [metadata] = await file.getMetadata();
        const current = metadata.metadata?.firebaseStorageDownloadTokens;
        if (typeof current !== "string") throw new Error("Photo token unavailable");
        downloadToken = current.split(",")[0]!;
      }
      return `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(path)}?alt=media&token=${encodeURIComponent(downloadToken)}`;
    }, fetch, headers),
    reportFailure: async (provider, status) => {
      logger.warn("Product lookup provider unavailable", {provider, status});
      if (["kodebar", "gtin"].includes(provider) && (status === 401 || status === 429)) {
        const delay = status === 401 ? 15 * 60_000 : 60 * 60_000;
        await firestore.collection("internal_product_quotas").doc(provider).set({blockedUntil: Timestamp.fromMillis(Date.now() + delay)}, {merge: true}).catch(() => undefined);
      }
    },
  });
}
