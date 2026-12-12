# Portable backup v1

Implementation defaults require independent review and cross-device tests before release. Use maintained Dart cryptography implementations. Export a consistent database read plus referenced photo under the write queue. Do not export SQLite files, credentials, lock state, paths, derived snapshots or network validators.

## Binary envelope

| Offset bytes | Content |
|---|---|
|0–3|ASCII GLDT|
|4|Version byte 1|
|5–8|Unsigned big-endian PBKDF2 iteration count 600000|
|9–24|16 random salt bytes|
|25–36|12 random nonce bytes|
|37 through length minus 17 inclusive|Ciphertext|
|Final 16|GCM authentication tag|

Use the entire 37-byte header as additional authenticated data. Derive 32 bytes via PBKDF2 HMAC SHA256 over exact UTF-8 passphrase without trimming. Require matching nonempty passphrases, max 1024 UTF-8 bytes. Generate fresh salt and nonce with secure randomness per export. AES-256-GCM, no compression. Verify performance on target phones before release. Change format version for changed parameters.

Bound reads to 32 MiB including header and tag, minimum 55 bytes. Check magic, version, exact count and lengths before KDF. Authenticate before decoding payload. Same localized failure for wrong password or altered ciphertext. Never log payload or passphrase. Only encrypted temporary files may be shared. Clean after handoff and on next launch.

## Payload and replacement

UTF-8 JSON object with exactly schema (integer 1), transactions, quote_sets, gold_prices (arrays of DATABASE row objects including IDs and nulls), settings (typed object using documented keys except photo), photo (null or base64 JPEG/PNG). Reject duplicate keys, unknown fields, excessive nesting over 6, invalid types, duplicate IDs, broken references, unknown sources, invalid quotes or invalid ledger. Limit each array to 100000 rows. Apply same limits before export and report excess without truncation. Validate image signature and dimensions before decode, max 5 MiB and 12 megapixels. Normalize picked photos within limits on intake. Never use imported file paths or arbitrary links.

1. Validate fully in isolation. Show counts and replacement warning. Cancel leaves data unchanged.
2. After confirmation suspend writers, stage photo under fresh random private filename, flush and verify. Keep old file.
3. In one SQLite transaction clear snapshots, prices, sets, trades and portable settings in dependency order. Insert validated parents before children, write new photo reference, replay and rebuild. Commit only on success.
4. On failure roll back and remove staged orphan. After commit discard old caches, remove unreferenced photos and reload. At startup reconcile orphans only after successful database open. A crash leaves either complete version readable.
5. A new device starts with lock disabled. Preserve an existing destination lock on in-place replacement and require local authentication first. Never import the source lock.

Use persistent private Application Support storage and relative filenames. Include persistent database and photos in Android legacy backup rules and Android 12+ cloud and transfer rules. Exclude device credentials, temporary files and caches. On iOS use backup-eligible Application Support and device-only lock settings. Verify consistency including SQLite journal files during transfer. Explain OS backup availability and passphrase loss before export.

## Portable field dictionary

All top-level keys are required. Settings contain exactly locale (null for device default, en or ar), theme (system, light or dark), hideAmounts (boolean), onboardingStep (integer 0 for language, 1 for profile), onboardingComplete (boolean) and name (null or bounded string). A completed flow ignores step on entry. Map the private photo filename to the separate photo field. Never include the filename. Source IDs are daleelak and qintar. Quote flags are integers 0 or 1. Require nonempty sets, unique karats per set and valid parent references. Timestamps are integers in UTC milliseconds. Check timestamps against original fetch times for quote plausibility. All row keys in DATABASE are required even when null.

### Synthetic payload example

The following is the logical content before encryption. This example belongs only in documentation and future isolated tests.

```json
{
  "schema": 1,
  "transactions": [
    {"id":1,"kind":"buy","karat":24,"weight_mg":3000,"total_piastres":10000,"input_mode":"total","input_price_piastres":10000,"occurred_at_utc":1700000000000,"note":null,"created_at_utc":1700000000000,"updated_at_utc":1700000000000}
  ],
  "quote_sets": [{"id":1,"source":"daleelak","fetched_at_utc":1700000060000}],
  "gold_prices": [
    {"set_id":1,"karat":24,"dealer":"Example","quoted_at_utc":1700000050000,"dealer_buy_piastres_per_gram":4000,"dealer_sell_piastres_per_gram":4100,"stale":0}
  ],
  "settings":{"locale":"ar","theme":"system","hideAmounts":true,"onboardingStep":1,"onboardingComplete":true,"name":null},
  "photo":null
}
```

Expect 3000 mg, 10000 piastres of cost and no photo. At fetch time with the test source eligible, expected liquidation is 12000 piastres and unrealized gain is 2000. An empty ledger uses three empty arrays. A photo uses canonical padded standard base64 without a data URL prefix. Validate decode length and dimensions before full allocation. Invalidate the preview token after cancellation, use or revision change. After commit a reload failure triggers a guarded reopen of the committed state. Never rerun replacement automatically.
