# Releasing Spreadbook

Every release ships a DMG **and** a signed update feed (`appcast.xml`) on a GitHub release. Apps from 0.6.0 on read the feed from the latest release, so a release without `appcast.xml` is never offered to users.

## Steps

1. **Version.** In `project.yml`, raise `MARKETING_VERSION` (e.g. `0.6.1`) and `CURRENT_PROJECT_VERSION` (the build number, by one). Sparkle compares the build number, so it must always go up.
2. **Specs.** Update `openspec/specs/` for any behaviour that changed and archive the change in `openspec/changes/archive/`. Check with `openspec validate --all --strict`.
3. **Notes.** Add the version to `CHANGELOG.md`.
4. **Commit and tag.** Commit as `vX.Y.Z: <summary>`, tag `vX.Y.Z`, push `main` and the tag. No Claude co-author line.
5. **Build.** `./scripts/build-dmg.sh` → `dist/Spreadbook-X.Y.Z.dmg` (Universal, ad-hoc signed).
6. **Feed.** Write the update window's notes as a short HTML file, then:
   ```bash
   ./scripts/make-appcast.sh dist/Spreadbook-X.Y.Z.dmg notes.html   # → dist/appcast.xml
   ```
   macOS may ask to let `sign_update` use the Keychain; allow it.
7. **Publish.**
   ```bash
   gh release create vX.Y.Z dist/Spreadbook-X.Y.Z.dmg dist/appcast.xml \
     --title "Spreadbook X.Y.Z" --notes-file release-notes.md
   ```
8. **Check** that the feed is live:
   ```bash
   curl -sL https://github.com/hariantara/spreadbook/releases/latest/download/appcast.xml | grep shortVersionString
   ```

## The signing key

Updates are signed with an EdDSA key made once with Sparkle's `generate_keys`.

- The **private key** lives in the maintainer's login Keychain (a password item for `https://sparkle-project.org`, account `ed25519`). A backup is kept outside the computer (a locked note or password manager). Never commit it, email it or upload it: anyone who has it can sign an update that every installed Spreadbook trusts.
- The **public key** is in `project.yml` (`SUPublicEDKey`) and inside every app.
- **New Mac:** restore the key from the backup before releasing:
  ```bash
  build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys -f spreadbook-sparkle-key.txt
  rm spreadbook-sparkle-key.txt
  ```
  (Run `./scripts/build-dmg.sh` once first so Sparkle's tools are downloaded.)
- **Check** which key the Keychain holds: `generate_keys -p` must print the same value as `SUPublicEDKey`.
- **Lost key:** installed apps can no longer be updated. Make a new key, put its public key in `project.yml`, and ask users to download the next version by hand once.

## Testing an update locally

1. Build two Release copies with a test bundle id, e.g. 0.6.0 (build 13) and 0.6.1 (build 14):
   ```bash
   xcodebuild -project Spreadbook.xcodeproj -scheme Spreadbook -configuration Release \
     -derivedDataPath /tmp/sb-old MARKETING_VERSION=0.6.0 CURRENT_PROJECT_VERSION=13 \
     PRODUCT_BUNDLE_IDENTIFIER=com.spreadbook.updatetest.debug build
   ```
2. Put the newer app in a DMG and write a feed pointing at a local server:
   ```bash
   ./scripts/make-appcast.sh feed/Spreadbook-0.6.1.dmg notes.html http://127.0.0.1:8765/ feed/appcast.xml
   (cd feed && python3 -m http.server 8765 --bind 127.0.0.1)
   ```
3. Run the older app with `SPREADBOOK_FEED_URL=http://127.0.0.1:8765/appcast.xml` and choose Check for Updates….

Debug builds never check for updates unless `SPREADBOOK_FEED_URL` is set.

## Why the app has `disable-library-validation`

The app is ad-hoc signed, while `Sparkle.framework` keeps its own developer signature. With the hardened runtime, macOS refuses to load a framework signed by another team ("different Team IDs"), so `Supporting/Spreadbook.entitlements` turns that check off. With a Developer ID signature (`SIGN_IDENTITY=…`), the framework is re-signed with the same team and the entitlement could then be removed (test the build first).
