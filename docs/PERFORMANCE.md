# Performance acceptance plan

Proposed engineering targets for future profiling. No timings have been measured. Use physical Android and iOS reference devices in profile mode, record model, OS, refresh rate, revision and dataset. Measure 30 repetitions after 3 warmups, report median and p95. For cold launches restart the process each time. Exclude user interaction time.

| Scenario | Proposed target | Design |
|---|---|---|
|Offline cold open|First safe local content within 2 s p95 excluding auth|Open preferences and DB before network|
|Trade preview|Under 100 ms p95 with 1000 trades|Cache ordered records by committed revision|
|Commit and refresh|Under 500 ms p95 at 1000 trades and 5000 quote sets|Invalidate affected suffix, batch writes and compare against complete replay|
|Scroll history|At least 99% of frames within display frame interval|Lazy 50-row pages, stable cursor, avoid whole-list rebuilds|
|Change chart range|Under 300 ms p95 with 5000 points|Filter stored events after replay. Preserve gaps and extreme values in rendering|
|Export or inspect|Progress visible within 250 ms, no stalled interaction during KDF|Bound input and move CPU-heavy work off UI thread|
|Lifecycle|Zero scheduled refreshes while backgrounded|Cancel timer and coalesce foreground work|

Stress separately with 10000 trades, tied instants, 30000 quote sets and three rows each. Include low space, max photo, near-limit and oversize imports. Measure peak memory and duration. If retention exceeds portable caps, explain export failure and preserve local records. Never prune history, weaken KDF parameters, round through doubles or bypass validation to meet targets. Record misses and recovery plan at T55–T59.
