# Price provider evidence and disposition

Updated 2026-12-14. Public GET probes to both candidate endpoints returned HTTP 200 on 2026-12-14 (Cairo date; the exact request time was not included in the handoff). A successful response establishes reachability for that probe only. It does not establish app usage rights or permission to retain/display observations.

## Daleelak

| Gate | Evidence | Result |
|---|---|---|
| Reachability | GET `https://getdaleelak.com/api/v1/feed.json?asset=gold-24k,gold-21k,gold-18k` returned HTTP 200 on 2026-12-14. | Passed for that probe only. |
| Contract / units | Candidate official documentation: [API](https://getdaleelak.com/en/api), [terms](https://getdaleelak.com/en/terms). Sanitized sample and EGP/g contract are in `docs/API_CONTRACT.md`. | EGP/g parser contract implemented; recheck current docs before activation. |
| Dealer direction | Candidate seller-row mapping is documented locally; `directions.*.best` remains excluded. Independent [iSagha market prices](https://market.isagha.com/prices) showed 21K dealer buy/sell at 5850/5900 and 18K at 5014.25/5057.25, matching the Daleelak seller direction in the same comparison window. No 24K independent comparison was supplied. | Partial comparison evidence; full direction gate still open. |
| Traffic | ETag support was observed. Documented limits are 240 requests/minute and 1000/day per address; parser/feed honors ETag, Retry-After and quota reset headers when present. | Cadence and 429 behavior still need a current live response check. |
| Data use | Permission to display, retain local history, and include observations in portable backup has not been established. | Blocked. |
| Adapter status | Exact-decimal parser and public HTTP adapter are implemented. `approvedSources` is empty. | Disabled. |

## Qintar

| Gate | Evidence | Result |
|---|---|---|
| Reachability | GET `https://qintar.app/api/v1/prices/current` returned HTTP 200 on 2026-12-14. | Passed for that probe only. |
| Contract / units | Candidate official documentation: [developer information](https://qintar.app/en/ai/). Sanitized sample and EGP/g contract are in `docs/API_CONTRACT.md`. | Must recheck current document and response before activation. |
| Dealer direction | Candidate `buy` / `sell` mapping is documented in the local contract, but explicit provider confirmation and independent same-window dealer comparison are outstanding. | Blocked. |
| Traffic | ETag was present; no quota headers were observed. The numeric request quota remains unknown. | Blocked. |
| Data use | Permission for intended distribution volume, local history, and portable backup has not been established. | Blocked. |
| Adapter status | Exact-decimal parser and public HTTP adapter are implemented. `approvedSources` is empty. | Disabled. |

## Runtime policy

Until all gates pass for a source, production makes no request to it and does not select its stored batches for display or valuation. Offline ledger operations continue, while prices show the localized unavailable state. Sanitized samples exist only in automated tests and `docs/API_CONTRACT.md`; they are never runtime data.
