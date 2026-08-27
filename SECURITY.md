# Security Policy

## Supported versions

Security fixes are applied to the latest release and the default branch. Older release lines may not receive patches.

| Version | Supported |
|---|---|
| 0.1.x | Yes |
| Earlier/unreleased builds | No guarantee |

## Report a vulnerability privately

Use this repository's [GitHub private vulnerability reporting](https://github.com/fsi044689/quota-rosette/security/advisories/new). Do not disclose a suspected vulnerability in a public issue or discussion before maintainers have assessed it.

Include the affected version, macOS version, impact, minimal reproduction steps, and a redacted description of the relevant provider type or endpoint. Screenshots are acceptable only after all private values are removed.

**Never attach or paste:**

- `~/.cc-switch/cc-switch.db` or any SQLite copy;
- `~/.claude/.credentials.json` or Keychain exports;
- access tokens, refresh tokens, API keys, bearer headers, account IDs, or emails;
- CLI JSON or app snapshot dumps unless you have reviewed and minimized every field;
- unredacted HTTP captures, crash dumps, system profiles, or logs.

If proof of impact needs sensitive material, describe what exists and wait for maintainers to request a safer, minimized reproduction. GitHub's private advisory thread is the only project-provided reporting channel; the project does not publish a security email address.

## Security-sensitive boundaries

Reports are especially useful when they involve credential disclosure, wrong-endpoint request routing, writes to CC Switch data, unsafe cache permissions, secrets entering JSON or diagnostics, or bypasses of provider isolation.

QuotaRosette deliberately permits user-configured Sub2API URLs and currently ships with `NSAllowsArbitraryLoads=true`. Plain HTTP is therefore possible and exposes bearer credentials to network interception. That documented risk is not itself a vulnerability, but unexpected routing, credential reuse across providers, or a failure to disclose the active endpoint may be.

The project relies on unofficial CC Switch schema details and internal OpenAI/Anthropic usage APIs. Compatibility breakage without a security impact belongs in a public issue after removing private data.

## Disclosure process

Maintainers will use the private advisory to clarify impact, coordinate a fix, and agree on disclosure timing. Please allow a reasonable remediation period before publication. Credit is offered when requested and when doing so is safe.
