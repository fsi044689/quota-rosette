# Architecture

This document describes the implemented QuotaRosette v0.1.0 architecture. It is not a roadmap.

## Runtime and build baseline

- Runtime: macOS 13 Ventura or later
- Package manifest: Swift tools 6.2
- Reproducible project build baseline: Xcode 26.2 / Swift 6.2
- App form: `MenuBarExtra(.window)` with `LSUIElement=true`; no Dock window
- App artifact: `dist/QuotaRosette.app`
- CLI product and executable: `usage-monitor`
- Signing: local ad-hoc signature only

The bundle identifier (`com.sylar.ai-usage-monitor`), `AIUsageMonitor.*` preference keys, and `AIUsageMonitor` cache directory are legacy internal identifiers retained for compatibility. They do not define the public product name.

## SwiftPM targets

| Target | Kind | Responsibility | Direct dependencies |
|---|---|---|---|
| `CSQLite` | System library | C module access to the system SQLite library | System SQLite |
| `UsageCore` | Library | Models, read-only CC Switch repository, credential loading, HTTP clients, provider aggregation | `CSQLite`, TOMLKit, Security framework |
| `usage-monitor` | Executable | JSON command-line interface over `UsageCore` | `UsageCore` |
| `UsageMonitorApp` | Executable | SwiftUI/AppKit menu bar app, state, cache, and presentation | `UsageCore`, ServiceManagement |
| `UsageCoreTests` | Test | Repository, parsing, HTTP, aggregation, and redaction behavior | `UsageCore`, `CSQLite` |
| `UsageMonitorAppTests` | Test | Cache, refresh, formatting, layout, rendering, and app behavior | `UsageMonitorApp`, `UsageCore` |

The app and CLI are peer clients of `UsageCore`. The app does not spawn or parse the CLI.

## Provider discovery

`CCSwitchRepository` opens `~/.cc-switch/cc-switch.db` with `SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX` and reads provider identity, app type, name, settings, category, current state, and metadata. It never writes to the database.

Discovery produces exactly three query-target forms:

1. **Codex Official**: a Codex row categorized as `official`, with `auth.auth_mode == "chatgpt"` and an access token in `settings_config`.
2. **Codex Sub2API**: a Codex row whose embedded TOML selects a model provider with both `base_url` and `experimental_bearer_token`. This direct-token route takes precedence if stale official OAuth data also exists. The configured URL's path, query, and fragment are replaced with `/v1/usage`.
3. **Claude Official**: only a Claude row categorized as `official` with `is_current == 1`. Non-current and non-official Claude rows are ignored.

Multiple Codex targets can be monitored at once. Claude usage represents the one current official Claude login because its credential is not stored per CC Switch row.

## Credentials and network clients

Credential structs are internal, `Sendable`, and not `Codable`.

- Codex Official reads the access token and optional account ID from the CC Switch row, then requests `https://chatgpt.com/backend-api/wham/usage`.
- Sub2API reads the active model provider's direct token and requests the derived `<configured-origin>/v1/usage` URL.
- Claude Official looks up the `Claude Code-credentials` generic-password item in macOS Keychain. Only when that item does not exist does it read `~/.claude/.credentials.json`. It then requests `https://api.anthropic.com/api/oauth/usage`.

Each request has a 15-second URL request timeout. HTTP 401 and 403 become non-transient credential errors. HTTP 408, 429, and 5xx are marked transient. Network transport errors are transient. QuotaRosette does not refresh or rewrite OAuth credentials.

## Query and refresh data flow

```text
CC Switch SQLite (read-only)
  -> QueryTarget + in-memory credential
  -> provider-specific HTTP request
  -> ProviderUsage (no credential fields)
  -> UsageSnapshot
  -> app state / CLI JSON / local snapshot cache
```

`UsageMonitor.query` uses a task group, so targets are queried concurrently and yield independent success/error `ProviderUsage` values. The app performs the same isolation at enabled-provider granularity.

`UsageStore` refresh triggers are:

- app start and popover appearance;
- 120-second polling;
- `NSWorkspace.didWakeNotification`;
- `NSCalendarDayChanged`;
- manual force refresh;
- a provider enable/disable change.

A non-forced refresh is skipped when `lastUpdated` is less than 30 seconds old. A forced request that arrives during another refresh is queued and runs afterward. The current implementation has no exponential-backoff scheduler and does not parse `Retry-After`; after a transient failure it waits for the next normal trigger unless the user refreshes manually.

