# Product requirements

## Purpose
Track the cost, current estimated liquidation value, and profit/loss of a user's physical gold in Egypt. Supported karats: 18, 21, 24. Currency: EGP only. Android and iOS. All personal data stays local unless the user explicitly exports or the operating system backs it up.

## User journeys
- First launch: short skippable onboarding, language choice (Arabic/English), optional name and photo, local-storage explanation. No sign-up. Resume or complete onboarding persistently.
- Buy: select karat, enter positive weight in grams, choose final price per gram or final total paid (inclusive of workmanship/tax), transaction date/time and optional note. Preview normalized total; save. Multiple purchases of any karat are supported.
- Sell: select karat, enter weight (partial or all available), actual final proceeds per gram or total received, date/time and optional note. Display expected realized result before saving. Never allow an oversell at any point in historical transaction order.
- History: list, filter by karat/type, inspect, edit and delete both kinds of transaction. Confirm deletion; reject any change that would cause historical negative holdings; explain why. Recalculate affected summaries atomically.
- Home: total invested cost of remaining holdings, estimated current sale value, unrealized gain/loss amount and percentage, realized gain/loss, combined gain/loss, holdings by karat; show quote source/time and refresh control. Separately show lifetime purchase spend and total actual sale proceeds to avoid ambiguity.
- Portfolio: per-karat quantity, remaining cost, weighted average cost, current dealer buy quote, liquidation value, realized/unrealized result. Empty states and unavailable quotes must be explicit.
- Prices: EGP/gram for each karat, clearly distinguish dealer buys from customer and dealer sells to customer. Refresh on launch/resume and pull-to-refresh, optional foreground polling as specified in PRICES.md. Last known quotes work offline with age/stale status. Missing quotes are not zero.
- Analytics: chart observed portfolio value and unrealized/realized results over time, with date range and empty-state explanation. No fabricated history. See architecture for snapshot semantics.
- Profile: optional name, optional camera/gallery photo; change/remove both. Store photo in app-private persistent storage, not an external temporary picker path. Include profile in portable backup.
- Settings: Arabic and English, RTL for Arabic, system/light/dark mode, hide monetary values, optional biometric lock (fingerprint/Face ID), backup/import. All screens, previews and charts respect privacy mode; avoid leaking balances in accessibility labels or app-switcher previews when locked.
- Backup: encrypted portable export/import with user passphrase, share/save via system picker; support OS backup/device migration when possible. Restore is explicit and confirmed. No mandatory Google/iCloud account. Do not guarantee Smart Switch or Apple transfer.

## UX defaults (provisional, may be refined)
Material 3; compact, accessible cards; understated gold accent, neutral surfaces; bottom navigation Home / Portfolio / Transactions / Analytics / Settings; prices accessible from Home, profile and backup from Settings, buy/sell prominent. Support screen readers, dynamic text, safe areas, clear loading/error states, and offline operation. Use locale-aware numbers, accept Arabic-Indic digits, and always show EGP/grams clearly. No new features beyond the scope above.

## Interaction decisions

Use UI_DESIGN.md and LOCALIZATION.md for presentation. Hide personal quantities and amounts together. Locked and hidden are distinct settings. Only completed trades dated through the current instant are supported. Show a reason when valuation is incomplete and keep realized results visible unless hidden. Use price observations collected by the app for version one. Disclose that the app stores records locally without database encryption and that exported backups require the passphrase.

## Journey acceptance map

| Journey | Tasks | Observable completion |
|---|---|---|
|Welcome, language, photo and appearance|18–23|Skip or resume, return with prior preferences|
|Trade, correction and portfolio|24–31|Current and historical balances agree across restarts|
|Indicative prices|32–39|Both sides labeled and source linked, or explicit unavailable state|
|History and analysis|40–43|Only recorded observations contribute to value|
|Private access|44–47|Every route respects mask and system challenge|
|Transfer and recovery|48–54|Confirmed replacement survives restart with destination access policy|

The app can operate offline with no provider. Its live-price scope remains incomplete until an eligible feed works. No user-entered substitute quote. A historical sale may be valid even with zero current holdings. Allow opening Sell when a purchase exists, then validate the chosen instant and every later event. If no purchase exists show the localized purchase-first explanation.
