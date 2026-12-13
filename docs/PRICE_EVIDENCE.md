# Price provider evidence and disposition

Updated 2026-12-13. No new provider request or vendor contact was made in this implementation pass. The implementation log records earlier HTTP 200 probes for both candidate URLs, but a successful response alone does not establish usage rights, correct dealer perspective, quotas, or continued permission to retain/display historical data.

## Daleelak

| Gate | Evidence | Result |
|---|---|---|
| Reachability | Earlier GET to `https://getdaleelak.com/api/v1/feed.json?asset=gold-24k,gold-21k,gold-18k` returned HTTP 200 (recorded in `docs/IMPLEMENTATION_LOG.md`, 2026-12-12). | Observed once; not a current availability guarantee. |
| Contract / units | Candidate official documentation: [API](https://getdaleelak.com/en/api), [terms](https://getdaleelak.com/en/terms). Sanitized sample and EGP/g contract are in `docs/API_CONTRACT.md`. | Must recheck current document and response before activation. |
| Dealer direction | Contract specifies each seller row's `buy` as dealer buy and `sell` as dealer sell; `directions.*.best` is excluded. | Independent same-window Egyptian dealer comparison remains open. |
| Traffic | Earlier docs describe keyless calls and limits, but this pass did not inspect live headers or 429 / Retry-After behavior. | Header evidence pending. |
| Data use | Permission to display, retain local history, and include observations in portable backup has not been established. | Blocked. |
| Adapter status | Parser is implemented for documented schema, but no HTTP adapter is wired. `approvedSources` is empty. | Disabled. |

## Qintar

| Gate | Evidence | Result |
|---|---|---|
| Reachability | Earlier GET to `https://qintar.app/api/v1/prices/current` returned HTTP 200 (recorded in `docs/IMPLEMENTATION_LOG.md`, 2026-12-12). | Observed once; not a current availability guarantee. |
| Contract / units | Candidate official documentation: [developer information](https://qintar.app/en/ai/). Sanitized sample and EGP/g contract are in `docs/API_CONTRACT.md`. | Must recheck current document and response before activation. |
| Dealer direction | Candidate `buy` / `sell` mapping is documented in the local contract, but explicit provider confirmation and independent same-window dealer comparison are outstanding. | Blocked. |
| Traffic | Numeric quota and response headers were not verified in this pass. | Blocked. |
| Data use | Permission for intended distribution volume, local history, and portable backup has not been established. | Blocked. |
| Adapter status | Parser is implemented for documented schema, but no HTTP adapter is wired. `approvedSources` is empty. | Disabled. |

## Runtime policy

Until all gates pass for a source, production makes no request to it and does not select its stored batches for display or valuation. Offline ledger operations continue, while prices show the localized unavailable state. Sanitized samples exist only inline in automated tests and `docs/API_CONTRACT.md`; they are never runtime data.