For each transient provider failure, the store retains that provider's previous successful result and records a separate stale error. Permanent errors replace the provider result. Other providers remain unaffected. A repository-level read error sets a source warning and leaves an already loaded snapshot intact.

## Snapshot cache and preferences

`SnapshotCache` encodes `UsageSnapshot` as sorted-key JSON with ISO 8601 dates at:

```text
~/Library/Application Support/AIUsageMonitor/snapshot.json
```

It creates/repairs the directory at mode `0700` and the file at `0600`. Cache writes are atomic. Since `UsageSnapshot` has no credential fields, tokens, API keys, account IDs, and email addresses cannot enter this cache through the implemented model.

`UserDefaults` stores disabled provider IDs, rotation interval, summary mode, and glass preference under compatibility-preserving `AIUsageMonitor.*` keys. It does not store credentials or usage snapshots.

## Presentation architecture

`UsageMonitorMenuBarApp` owns one `UsageStore` and exposes only a `MenuBarExtra(.window)` scene.

The settings menu can register the signed main app for Launch at Login through `SMAppService.mainApp`. The system service status is the only source of truth; the app does not mirror it into `UserDefaults` or write a LaunchAgent.

### Popover

The popover width is fixed at 420 pt. Height is content-fit and capped at 620 pt.

- **Overview** uses two 210 pt official cells per row. It displays 5-hour and 7-day gauges, followed by 36 pt Sub2API daily spend rows. The tested reference fixture with three official and two Sub2API providers is 420 x 376 pt; fewer or more providers produce a different content-fit height.
- **All** groups Codex rails (official first, then Sub2API) and Claude rails. Official rails include every returned window plus available balances, extra usage, and credit fields. Sub2API rails use daily spend as the headline and add available weekly/monthly metrics. The view remains content-fit until the 620 pt cap, then scrolls.

Sub2API daily-history arrays and model statistics remain part of the core/CLI model but are not visualized as charts.

On macOS 15 and later, All-mode scroll hints derive from `onScrollGeometryChange`. macOS 13 and 14 use named-coordinate-space `GeometryReader` preference keys. Both paths update only on layout or scroll events. Overview never shows scroll-direction hints.

The popover uses one shared minute `TimelineView` per data mode for reset text and a 30-second footer timeline for the last-updated label. These time sources do not drive the menu bar label.

### Menu bar label

The menu label rotates through enabled providers every 5 seconds by default or 3 seconds by preference. Same-category providers receive an ordinal badge.

The main metric is deliberately narrow:

- official subscription: the window named `five_hour` only;
- Sub2API: `dailyUsageUSD / dailyLimitUSD` only.

There is no fallback from a missing official 5-hour value to a 7-day/model window and no fallback from missing Sub2API daily values to weekly/monthly values.

The ring plan distinguishes fresh, exact-zero, stale, permanent-error, and no-data states by shape as well as color. `MenuBarLabelRenderer` rasterizes a fixed 24 x 22 pt image at 4x scale and caches a bounded set of images keyed by provider, status, rounded utilization, ordinal, stale state, and appearance. Rendering is event-driven: state/rotation/appearance changes cause a new label; no `TimelineView`, continuous animation, or display timer is attached to the label itself.

## Security boundaries

- CC Switch SQLite is read-only.
- Keychain and Claude credential file access are read-only.
- Credentials are held only in internal request-path values and are excluded from public models.
- Official requests go only to fixed HTTPS URLs; Sub2API requests go to the user-configured origin.
- The app has no telemetry or project-operated backend.
- `NSAllowsArbitraryLoads=true` is a blanket ATS exception. It permits an HTTP Sub2API endpoint, where bearer credentials can be exposed in plaintext on the network.
- CC Switch schema and official subscription APIs are undocumented integration boundaries and may change independently.

See [Privacy](PRIVACY.md) for the data inventory and [Security](../SECURITY.md) for reporting.

## Tests

The suite uses Swift Testing and runs with:

```bash
swift test
```

Coverage includes SQLite fixtures and target classification, direct-token precedence, all three HTTP paths, partial and transient failures, credential redaction, snapshot permissions, preference behavior, formatting boundaries, content-fit geometry, macOS scroll fallbacks, ring-state plans, resource loading, and pixel-level menu label rendering checks. External endpoints are replaced by injected transports and synthetic fixtures; tests do not require real credentials.
