# Security and platform plan

Protect against casual viewing, accidental disclosure, corrupt backups and interrupted writes. Local database and photos remain readable to actors with filesystem access. Explain OS-managed backups, device compromise limitations and lost-passphrase behavior before export.

| Transition | Required behavior | Test |
|---|---|---|
|Launch or deep link|Start opaque until local policy is known. Read failure remains covered|Capture first frames with slow and failed policy reads|
|Enable or disable|Verify system challenge, persist on success only|Cancel, deny and fail storage write. Previous policy remains|
|Inactive or suspended|Cover immediately, exclude private semantics, pause refresh and clear passphrase fields|Inspect task switcher during form, chart and picker|
|Resume|Keep cover until new challenge succeeds if enabled. Serialize native callbacks|Simulate repeated resume, credential fallback and cancellation|
|Mask enabled|Conceal personal quantities, monetary values, percentages, charts and notes across tabs, previews and semantics|Check hidden values cannot be copied, read by assistive technology or inferred from gain colors|
|Import|Authenticate locally when locked, validate file separately, confirm exact preview and preserve destination policy|Change revision between preview and confirmation. Reject stale token|

### Native review

- Android tasks T44–T47 verify the resolved authentication plugin's activity host, theme, biometric permission and credential fallback. Require an opaque native task-switcher surface for locked transitions. Request camera only upon use. Review Internet permission for approved public feeds. Prefer system pickers over broad storage permissions.
- iOS tasks T44–T47 verify Face ID, camera and photo use descriptions localized in both languages. Cover scene snapshots before resignation. Test a physical device. Store device policy outside transferable content. Test reinstall and migration with stale credentials.
- T53 checks both Android generations of backup rules and iOS Application Support exclusions. Exclude secure policy, transient images, caches and export staging. Never treat a secure-storage read error as a clean install.
- Network transport sends static approved URLs only. Reject off-allowlist redirects. Never attach portfolio data, tokens, device identifiers or analytics. Credit links are fixed per source. Validate imports as untrusted even after authentication. See [backup protocol](BACKUP_FORMAT.md).
- Keep passphrases out of telemetry, clipboard automation and persisted widget state. Release references promptly. Never claim guaranteed memory erasure. Use synthetic examples in logs and screenshots. Review plugin permissions after dependency changes.
