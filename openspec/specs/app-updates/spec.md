# App Updates Specification

## Purpose

Lets people who installed Spreadbook from the DMG get new versions without downloading and dragging the app again, using Sparkle and a signed feed attached to each GitHub release.

## Requirements

### Requirement: Check for updates
The app SHALL offer Spreadbook → Check for Updates…, which checks the feed at the latest GitHub release and shows either the new version with its release notes, Install Update and Skip This Version, or that Spreadbook is up to date. The item SHALL be disabled while a check is already running.

#### Scenario: Newer version available
- **WHEN** 0.6.0 is installed, 0.6.1 is the latest release and the user chooses Check for Updates…
- **THEN** a window says "Spreadbook 0.6.1 is now available—you have 0.6.0" and shows the 0.6.1 notes

#### Scenario: Already up to date
- **WHEN** the installed version is the latest release and the user checks for updates
- **THEN** the app says Spreadbook is up to date

### Requirement: Automatic checks with the user's permission
The app SHALL NOT check for updates on its first launch. On a later launch it SHALL ask once whether to check automatically; if the user agrees it SHALL check about once a day in the background. No other information SHALL be sent beyond the request for the feed and the download.

#### Scenario: User declines
- **WHEN** the user answers no to automatic checks
- **THEN** the app only checks when the user chooses Check for Updates…

### Requirement: Install and relaunch
Choosing Install Update SHALL download the DMG, verify it, replace the installed app in place, and relaunch it, keeping the user's albums, autosave, presets and templates. A replaced app SHALL NOT be quarantined, so the Gatekeeper prompt does not appear again.

#### Scenario: Update in place
- **WHEN** the user installs 0.6.1 over 0.6.0 in Applications
- **THEN** Spreadbook relaunches as 0.6.1 from the same place with the same autosaved album

### Requirement: Only signed updates are installed
The app SHALL contain the public EdDSA key and SHALL refuse any update whose signature in the feed does not match the downloaded file. Each release SHALL attach appcast.xml, made by scripts/make-appcast.sh with the maintainer's private key, next to the DMG.

#### Scenario: Tampered download
- **WHEN** the downloaded DMG does not match the signature in appcast.xml
- **THEN** the update is not installed and an error is shown

### Requirement: Debug builds do not update
Debug builds SHALL NOT check for updates unless the SPREADBOOK_FEED_URL environment variable names a test feed, which also overrides the feed in any build for testing.

#### Scenario: Test feed
- **WHEN** a build is launched with SPREADBOOK_FEED_URL pointing at a local appcast.xml
- **THEN** Check for Updates… reads that feed instead of GitHub
