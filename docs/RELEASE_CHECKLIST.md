# Release evidence

Initial state is unverified. For each row record pass, fail or blocked with date, revision, platform, command or manual steps and evidence location in IMPLEMENTATION_LOG. Retest affected gates after changes. Do not count a missing host as a pass.

| Gate | IDs | Required evidence |
|---|---|---|
|Reproducible source|01–05|Clean locked restore, platform IDs inventoried and localization generated|
|Financial correctness|06–17,24–31|Exact examples, historical validation, rollback and offline restart|
|Interface|18–23,56|All routes, both languages, both themes, large text and assistive technology|
|Market coverage|32–39,59|Each active provider approved, dated response and independent side check, credit and offline behavior. Missing fallback disclosed. No approved feed blocks full live scope|
|History|40–43|Rebuild equivalence, expiry gaps and hidden chart verification|
|Privacy|44–47|Physical device lock, fallback and switcher evidence for each target|
|Portability|48–54|Independent envelope check, interruption recovery, cross-platform round trips and separate OS migration results|
|Runtime|55|Automated suite counts, failures, skips and performance measurements|
|Android|57|Debug build and offline restart on recorded device|
|Apple|58|Unsigned macOS build and separate authorized physical-device results|
|Release review|59–60|Final identifiers replacing example IDs before distribution, permissions, privacy disclosures, credits, README and all open risks|

Summarize offline capability, live capability, verified platforms and remaining limitations separately. Unsupported optional transfer paths must be disclosed. No release approval follows automatically from passing checks. No signing, publishing, pushing or distribution is part of this plan.
