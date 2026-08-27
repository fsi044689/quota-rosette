# Releasing QuotaRosette

This is the manual release procedure for the current ad-hoc distribution model. It does not create a Developer ID signature, notarization ticket, Mac App Store package, Universal binary, or automatic update feed.

## Prerequisites

- A clean release worktree on the intended tag commit
- Xcode 26.2 and Swift 6.2
- macOS 13+ as the declared runtime baseline
- Permission to create a GitHub release for `fsi044689/quota-rosette`

Use only synthetic fixtures during release verification. Do not inspect or publish a contributor's real database, token, credential file, cache, or HTTP capture.

## 1. Prepare metadata

1. Choose a semantic version such as `0.1.0`.
2. Update `CFBundleShortVersionString` and increment `CFBundleVersion` in `Resources/Info.plist`.
3. Move relevant entries from `CHANGELOG.md` into the dated version section.
4. Update `docs/releases/vX.Y.Z.md` with features, install steps, signing status, architecture, privacy-impacting changes, and known limitations.
5. Confirm README requirements and release filenames match the planned assets.
6. Review `THIRD_PARTY_NOTICES.md` and `Package.resolved` for dependency/license changes.

Do not change the bundle identifier, `AIUsageMonitor.*` preference keys, or cache path as part of routine versioning; they are compatibility identifiers.

## 2. Test and build

From the repository root:

```bash
swift test
rm -rf dist/QuotaRosette.app
scripts/build-app.sh
```

The script performs a release SwiftPM build, creates `dist/QuotaRosette.app`, copies and validates icon resources, and runs ad-hoc signing with `codesign --sign -`.

Verify the result:

```bash
codesign --verify --deep --strict --verbose=2 dist/QuotaRosette.app
codesign -dv --verbose=4 dist/QuotaRosette.app 2>&1
plutil -p dist/QuotaRosette.app/Contents/Info.plist
file dist/QuotaRosette.app/Contents/MacOS/UsageMonitorApp
```

Confirm the version, `LSMinimumSystemVersion=13.0`, `LSUIElement=true`, expected architecture, and ad-hoc signing. `spctl --assess` may reject an ad-hoc, non-notarized app; do not report that distribution as Gatekeeper-notarized.

Smoke-test on a supported Mac:

- launch and first-open Gatekeeper flow;
- provider discovery with a sanitized or disposable CC Switch setup;
- Keychain Allow and Deny behavior;
- Codex Official, Claude Official, and Sub2API partial failures;
- Overview/All switching and 620 pt scrolling;
- 3/5-second rotation and all ring states;
- cache creation and `0700`/`0600` permissions;
- CLI provider, all-usage, provider-filter, and compact JSON commands.

## 3. Package and checksum

The v0.1.0 release artifact is Apple silicon. Set the architecture label to the verified `file` result; do not label an archive `universal` unless both slices were deliberately built and verified.

```bash
VERSION=0.1.0
ARCH=arm64
ARCHIVE="QuotaRosette-v${VERSION}-macos-${ARCH}-adhoc.zip"
ditto -c -k --sequesterRsrc --keepParent dist/QuotaRosette.app "$ARCHIVE"
shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256"
shasum -a 256 -c "$ARCHIVE.sha256"
```

Extract the archive into a temporary directory and repeat `codesign --verify`, `plutil`, and `file` against the extracted app. The checksum file must contain only the public archive filename, not a private absolute path.

## 4. Tag and publish

1. Review the final diff and rerun the full tests on the exact commit.
2. Create an annotated `vX.Y.Z` tag and push it through the normal reviewed repository process.
3. In the GitHub Releases UI, create a release for that existing tag.
4. Use `docs/releases/vX.Y.Z.md` as the release description. Links in that file must be absolute GitHub URLs because the same Markdown is rendered outside the repository file tree.
5. Upload the `.zip` and `.zip.sha256` assets together.
6. State prominently that the app is ad-hoc signed, non-notarized, and must be opened through Finder's Control-click/right-click **Open** flow after checksum verification.
7. State the exact architecture and minimum macOS version. Do not claim Developer ID, notarization, Universal, Mac App Store, or automatic-update support.

## 5. Post-release verification

Download both public assets into a new directory and run:

```bash
shasum -a 256 -c QuotaRosette-vX.Y.Z-macos-ARCH-adhoc.zip.sha256
```

Unzip, verify the bundle again, and test the published first-open path. Check every link in the release description and README. Confirm the release is visible at `https://github.com/fsi044689/quota-rosette/releases/tag/vX.Y.Z`.

If an asset or disclosure is wrong, replace the draft before announcing it. If a published binary is materially wrong, document the correction; do not silently reuse a tag for different code.
