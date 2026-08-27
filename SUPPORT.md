# Support

QuotaRosette is a community project with best-effort support. It is not affiliated with or supported by CC Switch, OpenAI, or Anthropic.

## Start here

1. Read the [README](README.md) for the exact support matrix and installation requirements.
2. Follow [Troubleshooting](docs/TROUBLESHOOTING.md) for database, Keychain, endpoint, cache, and Gatekeeper problems.
3. Run the CLI to separate data-source failures from menu bar UI problems:

   ```bash
   swift run usage-monitor providers
   swift run usage-monitor usage
   ```

4. Search [existing issues](https://github.com/fsi044689/quota-rosette/issues) before opening a new one.

## Opening an issue

Use [GitHub Issues](https://github.com/fsi044689/quota-rosette/issues/new) for reproducible bugs and focused feature requests. Include:

- QuotaRosette version and whether it came from a release or source build;
- macOS version and Mac architecture;
- CC Switch version, if known;
- provider category: Codex Official, Claude Official, or Sub2API;
- expected and actual behavior;
- minimal steps to reproduce;
- exact error **code** when available, with private message content redacted.

Do not attach a CC Switch database, credential file, Keychain export, token, account ID, email, unredacted JSON, HTTP capture, crash dump, or log bundle. Reproduce with synthetic data when possible.

## What this project cannot support

- CC Switch account setup, provider purchasing, or provider switching;
- restoring expired OpenAI or Anthropic credentials;
- diagnosing an operator's private Sub2API service without a sanitized reproduction;
- Mac App Store, automatic updates, Developer ID signing, or notarization for the current release;
- undocumented provider types outside the published support matrix.

For a suspected security vulnerability, do not open an issue. Follow [Security](SECURITY.md) and use GitHub private vulnerability reporting.
