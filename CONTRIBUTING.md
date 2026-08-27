# Contributing to QuotaRosette

Thank you for helping improve QuotaRosette. Contributions should preserve its read-only, local-first security boundary and its compatibility with existing CC Switch installations.

By participating, you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before opening a change

- Use [GitHub Issues](https://github.com/fsi044689/quota-rosette/issues) for reproducible bugs and focused feature proposals.
- Use [GitHub private vulnerability reporting](https://github.com/fsi044689/quota-rosette/security/advisories/new) for security issues. Do not open a public issue containing a token, database, credential file, response dump, or other private data.
- Check [Support](SUPPORT.md) and [Troubleshooting](docs/TROUBLESHOOTING.md) for usage questions.

## Development environment

Source builds require macOS, Xcode 26.2, and Swift 6.2. The package targets macOS 13 or later.

```bash
git clone https://github.com/fsi044689/quota-rosette.git
cd quota-rosette
swift test
scripts/build-app.sh
```

The app bundle is written to `dist/QuotaRosette.app`; the CLI remains `usage-monitor`.

## Change guidelines

1. Keep `CCSwitchRepository` read-only. QuotaRosette must not update CC Switch providers, state, or credentials.
2. Keep credentials out of public `Codable` models, JSON output, snapshots, preferences, logs, errors, and test failure messages.
3. Preserve independent provider failures. A failing endpoint must not discard another provider's successful result.
4. Treat CC Switch schema and official usage endpoints as unstable integration boundaries. Add fixtures and tests for any parsing change.
5. Keep macOS 13 compatibility unless a separately discussed change updates the declared platform and fallback paths.
6. Do not rename the bundle identifier, `AIUsageMonitor.*` preference keys, or cache directory casually; they are retained for compatibility.
7. Update the English README first and mirror user-facing changes in `README.zh-CN.md`.

Use the repository's existing Swift style: two-space indentation, focused types, and comments only where behavior is not self-explanatory. Avoid unrelated formatting or refactoring in the same pull request.

## Testing

Run the full suite before submitting:

```bash
swift test
```

For app-bundle changes, also run:

```bash
scripts/build-app.sh
codesign --verify --deep --strict --verbose=2 dist/QuotaRosette.app
```

Tests that exercise credentials or endpoint payloads must use synthetic values. Never commit a real CC Switch database, Keychain export, `~/.claude/.credentials.json`, access token, account ID, email address, or unredacted network response.

## Pull requests

A pull request should:

- explain the observed behavior and intended behavior;
- remain limited to one coherent change;
- include tests proportional to the affected security and integration surface;
- update public documentation when behavior, requirements, privacy, or compatibility changes;
- identify any user-visible limitation that remains;
- confirm that no secret or personal environment data is included.

Maintainers may ask for a smaller patch or additional fixtures when a change crosses provider, caching, or credential boundaries.
