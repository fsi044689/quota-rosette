# Privacy

QuotaRosette is local-first, not offline-only. Provider discovery and state are local; current quota values require requests to the applicable usage services.

## What the app reads

### CC Switch

QuotaRosette opens this database read-only:

```text
~/.cc-switch/cc-switch.db
```

It reads supported provider IDs, names, app/category, order/current state, and `settings_config`. For supported Codex rows, `settings_config` can contain official access tokens/account IDs or Sub2API base URLs/direct tokens. Those secrets are parsed into internal in-memory request values only.

QuotaRosette does not insert, update, delete, migrate, lock for writing, or switch anything in CC Switch. See the upstream [CC Switch project](https://github.com/farion1231/cc-switch) for its own data practices.

### Claude credentials

For the current Claude Official provider, QuotaRosette first asks macOS Keychain for the generic-password item whose service is `Claude Code-credentials`. If the item is absent, it attempts to read:

```text
~/.claude/.credentials.json
```

The app does not create, update, delete, or export either source. A Keychain access prompt is controlled by macOS. Denying access prevents that Claude query but does not affect Codex/Sub2API queries.

## What leaves the Mac

QuotaRosette makes only quota requests needed for enabled supported providers:

| Provider | Destination | Data sent |
|---|---|---|
| Codex Official | `https://chatgpt.com/backend-api/wham/usage` | Bearer access token; optional ChatGPT account ID header |
| Claude Official | `https://api.anthropic.com/api/oauth/usage` | Bearer access token and required Anthropic beta header |
| Sub2API | User-configured origin with path replaced by `/v1/usage` | Configured bearer token |

The destination services see ordinary connection metadata such as IP address and request time. Their privacy terms, retention, and server behavior are controlled by their operators, not this project.

QuotaRosette has no telemetry, analytics, advertising, crash-reporting SDK, project-operated API, or update backend. It does not send quota data to a model or to the QuotaRosette maintainer.

## Tokens and sensitive identifiers

Tokens and API keys are intentionally absent from `ProviderDescriptor`, `ProviderUsage`, and `UsageSnapshot`. They therefore do not enter:

- CLI JSON or standard output;
- the app's JSON snapshot cache;
- `UserDefaults`;
- application logs (QuotaRosette does not implement a logging sink);
- UI labels and errors.

Codex account IDs and email addresses are also absent from output/cache models. An optional Codex account ID is used only as a header on its official request.

Do not assume arbitrary system diagnostics are safe to share: macOS, shells, proxies, or third-party debugging tools can capture information outside QuotaRosette's own output model.

## Data stored by QuotaRosette

### Snapshot

```text
~/Library/Application Support/AIUsageMonitor/snapshot.json
```

The snapshot may contain:

- provider ID, provider name, app, kind, and whether CC Switch marked it current;
- snapshot/query timestamps;
- plan labels, quota windows, reset timestamps, balances, subscription limits, token/cost aggregates, daily usage entries, model names/statistics, and service error messages returned by supported endpoints.

The directory is created or repaired with POSIX mode `0700`; the snapshot file is set to `0600`. These permissions restrict normal access to the current macOS user, but they do not protect against software already running with that user's privileges, backups, or a compromised account.

### Preferences

The app's bundle identifier remains `com.sylar.ai-usage-monitor` for compatibility. Its standard `UserDefaults` domain stores these implemented keys:

| Key | Value |
|---|---|
| `AIUsageMonitor.disabledProviderIDs` | CC Switch provider IDs the user disabled in QuotaRosette |
| `AIUsageMonitor.menuBarRotationSeconds` | `3` or `5` |
| `AIUsageMonitor.summaryMode` | `overview` or `all` |
| `AIUsageMonitor.glassEffectEnabled` | Boolean appearance preference |

Provider IDs can be sensitive correlators even though they are not credentials. Preferences do not contain tokens or usage snapshots.

## Clearing QuotaRosette data

Quit QuotaRosette first. To remove only the cached snapshot:

```bash
rm -rf "$HOME/Library/Application Support/AIUsageMonitor"
```

To remove all QuotaRosette preferences, including stored provider IDs:

```bash
defaults delete com.sylar.ai-usage-monitor
```

These commands do not remove or modify the CC Switch database, Claude credential file, or `Claude Code-credentials` Keychain item. QuotaRosette does not own those sources. Manage them through their originating applications or macOS Keychain Access only when you intend to remove the underlying login.

A later launch recreates preferences and the cache after successful reads/queries.

## Transport security and ATS

`QuotaRosette.app` currently declares:

```text
NSAppTransportSecurity.NSAllowsArbitraryLoads = true
```

This is a blanket App Transport Security exception retained for compatibility with user-configured Sub2API deployments. Official endpoints remain fixed HTTPS URLs in code, but a Sub2API URL can use HTTP. On a public or untrusted network, HTTP transmits its bearer token and quota response without TLS confidentiality or server authentication. Prefer a trusted HTTPS endpoint and verify the configured origin in CC Switch.

The exception is broader than the minimum ideal policy. It should be narrowed in a future release only with a migration plan for existing configurations.

## Unofficial integrations

QuotaRosette relies on the CC Switch database schema and internal OpenAI/Anthropic subscription usage endpoints. These are not stable public contracts for this project. They may change, reject requests, or expose different fields without notice. QuotaRosette is independent and is not endorsed by CC Switch, OpenAI, or Anthropic.
