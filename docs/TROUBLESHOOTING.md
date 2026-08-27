# Troubleshooting

Start with the CLI because it uses the same `UsageCore` paths without the menu bar UI:

```bash
swift run usage-monitor providers
swift run usage-monitor usage
```

The CLI exits nonzero and prints structured JSON to standard error for top-level failures. Redact provider IDs, names, usage values, and error messages before sharing output. Never share a database or credential.

## The app is blocked by Gatekeeper

The current release is ad-hoc signed and not notarized or Developer ID signed. First verify the release archive checksum:

```bash
shasum -a 256 -c QuotaRosette-v0.1.0-macos-arm64-adhoc.zip.sha256
```

Then move the app to `/Applications`, Control-click or right-click it, choose **Open**, and confirm **Open**. Opening by double-click alone may show a stronger warning. Do not bypass Gatekeeper for an archive whose checksum does not match the release asset.

The v0.1.0 archive is `arm64`; it is not a Universal binary.

## No menu bar item appears

- Confirm macOS is 13 or later.
- Check whether macOS hid the item because the menu bar is full.
- Quit any existing QuotaRosette process, then open `/Applications/QuotaRosette.app` again.
- A menu bar app has no Dock icon because `LSUIElement=true`; this is expected.

## CC Switch database not found or cannot be read

QuotaRosette expects:

```text
~/.cc-switch/cc-switch.db
```

Verify that CC Switch has been installed and opened at least once, then run:

```bash
ls -l "$HOME/.cc-switch/cc-switch.db"
swift run usage-monitor providers
```

For CLI diagnosis only, a different database can be selected with `--db /path/to/cc-switch.db`. The app does not provide a database picker. QuotaRosette opens the database read-only and should not be granted a writable copy as a workaround.

A CC Switch upgrade can change its undocumented schema. Include the CC Switch version and sanitized error code in a compatibility issue.

## A provider is missing

The supported set is intentionally narrow:

- all qualifying Codex Official providers;
- multiple Codex providers whose active model provider has a direct Sub2API token;
- only the current Claude provider, and only if it is categorized as official.

Other Claude providers and other CC Switch app types are ignored. Manage the current provider and credentials in CC Switch, then force refresh from QuotaRosette. Also check the provider filter menu: disabled provider IDs persist in `UserDefaults`.

## Claude shows a Keychain or credential error

QuotaRosette requests read access to the `Claude Code-credentials` Keychain item. macOS may display a prompt on first access.

- Choose **Allow** to permit this query. Denial affects Claude only.
- Confirm Claude Code can sign in normally.
- If no Keychain item exists, QuotaRosette falls back to `~/.claude/.credentials.json`.
- If the Keychain query returns an error other than "item not found," the file fallback is not used.
- HTTP 401/403 means the service rejected the credential. Sign in again through the normal CC Switch/Claude workflow; QuotaRosette does not refresh tokens.

Do not delete or export the Keychain item merely to diagnose QuotaRosette.

## Codex shows "credentials expired"

HTTP 401/403 from the official usage endpoint is reported as a credential error. Reauthenticate the provider through CC Switch, then manually refresh. QuotaRosette neither refreshes nor writes the token and will not silently switch to another provider.

## Sub2API is missing or shows no daily ring

A Codex provider is classified as Sub2API only when its embedded TOML selects a model provider with a valid absolute `base_url` and nonempty `experimental_bearer_token`. The request URL uses that origin with its path replaced by `/v1/usage`.

The menu ring requires both `daily_usage_usd` and a positive `daily_limit_usd`. It intentionally does not fall back to weekly/monthly values. The Overview row uses the same daily pair; All can display weekly/monthly fields when returned.

At the start of a local day, some services retain yesterday's subscription daily value. QuotaRosette sets that value to zero only when the response itself also reports an idle zero-valued `usage.today`, its latest dated row is before today, and that row amount matches the retained subscription value within half a cent. Otherwise it preserves the server value.

## A ring is dashed, split, or has a gap

- **Dashed track, dimmed arc:** the latest query had a transient failure and the ring shows the last successful value.
- **Orange gap ring:** a non-transient error replaced the provider value.
- **Split half-rings:** there is no usable main metric.
- **Start tick:** a valid metric is exactly 0%.

Hover the menu item for its provider/status description. In the popover, the cached/error chip or alert line has the provider-specific message.

For official providers the menu ring uses only `five_hour`; a valid 7-day value cannot substitute for a missing 5-hour value. For Sub2API it uses only daily spend divided by daily limit.

## Data looks stale

The normal poll interval is 120 seconds. Wake, local day change, and manual refresh also trigger queries. A non-forced refresh within 30 seconds of the last update is skipped.

Transient failures preserve the previous successful value. Use the refresh button for a forced attempt. There is no exponential backoff or automatic `Retry-After` scheduling in v0.1.0; a failed provider is tried again on the next normal trigger.

To discard the cold-start snapshot without changing provider preferences, quit the app and run:

```bash
rm -rf "$HOME/Library/Application Support/AIUsageMonitor"
```

## Plain HTTP or TLS problems

Official endpoints are fixed HTTPS. Sub2API uses the scheme and host configured in CC Switch. The app's blanket `NSAllowsArbitraryLoads=true` exception allows HTTP, but HTTP bearer credentials are plaintext on the network and should not be used across public or untrusted networks.

Prefer a trusted HTTPS endpoint with a valid certificate. QuotaRosette does not provide custom CA, certificate-ignore, proxy, or TLS-bypass controls.

## Reset all app preferences

Quit the app, then run:

```bash
defaults delete com.sylar.ai-usage-monitor
```

This clears provider selection, 3/5-second rotation choice, Overview/All choice, and glass preference. It does not change CC Switch or Claude credentials. See [Privacy](PRIVACY.md) for the complete local-data inventory.

## Source build fails

Use the documented baseline:

```bash
xcodebuild -version
swift --version
swift test
scripts/build-app.sh
```

The project expects Xcode 26.2 and Swift 6.2. The build script outputs `dist/QuotaRosette.app` and verifies bundled PNG icon alpha channels before applying an ad-hoc signature. Dependency resolution requires access to TOMLKit's Git repository on the first build.

If a problem remains, follow [Support](../SUPPORT.md) and provide a sanitized reproduction.
