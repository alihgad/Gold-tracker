# Price adapters

Read PRICES.md for URLs and verification gates. Public GET only. Request all three karats together regardless of holdings. No cookies or identifiers. Decode UTF-8 response bytes with a 1 MiB cap. Preserve numeric tokens as decimals before conversion to piastres. Reject unsupported precision, duplicates, nonpositive numbers, impossible timestamps over five minutes ahead and invalid types. Ignore unrelated fields.

## Daleelak

[Documentation](https://getdaleelak.com/en/api) and [terms](https://getdaleelak.com/en/terms). Require schemaVersion 1 and assets array. Match slug gold-24k, gold-21k or gold-18k and unit EGP/g. Use observedAt per asset, never generatedAt or asOf as market time. Respect freshness.stale. Select the highest valid sellers[].buy, breaking ties by ascending seller name. Use sell from that same row, nullable if absent. Reject crossed rows and blank names. Label the selected dealer per karat. Never use directions.*.best for valuation. Their perspective differs from seller fields.

Reduced observed fragment for tests only

```json
{"schemaVersion":1,"assets":[{"slug":"gold-24k","unit":"EGP/g","observedAt":"2026-12-12T13:57:00.000Z","freshness":{"stale":false},"sellers":[{"seller":"BTC","buy":6767.68,"sell":6838.38},{"seller":"Gold Net Trading (GNT)","buy":6822.68,"sell":6890}]}]}
```

Expected 682268 and 689000 piastres. Display a visible clickable [Daleelak](https://getdaleelak.com) credit near prices, including derived views. State indicative only, no financial advice, confirm with dealer. No resale or API redistribution. Public docs describe keyless commercial app use, about 1000 calls/day per address and 240/minute. Respect stricter response limits, Daily-Reset and Retry-After. Cache ETag per exact URL. A 304 retains original observation time and requires matching cached content.

## Qintar

[Developer page](https://qintar.app/en/ai/) and [price methodology](https://qintar.app/en/how-prices-work.html). Require success true. Map data.gold.K24, K21, K18 to grams in EGP. Use data.lastUpdated. Ignore source UUID, silver and change fields. Direction is verified: buy is what the goldsmith pays the customer; sell is what the customer pays the goldsmith. Credit [Qintar (قنطار)](https://qintar.app) and show last update. Use a one-hour successful-request cooldown; honor Retry-After and wait at least 15 minutes after failures because no numeric quota is published.

```json
{"success":true,"data":{"gold":{"K24":{"buy":6789.52,"sell":6812.52},"K21":{"buy":5941.25,"sell":5961.25},"K18":{"buy":5074,"sell":5091}},"lastUpdated":"2026-12-12T14:00:30.264Z"}}
```

## Repository decisions

GoldPriceProvider.fetch returns one validated batch or typed error. Bound connect and receive to 5 and 10 seconds respectively. One in-flight refresh. Try each eligible source once per cycle, stopping at fresh complete coverage. Foreground checks every 5 minutes, suppress redundant successful requests within 5 minutes. Back off failures per source 1, 2, 4, 8 then 15 minutes, always honoring longer server delays. No background requests.

Rank whole sets in this order, including both new and persisted candidates. Reject future fetches relative to the evaluation instant. Complete means a valid dealer buy in each of the three karats.

1. Complete fresh, then complete stale with known times, then complete with unknown time.
2. Partial fresh, partial stale, partial unknown. Use only the selected set. Missing held buys suppress dependent totals even if a different batch has that price.
3. Within a class prefer the newest minimum known observation instant across included rows. For missing times use fetch instant only as a tie breaker within the unknown class. Then prefer primary, later fetch and highest set ID in that order.

Use unknown class for any missing observation time. If the provider flags a stale row in that class, display stale with time unknown. For fully dated sets, stale means any explicit flag or an oldest timestamp more than two hours old for verified hourly feeds. Never reset age on a 304. Mark last-known estimates visibly. Separate refresh attempt status from market freshness. Retain valid prior batches after malformed responses. No eligible set means unavailable.

Example at noon UTC for hourly feeds. A complete observation at 10:00 is fresh. At 12:00:00.001 it is stale. A complete 11:30 fallback wins over that stale set. A partial 11:55 primary alone supports a 24K-only portfolio if it contains 24K. It cannot value a missing held 18K. Under this ranking an older complete set outranks a partial one. Always expose age.
