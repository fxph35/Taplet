# Taplet

[![Release](https://img.shields.io/github/v/release/fxph35/Taplet)](https://github.com/fxph35/Taplet/releases/latest)
[![CI](https://github.com/fxph35/Taplet/actions/workflows/ci.yml/badge.svg)](https://github.com/fxph35/Taplet/actions/workflows/ci.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white)
![Universal](https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-orange)
![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-F05138?logo=swift&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**English** · [简体中文](README.zh-CN.md)

**Double-tap a modifier key to launch an app, send a keyboard shortcut, or open a URL.**

Taplet is a lightweight (~1.5 MB), zero-dependency macOS menu bar app built with SwiftUI and AppKit. Everything runs locally with no network access. Double-tap the left <kbd>⌘</kbd> to open the Updates page in the Mac App Store and the right <kbd>⌘</kbd> to open Safari. You can still press <kbd>⌘</kbd> + <kbd>C</kbd> to copy as usual.

![Taplet preview showing shared bindings in light mode and separate left and right Command bindings in dark mode.](.github/assets/Taplet-en.png)

## One action per double-tap

Choose <kbd>⌘ Command</kbd>, <kbd>⌥ Option</kbd>, <kbd>⌃ Control</kbd>, or <kbd>⇧ Shift</kbd>, then decide how the two sides of your keyboard should work.

- **Shared** runs the same action on either side. Tap the same key twice.
- **Separate** lets you assign a different action to each side. To use only the right key, leave the left side empty. To remove an action, open its menu and choose **Clear binding**.

Control uses one binding. With Command, Option, and Shift set to **Separate**, you can assign up to **seven gestures**. Each double-tap runs one action.

| Double-tap | Action | Example | Result |
| --- | --- | --- | --- |
| Left ⌘ | URL Scheme | `macappstore://showUpdatesPage` | Open the Updates page in the Mac App Store |
| Right ⌘ | App | Safari | Launch Safari or bring it to the front |
| Either ⌥ | Shortcut | <kbd>⌘</kbd> + <kbd>⇧</kbd> + <kbd>5</kbd> | Show the macOS screenshot toolbar |

## Install

Requires macOS 13 or later (Universal: Apple Silicon & Intel).

### Homebrew (Recommended)

```sh
brew tap fxph35/taplet https://github.com/fxph35/Taplet
brew install --cask fxph35/taplet/taplet
```

Clears the macOS quarantine attribute automatically. To upgrade later, run `brew upgrade --cask taplet`.

### Direct Download

Download the latest `.dmg` from [Releases](https://github.com/fxph35/Taplet/releases), open it, and drag **Taplet.app** into **Applications**. Because browser-downloaded builds are ad-hoc signed rather than notarized with an Apple Developer ID, run this command if macOS warns that Taplet is damaged or unverified:

```sh
xattr -cr /Applications/Taplet.app
```

## Build from source

Open [Taplet.xcodeproj](Taplet.xcodeproj) in Xcode, select **Taplet → My Mac**, and press **⌘R**.

To build from the command line, install Xcode or the Xcode Command Line Tools and run this command from the project root.

```sh
bash build.sh
```

The script builds `Taplet.app` for your Mac’s architecture in the current directory. Move it to Applications before launching it, or run `open ./Taplet.app` to try it locally. To package a Universal `.dmg` or run the test suite:

```sh
bash dmg.sh        # Build Universal (arm64 + x86_64) DMG
bash Tests/run.sh  # Run all unit, event, guide, and localization tests
```

On first launch, Taplet tries to register as a login item. Open the gear in the upper right for launch at login, menu bar visibility, language, timing and Accessibility. If the icon is hidden, reopen Taplet from Finder or Spotlight to return to Settings.

## Try your first double-tap

1. Click the **Taplet** icon in the menu bar. When prompted, allow Taplet in **System Settings → Privacy & Security → Accessibility**. Taplet uses this permission to detect double-taps across apps and send shortcuts. Drag Taplet from the guide into the Accessibility list and turn it on. If it is already listed, just turn it on. You can also add it with **+**.
2. Select **Command → Shared**. Choose **URL Scheme** and enter `macappstore://showUpdatesPage` to open the Updates page in the Mac App Store.
3. Click **▶** to test the binding. This runs the action immediately.
4. Close the panel and quickly press and release the same <kbd>⌘</kbd> key twice.

To record a **Shortcut**, press the key combination you want to send. Press <kbd>Esc</kbd> to cancel recording. The active app or macOS handles the shortcut when you trigger it.

As you type, Taplet shows the name and icon of the app macOS associates with the URL. Editing the field won’t open the link.

## Troubleshooting

- **The play button works, but double-tapping doesn’t.** Check that Taplet is enabled, Accessibility access is granted, and the correct side is bound. The double-tap interval defaults to 325 ms. You can adjust it from 200 to 600 ms in the top-right settings menu.
- **A URL won’t open.** Check that the target app is installed and supports that URL. To launch the app directly, choose **App**.
- **Two tools respond to the same gesture.** Disable the gesture in the other tool or assign it to the opposite side in Taplet.

## Permissions and privacy

Taplet detects double-taps locally. Pressing a regular key, clicking a mouse button, or scrolling cancels a pending double-tap. Taplet stores bindings, the double-tap interval, and language preferences locally in `UserDefaults`. When you open a URL, the receiving app gets the full address. Keep passwords and tokens out of your bindings.

## Adding a language

In Xcode, add a localization to the project for both `Localizable.strings` and `InfoPlist.strings`. Keep the files under [Taplet/Languages](Taplet/Languages) in a folder such as `ja.lproj`. Translate the values, including the language's own name in `language.name`, and preserve the keys and `%@` placeholders.

The command-line build copies every `.lproj` folder. Taplet lists bundled languages automatically and falls back to English for missing strings. Run `bash Tests/Localization/test.sh` to check key coverage, placeholders and saved preferences.

## Contributing

Open an issue to share a use case or report a bug. For missed or accidental double-taps, include your macOS version, keyboard model, which side you pressed, the double-tap interval, and the exact key sequence. Please redact private file paths and URL parameters from screenshots.

## License

[MIT](LICENSE)
