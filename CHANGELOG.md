# Changelog

All notable changes to Taplet are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.1] - 2026-12-18

- Added Homebrew installation support.
- Improved Accessibility guide and auto-cleanup of stale entries.
- Auto-reopen Taplet after granting Accessibility, plus a Relaunch button in Settings.

## [1.0.0] - 2026-12-17

### Added
- Double-tap detection for `⌘ Command`, `⌥ Option`, `⌃ Control`, and `⇧ Shift` with up to 7 independent left/right gestures.
- Three action types: launch/focus apps, send recorded keyboard shortcuts (including global macOS system shortcuts), and open URL schemes with live app-icon preview.
- Configurable double-tap interval (`200–600 ms`), launch at login (`SMAppService`), hideable menu bar icon, and floating drag-to-authorize Accessibility guide.
- Bundled localizations for English, Simplified Chinese, and Traditional Chinese with automatic system language detection.
- Universal binary (`arm64` + `x86_64`) build, DMG packaging (`dmg.sh`), unified test runner (`Tests/run.sh`), and GitHub Actions CI/Release workflows.
