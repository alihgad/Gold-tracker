# Price provider evidence and disposition

Updated 2026-12-14 (Cairo). Public GET probes were made to both documented JSON endpoints. These were read-only requests without credentials, cookies, user data or holdings.

## Daleelak — approved primary

| Gate | Evidence | Result |
|---|---|---|
| Reachability and contract | GET `https://getdaleelak.com/api/v1/feed.json?asset=gold-24k,gold-21k,gold-18k` returned HTTP 200 at 2026-12-13 23:58 UTC. Schema version 1 returned all three karats in `EGP/g`, with `observedAt`, `freshness` and seller rows. | Passed. |
| Dealer direction | Official [API docs](https://getdaleelak.com/en/api) define each seller's `buy` as what they pay when a customer sells gold, and `sell` as what the customer pays when buying. The independently labeled [iSagha market table](https://market.isagha.com/prices), updated 2026-12-14 01:57 Cairo, showed dealer buy/sell of 6685.75/6742.75 for 24K, 5850/5900 for 21K and 5014.25/5057.25 for 18K. Daleelak's contemporaneous best seller rows were 6767.68/6838.38 (24K), 5922.40/5984.30 (21K) and 5014.25/5057.25 (18K). Different dealers may quote different values; the published side definitions agree. | Passed. |
| Traffic | The API docs specify up to 240 requests/minute and about 1000/day per address, recommend caching and say gold prices change at most about hourly. The live reply included ETag, `RateLimit-Remaining: 239`, `Daily-Limit: 1000`, and `Daily-Used: 5`. Runtime minimum is 5 minutes, honors ETag and Retry-After, and uses bounded backoff. | Passed for this client cadence; re-evaluate aggregate volume before public distribution. |
| Data use and attribution | The live feed's `_license` states free commercial use with a visible Daleelak link and prohibits resale or serving the data as another API. [Terms](https://getdaleelak.com/en/terms) direct automated access to the public API. The app credits Daleelak beside prices; cache/history remain local and any export is the user's encrypted backup, not a public feed. | Approved for in-app display, local cache/history and user-controlled backup under these terms; no resale or redistribution. |
| Runtime observation | Feed `observedAt` was `2026-12-13T20:57:00Z`, while fetched at 23:58 UTC. Provider marked it non-stale, but the app's two-hour age rule correctly classifies it stale. | Usable only as visibly stale last-known data until a newer observation arrives. |
| Adapter status | Exact-decimal parsing and highest-valid-dealer-buy selection are implemented. | Enabled as primary. |

## Qintar — approved fallback

| Gate | Evidence | Result |
|---|---|---|
| Reachability and contract | GET `https://qintar.app/api/v1/prices/current` returned HTTP 200 on 2026-12-14, with `success: true`, 24K/21K/18K in EGP per gram, `lastUpdated: 2026-12-13T23:30:20.050Z`, and an ETag. | Passed. |
| Dealer direction | Qintar's [developer page](https://qintar.app/en/ai/) and [price methodology](https://qintar.app/en/how-prices-work.html) confirm the feed supplies buy/sell prices. Its [current price page](https://qintar.app/en/gold-price-today/) labels buy as what the goldsmith pays the customer and sell as what the customer pays. The same-window iSagha comparison above agrees with those meanings. | Passed. |
| Traffic | No numeric quota or quota headers were published/returned. Qintar describes its price page as hourly and its aggregator as updating in rotation; it offers ETag and asks high-volume users to contact them. Client limits successful requests to one per hour and retries failed requests no sooner than 15 minutes, while honoring Retry-After. HTTP 429 behavior is handled but has not been live-triggered. | Enabled only as a conservatively throttled fallback; reassess before public distribution/high-volume use. |
| Data use and attribution | Qintar's [developer page](https://qintar.app/en/ai/) says the JSON feed is free to use with attribution; it requests the name “Qintar (قنطار)” and a link. The app displays that credit. Cache/history stay local and any export is user-controlled, not a public feed. | Approved for in-app display, local cache/history and user-controlled backup with attribution; no public redistribution. |
| Adapter status | Exact-decimal parser, current documented field mapping and source-specific throttling are implemented. | Enabled as fallback. |

## Runtime policy

Daleelak is attempted first. Qintar is attempted only when Daleelak does not provide a fresh complete batch. Complete batches remain coherent; stale quotes are labeled, and raw API bodies are not logged. Public requests contain no profile, transaction or holdings data. If terms, quota behavior or side semantics change, disable the affected source until its gate is rechecked.
