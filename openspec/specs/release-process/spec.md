# Release Process Specification

## Purpose

How a Spreadbook version is built and published so that people can download it and installed apps can update to it safely. The step-by-step guide is docs/releasing.md.

## Requirements

### Requirement: Version numbers
Each release SHALL raise MARKETING_VERSION in project.yml to the new vX.Y.Z and raise CURRENT_PROJECT_VERSION by one. The build number SHALL never go down, because installed apps compare it to decide whether an update is newer.

#### Scenario: Patch release
- **WHEN** 0.6.0 (build 13) is followed by a fix release
- **THEN** the new release is 0.6.1 with build 14

### Requirement: Commit, tag and changelog
Each release SHALL be one commit titled "vX.Y.Z: summary" on main with a tag vX.Y.Z pushed to GitHub, SHALL add an entry to CHANGELOG.md, and SHALL update the OpenSpec specs and archive the change for any behaviour that changed. Commits SHALL NOT carry a Claude co-author line.

#### Scenario: Tag matches the app
- **WHEN** the tag v0.6.1 is pushed
- **THEN** the app built from it reports version 0.6.1 in About Spreadbook

### Requirement: Release assets
Each GitHub release SHALL attach Spreadbook-X.Y.Z.dmg built with scripts/build-dmg.sh and appcast.xml made by scripts/make-appcast.sh from that same DMG, and SHALL be marked Latest. The feed's download URL SHALL point at the DMG of that release.

#### Scenario: Missing feed
- **WHEN** a release is published without appcast.xml
- **THEN** installed apps cannot find it, so the release must be fixed by uploading appcast.xml

#### Scenario: Feed check
- **WHEN** the release is published
- **THEN** the latest-release appcast.xml URL returns the new version and its signature verifies against the downloaded DMG

### Requirement: Signing key custody
The EdDSA private key SHALL stay in the maintainer's Keychain with a backup kept off the computer in a locked or encrypted place, and SHALL never be committed, emailed or uploaded. Before releasing from a new Mac the key SHALL be restored from the backup, and generate_keys -p SHALL print the same public key as SUPublicEDKey.

#### Scenario: New Mac
- **WHEN** the maintainer releases from a new Mac
- **THEN** they restore the key with generate_keys -f before running make-appcast.sh

#### Scenario: Wrong key
- **WHEN** the Keychain holds a key whose public key differs from SUPublicEDKey
- **THEN** no release is published until the right key is restored, because installed apps would reject the update
