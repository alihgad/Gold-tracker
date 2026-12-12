# Reusable UI components

Use the palette, scalable type and spacing in [UI design](UI_DESIGN.md). Map color roles once in the theme. Light success #17623A and failure #A12B28, dark success #93DBB1 and failure #FFB4AB. Always include a word or symbol. Target at least 4.5 to 1 text contrast and 3 to 1 for meaningful icons and control boundaries. Test actual rendered pairs.

| Component | Geometry in logical pixels | Behavior |
|---|---|---|
|Page|16 side insets, 24 section gap, maximum content width 840|Scroll above keyboard and system insets. Preserve offset per tab|
|Top bar|Minimum 64 tall, icons 24 in 48 targets|Leading back on child routes. Title wraps. Trailing privacy action describes next action|
|Summary card|Radius 16, padding 16, 8 label gap|Label above 24/32 semibold value and unit. Source and age below. Wrap long numbers before splitting units|
|Karat card|16 padding, 12 between rows|Header with karat and grams, then labeled rows. Stack at narrow widths|
|Transaction row|Minimum 72 tall, 12 vertical inset|Direction icon, kind and date, end-aligned value and grams. Announce once as a single button|
|Primary action|Minimum 48 high, 16 horizontal padding, radius 12|Filled accent. Keep text while busy. One pending submission. Wrap adjacent actions to rows|
|Secondary and destructive actions|Same target size, outlined or text|Confirm delete and replacement in a dialog naming the consequence. Cancel receives initial focus|
|Field|Minimum 56 high, 12 inner padding|Persistent label, unit outside value. Inline errors expand height and announce once|
|Choice group|Minimum 48 targets, 8 gap|Single selected mode, visible check and selected semantics. Wrap chips|
|Status banner|12 padding, 8 gap|Text, status icon, retry if actionable. Preserve content below|
|Chart|Minimum 200 high, 16 inset|Separate value from gain. Distinct line patterns, zero reference for gain, accessible dated rows|
|Bottom navigation|Minimum 80 plus system inset|Five labeled destinations. Scrollable tab alternative when labels cannot fit|

Use natural reading order for Arabic, logical start/end alignment and directional back icons. Keep numeric fragments isolated. Never mirror signs, photos or the chronological axis. Earliest chart point stays on the left in both locales. Suppress decorative animation with reduced motion. Under masking replace values and semantics with one localized hidden label of fixed width. Avoid disclosing sign through color, icon or chart geometry.
