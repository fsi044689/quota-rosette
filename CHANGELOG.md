# Changelog

All notable changes to QuotaRosette are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-08-27

### Added

- Native macOS 13+ `MenuBarExtra` app for Codex Official, multiple direct-token Sub2API providers, and the current Claude Official provider from CC Switch.
- Overview and All views with provider filtering, 3/5-second menu-label rotation, event-driven usage rings, and accessibility descriptions.
- Read-only SQLite discovery, per-provider concurrent queries, transient-error stale-value retention, and a permission-hardened local snapshot.
- `usage-monitor` JSON CLI for provider discovery and usage queries.
- Source build script producing the ad-hoc-signed `dist/QuotaRosette.app` bundle.
- English and Simplified Chinese project documentation, privacy/security disclosures, troubleshooting, and release notes.

### Security

- Credential types remain internal and non-`Codable`; secrets are excluded from JSON, cache, preferences, and application logs.
- Snapshot directory and file permissions are enforced as `0700` and `0600`.

### Known limitations

- The v0.1.0 release binary is Apple silicon (`arm64`) only.
- Distribution is ad-hoc signed, without Developer ID, notarization, Mac App Store delivery, or automatic updates.
- The app retains a blanket `NSAllowsArbitraryLoads=true` ATS exception for user-configured Sub2API compatibility.
- CC Switch schema details and official usage APIs are unofficial, internal integration points and can change without notice.
- Only the current Claude Official provider is supported; Sub2API history and model statistics are available in CLI JSON but are not charted in the app.

[Unreleased]: https://github.com/fsi044689/quota-rosette/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/fsi044689/quota-rosette/releases/tag/v0.1.0
