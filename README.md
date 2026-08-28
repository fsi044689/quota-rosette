<p align="center">
  <img src="Resources/Brand/QuotaRosette.svg" width="168" alt="QuotaRosette logo">
</p>

<h1 align="center">QuotaRosette</h1>

<p align="center"><strong>See your Codex and Claude quotas at a glance, right from the Mac menu bar.</strong></p>

<p align="center">
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-000000?logo=apple">
  <img alt="Swift 6.2" src="https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/License-MIT-blue.svg"></a>
</p>

<p align="center"><a href="README.zh-CN.md">简体中文</a></p>

Native, local-first macOS menu bar monitor for Codex, Claude, and Sub2API quotas, built around an existing [CC Switch](https://github.com/farion1231/cc-switch) setup. QuotaRosette reads CC Switch's SQLite database without modifying it, queries each supported usage endpoint independently, and also provides the `usage-monitor` JSON CLI.

The GUI automatically follows the first system preferred language after each app launch: identifiers starting with `zh` use Chinese; every other language, or no preferred language, uses English. There is no in-app language switcher.

## Screenshots

<p align="center">
  <img src="docs/images/overview.png" width="700" alt="QuotaRosette Overview mode with official quota rings and Sub2API daily spend rows">
</p>
<p align="center"><strong>Overview</strong></p>

<p align="center">
  <img src="docs/images/all.png" width="520" alt="QuotaRosette All mode with detailed official and Sub2API quota rails">
</p>
<p align="center"><strong>All</strong></p>

<p align="center"><sub>The screenshots use the Chinese GUI. Provider names, usage values, limits, balances, and reset times shown above are synthetic.</sub></p>

## Support matrix

| Source | Which CC Switch providers are monitored | Credential/config source | Menu bar metric |
|---|---|---|---|
| Codex Official | Every Codex provider categorized as `official` with ChatGPT auth | Provider `settings_config` in `~/.cc-switch/cc-switch.db` | 5-hour utilization only |
| Codex Sub2API | Multiple Codex providers whose active model provider has `base_url` and `experimental_bearer_token` | Provider TOML embedded in CC Switch `settings_config`; direct-token configuration takes precedence over stale OAuth data | Daily USD usage / daily USD limit only |
| Claude Official | Only the current Claude provider, and only when categorized as `official` | Provider identity from CC Switch; credential from the `Claude Code-credentials` Keychain item, falling back to `~/.claude/.credentials.json` only when the item is absent | 5-hour utilization only |

Other Claude providers and other CC Switch applications are ignored. QuotaRosette observes CC Switch state; it does not add, edit, switch, or reauthenticate providers.

### Overview and All

- **Overview** shows official-provider 5-hour and 7-day gauges and one daily spend/limit row per Sub2API provider. A common three-official/two-Sub2API layout is 420 x 376 pt; the height remains content-fit for other provider counts.
- **All** shows every official usage window returned by the service, plus available balance, credit, extra-usage, and Sub2API daily/weekly/monthly subscription metrics. It grows with the available fields and scrolls at the 620 pt window-height cap.
- Sub2API `daily_usage` history and per-model statistics remain available in CLI JSON but are not rendered as history charts in the app.

### Refresh, cache, and errors

The app refreshes on launch, every 120 seconds, after system wake, at the local calendar-day boundary, and on manual refresh. A non-forced refresh within 30 seconds of the last snapshot is skipped. Providers are queried independently and concurrently, so one failure does not hide successful sources.

The last snapshot is loaded at startup from `~/Library/Application Support/AIUsageMonitor/snapshot.json`. On a transient network, timeout, rate-limit, or server failure, the previous successful value for that provider is retained and marked **cached/stale**. A non-transient authentication or configuration error replaces only that provider with an error. A CC Switch database read failure appears as a source warning and preserves any already loaded snapshot.

The 24 x 22 pt menu bar label rotates through enabled providers every 5 seconds by default (3 seconds is optional). Its ring uses the same metric documented in the support matrix:

| Ring state | Meaning |
|---|---|
| Solid track and progress arc | Fresh value; brand color below 70%, orange from 70% to below 90%, red at 90% or above |
| Start tick | A fresh, exact 0% value |
| Dashed track and dimmed arc | A transient refresh failed; the displayed value is stale |
| Orange gap ring | A non-transient provider error |
| Split half-rings with muted icon | No usable metric is available |

Providers in the same category receive a small ordinal badge. Rendering is event-driven: the label is regenerated only when provider state, rotation, or appearance changes; it has no continuously updating view or animation.

## Requirements

To run the app:

- macOS 13 Ventura or later
- An installed and configured CC Switch database at `~/.cc-switch/cc-switch.db`
- Network access to the applicable official services and/or your configured Sub2API endpoints

To build from source:

- Xcode 26.2 with Swift 6.2
- The macOS SDK, command-line tools, and system SQLite supplied by Xcode/macOS

## Install a release

1. Download the `QuotaRosette-v0.1.0-macos-arm64-adhoc.zip` and matching `.sha256` file from the [v0.1.0 release](https://github.com/fsi044689/quota-rosette/releases/tag/v0.1.0).
2. Verify the download in Terminal from the download directory:

   ```bash
   shasum -a 256 -c QuotaRosette-v0.1.0-macos-arm64-adhoc.zip.sha256
   ```

3. Unzip it and move `QuotaRosette.app` to `/Applications`.
4. Because this release is ad-hoc signed, not Developer ID signed or notarized, Control-click or right-click `QuotaRosette.app`, choose **Open**, then confirm **Open**. This is the expected first-launch Gatekeeper path for the current release.

Launch at Login is available in current source builds but is not included in the published v0.1.0 binary. It is off by default and requires QuotaRosette to be in `/Applications`. After moving it, use the app's **Startup** settings. Whether an ad-hoc-signed build can register depends on macOS accepting its current signature. If the service is unavailable or requires approval, use the provided button to inspect **System Settings > General > Login Items**.

The v0.1.0 binary is Apple silicon (`arm64`). It is not a Universal binary and is not distributed through the Mac App Store.

On first Claude refresh, macOS may ask whether QuotaRosette can access the `Claude Code-credentials` Keychain item. Choose **Allow** if you want Claude usage. Denying access affects Claude only; Codex and Sub2API providers continue independently. QuotaRosette never modifies the item.

## Build from source

```bash
git clone https://github.com/fsi044689/quota-rosette.git
cd quota-rosette
swift test
scripts/build-app.sh
open dist/QuotaRosette.app
```

`scripts/build-app.sh` builds the release configuration, creates `dist/QuotaRosette.app`, bundles the menu icons, verifies those resources, and applies an ad-hoc signature. It does not create a Developer ID signature or submit the app for notarization.

## Command line

The executable remains named `usage-monitor`:

```bash
swift run usage-monitor providers
swift run usage-monitor usage
swift run usage-monitor usage --provider <cc-switch-provider-id>
swift run usage-monitor usage --compact
swift run usage-monitor providers --db /path/to/cc-switch.db
```

For a release CLI binary:

```bash
swift build -c release --product usage-monitor
.build/release/usage-monitor --help
```

The CLI writes snapshots or provider descriptors as JSON. Credentials, API keys, account IDs, and email addresses are not part of those output models.

## Privacy and security

QuotaRosette has no telemetry, analytics, advertising, update service, or project-operated backend. It opens CC Switch SQLite with `SQLITE_OPEN_READONLY`. Tokens are used in memory for their request and do not enter public models, CLI JSON, the snapshot cache, `UserDefaults`, or application logs.

Usage requests necessarily send credentials to either fixed official endpoints (`chatgpt.com` and `api.anthropic.com`) or the Sub2API endpoint configured by the user in CC Switch. The app currently sets `NSAllowsArbitraryLoads=true`. This blanket App Transport Security exception permits plain HTTP: if a Sub2API URL uses public-network HTTP, its bearer token and response can cross the network without TLS. Use HTTPS endpoints you trust.

The local snapshot contains provider IDs, provider names, current-state metadata, timestamps, usage values, and service errors. Its directory is forced to mode `0700` and the file to `0600`. Provider IDs disabled by the user and UI preferences are stored under compatibility-preserving `AIUsageMonitor.*` keys in the app's `UserDefaults`. See [Privacy](docs/PRIVACY.md) for exact paths and clearing instructions, and [Security](SECURITY.md) for reporting vulnerabilities.

QuotaRosette depends on undocumented CC Switch schema details and internal OpenAI/Anthropic subscription APIs. They can change without notice. This project is independent, unofficial, and not endorsed by CC Switch, OpenAI, or Anthropic.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Privacy](docs/PRIVACY.md)
- [Contributing](CONTRIBUTING.md)
- [Support](SUPPORT.md)
- [Release process](docs/RELEASING.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## License

QuotaRosette source code is available under the [MIT License](LICENSE). Third-party code and identification-only brand assets have separate terms described in [Third-Party Notices](THIRD_PARTY_NOTICES.md).
