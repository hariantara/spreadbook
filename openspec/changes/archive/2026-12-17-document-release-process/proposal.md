## Why

From 0.6.0 releases must include a signed update feed, and losing the signing key would cut installed apps off from updates. The release steps lived only in the README and in the maintainer's head.

## What Changes

- New `release-process` spec: version numbers, commit/tag/changelog, release assets, signing key custody.
- `docs/releasing.md`: step-by-step release guide, key backup and restore, local update test, why the app has the library-validation entitlement.
- `CHANGELOG.md` with every version from 0.1.0 to 0.6.0.
- README: screenshots of group selection, group resize and library multi-select; links to the guide and changelog.

## Capabilities

### New Capabilities

- `release-process`: how a version is built, signed and published.

### Modified Capabilities

None.

## Impact

Documentation only; no app code changes.
