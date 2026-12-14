# Gold price integration — verification gate

Daleelak is the primary candidate. Qintar is the fallback candidate. Both returned HTTP 200 during the documented probe. Read API_CONTRACT.md and IMPLEMENTATION_LOG.md before integration. Keep each adapter disabled until its remaining checks pass.

Candidates to investigate:
- https://getdaleelak.com/en/api ; candidate endpoint https://getdaleelak.com/api/v1/feed.json?asset=gold-24k,gold-21k,gold-18k
- https://qintar.app/en/ai/ ; candidate endpoint https://qintar.app/api/v1/prices/current

Before production integration, inspect current public documentation and make actual authorized requests. Record exact working endpoints, schema, EGP/gram units, timestamp semantics, rate limits, attribution, redistribution/commercial app permissions, auth requirements, and sample sanitized responses in IMPLEMENTATION_LOG.md. Check dealer-buy versus dealer-sell direction against source documentation and an independent Egyptian market quote. Do not scrape undocumented endpoints, bypass limits, invent values or embed a secret API key in the mobile app. If neither candidate qualifies, investigate legitimate free alternatives with Egyptian local buy/sell prices; document blockers. Global spot conversions are not equivalent to local liquidation prices and must not silently replace them.

## Implementation contract
- Domain interface `GoldPriceProvider` returns normalized quotes per karat, with source, quote timestamp (nullable if unknown), fetch timestamp and both sides if available; required for valuation is dealer-buy price (what a dealer pays a customer). Validate positive finite amounts, currency/unit, karat coverage, timestamp plausibility; never infer ambiguous buy/sell semantics.
- Repository: primary -> approved fallback -> last valid SQLite cache. Apply the batch ranking in API_CONTRACT.md. Preserve coherent quote sets; do not silently mix stale quotes from different providers. Expose source and status (fresh/stale/unknown/unavailable). Do not overwrite valid cache on invalid response. Offline without cache: show unavailable, keep ledger usable.
- Refresh on app start, resume and user pull-to-refresh. Coalesce simultaneous requests; use timeouts and bounded backoff, respect provider quotas and Retry-After, use ETag only if supported. Poll only in foreground and respect each source's cadence: Daleelak successful requests have a 5-minute minimum; Qintar successful requests have a 1-hour minimum and failures a 15-minute minimum. Stop polling in background. No price alerts.
- Freshness threshold is provider-dependent (provisional 2 hours if hourly cadence is verified). Show actual provider time when available and fetch time separately. Do not label fetch time as market update. Label prices as latest published indicative quotes, not guaranteed sale proceeds.
- Keep provider requests anonymous: no holdings, profile, or transaction data. Use HTTPS. Fixture providers are for automated tests only, never production fallback.

## T32 decision record

Record separately for Daleelak and Qintar. Earlier HTTP success is evidence of reachability at one time only. This planning pass makes no new provider decision.

| Check | Required proof | Current disposition |
|---|---|---|
|Public contract|Official link, retrieval date, exact URL, status, auth and three karats|Prior probe recorded. Refresh evidence before activation|
|Units and direction|Explicit dealer semantics plus independent Egyptian dealer comparison for same time window and karat|Independent comparison open for both. Qintar side semantics also open|
|Traffic|Actual response quota headers or documented absence, cadence, cooldown and 429 behavior|Headers pending. Qintar volume limit unresolved|
|Use rights|Document app display, attribution, commercial distribution, local history and portable backup rights|Historical storage and portable reuse unresolved|
|Compatibility|Sanitized response, schema checks, malformed and stale fixtures, linked attribution visible|Examples available. Adapter tests pending|

For each row record dated evidence and pass or blocked. Enable only a source with all rows passed. When primary fails approval and fallback passes, start with fallback. When neither passes, retain offline trading, disable new requests, and examine permitted alternatives under the same criteria. A retired source's observations require continued local-use rights before display. Do not send vendor messages or create accounts without explicit approval.

