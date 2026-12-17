const cacheStore = new Map();
const inflightRequests = new Map();

/**
 * Stale-safe in-memory cache with in-flight request deduplication.
 * Makes route switching instantaneous (<1ms) while keeping writes consistent via invalidateCache().
 */
export function cachedFetch(key, fetcher, ttlMs = 120000) {
  const now = Date.now();
  const hit = cacheStore.get(key);
  if (hit && now - hit.ts < ttlMs) {
    return Promise.resolve(hit.value);
  }

  if (inflightRequests.has(key)) {
    return inflightRequests.get(key);
  }

  const req = Promise.resolve()
    .then(fetcher)
    .then((value) => {
      cacheStore.set(key, { value, ts: Date.now() });
      return value;
    })
    .finally(() => {
      inflightRequests.delete(key);
    });

  inflightRequests.set(key, req);
  return req;
}

export function invalidateCache(...prefixes) {
  if (prefixes.length === 0) {
    cacheStore.clear();
    return;
  }
  for (const key of cacheStore.keys()) {
    if (prefixes.some((prefix) => key.startsWith(prefix))) {
      cacheStore.delete(key);
    }
  }
}
