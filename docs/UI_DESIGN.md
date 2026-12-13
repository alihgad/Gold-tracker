# Material 3 screen specification

Use system fonts with Arabic support, tabular digits where supported, 24/32 headline, 20/28 section title, 16/24 body and 14/20 supporting text in scalable sp. Light background #F8F7F3, cards #FFFFFF, text #20211D, accent #765400 with white text. Dark background #151614, cards #21231F, text #F6F4ED, accent #F1CA73 with #251B00. Pair gains and losses with localized words and signs. Check contrast in both themes.

Use SafeArea, directional padding 16, gaps 8/16/24, radius 16, minimum touch size 48 logical pixels. Scroll vertically. At 600 logical pixels center content up to 840 and allow two columns where readable. Wrap values onto their own line before truncating. At large text scales show compact icon-only bottom navigation with localized semantics; never add a scrollable tab alternative. Preserve scroll and filters across tab switches.

| Route | Layout in reading order |
|---|---|
|/unlock|Opaque cover, localized prompt, retry and credential option|
|/welcome|Language, storage explanation, optional name and image, continue and skip. Persist step and finish flag|
|/home|Title, privacy toggle, remaining cost and estimated value, unrealized amount and percent, source/time and refresh, Buy and Sell, realized and combined results, per-karat rows, lifetime spend and proceeds, Prices link|
|/portfolio|24, 21, 18 cards with grams, cost, average, dealer buy, value and both gains. Show closed positions with realized history|
|/transactions|Type and karat filters, newest first by time then ID, date, kind, karat, grams and total. Tap for detail, edit and confirmed delete|
|/trade/new and /trade/:id/edit|Kind, karat, available grams, weight, mode, amount, local date/time, note, preview and save. Clear amount on mode switch. Confirm discard of dirty form|
|/transactions/:id|All entry fields, calculated total, sale allocation and result when relevant. Missing ID returns to list with message|
|/prices|Source credit, status, observed and fetched times, dealer name and two labeled prices per gram, disclaimer and pull refresh|
|/analytics|7 days, 30 days or all, default 30. Separate value and gain charts, labeled series, accessible point list and gaps|
|/settings|Standalone backable page for Profile, language, theme, privacy, device lock, backup and storage explanation; open by gear from every root AppBar|
|/profile|Photo, camera/gallery/remove actions, name, save|
|/backup|Export and restore actions, loss warning, password confirmation for export, import preview with counts and destructive confirmation|

Use four fixed, equal-width bottom destinations in PRODUCT order: Home, Portfolio, Transactions, Analytics. At narrow widths or large text, use icon-only destinations with localized tooltips and semantics; never scroll the bottom navigation. Open Settings through a gear in each root AppBar, with a standalone backable Settings route. Keep the privacy action accessible beside the gear. Guard every route including deep links. On first use offer Buy from empty Home. Explain disabled Sell when no eligible history. Empty history offers clear filters. Empty analytics explains observations begin after refresh. For each asynchronous view show progress, retry on failure and retain any valid cached data. Use inline field errors and focus the first issue. Privacy masks amounts, weights, percentages, previews, notes and charts including semantics. Require explicit reveal before sensitive editing. Keep public market prices separate from personal figures.

## State matrix

Use [wireframes](WIREFRAMES.md) for reading order and [components](DESIGN_SYSTEM.md) for geometry. Loading never displays synthetic values. Local screens stay interactive offline. Read failures retain known committed content or show retry when no valid content exists.

| View | Pending | Empty or unavailable | Failure and success |
|---|---|---|---|
|Unlock|Opaque surface|Offer enrollment recovery|Cancel stays covered. Success continues guards|
|Welcome|Resolve step|Skip optional details|Keep step on failure. Finish enters Home|
|Home|Load ledger|Offer Buy or show missing quote|Retry refresh without hiding valid costs. Update after commit|
|Portfolio|Load holdings|Show no position or closed position separately|Retain per-karat results and indicate uncovered valuation|
|History|Fetch page|Offer clear filters or first buy|Retry page without duplicates. Return to saved scroll|
|Detail|Resolve ID|Missing ID returns to history|Cancel delete retains detail. Success removes row|
|New or edit|Disable duplicate save|Explain unavailable sale|Preserve invalid input. Save returns to caller|
|Prices|Keep last batch|Unavailable without eligible cache|Show retry or cooldown and dated credit|
|Analytics|Load points|Explain first observation or empty range|Retain previous range on read failure. Show gaps on missing values|
|Settings|Resolve preferences|System defaults only on first use|Revert rejected toggle. Persist successful selection|
|Profile|Stage private copy|Optional blank avatar|Failure retains previous image. Success updates reference|
|Backup|Block replacement until validation|Cancel returns safely|Reject bad file. Confirmed replacement resets route stack|

Mask and lock rules in [security](SECURITY.md) override all rows. When returning online refresh only through the shared cadence rules.
