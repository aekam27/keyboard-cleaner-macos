<p align="center">
  <img src="Resources/AppIcon-1024.png" width="112" alt="Keyboard Cleaner icon">
</p>

<h1 align="center">Keyboard Cleaner</h1>

<p align="center">
  A focused native macOS utility that pauses keyboard input while you clean.
</p>


[Download Keyboard Cleaner 1.1.0 for macOS](https://github.com/aekam27/keyboard-cleaner-macos/releases/download/v1.1.0/Keyboard-Cleaner-macOS.zip) · [Release notes and SHA-256 checksum](https://github.com/aekam27/keyboard-cleaner-macos/releases/tag/v1.1.0)

For macOS 13 or later on Apple silicon and Intel. The universal app is ad hoc signed and has no Apple notarization. Gatekeeper may prevent it from opening. You can also build it locally from this repository.

<p align="center">
  <img src="docs/ready.png" width="324" alt="Choose a duration and start the three-second countdown">
  <img src="docs/cleaning.png" width="468" alt="Cleaning display showing 48 seconds left, the unlock button and the Escape shortcut">
</p>

_SwiftUI screens rendered with a simulated session._

## Clean the keys

1. Unzip the download and move **Keyboard Cleaner.app** to Applications. Open the app and click **Enable Keyboard Lock**. Under **System Settings → Privacy & Security → Accessibility**, allow Keyboard Cleaner. Return to the app. **Check Again** refreshes the permission status.
2. Choose **30 seconds**, **1 minute** (default), **2 minutes**, **5 minutes** or **Manual**. Start the three-second countdown. You can cancel before the pause begins. Switching away during the countdown cancels it too.
3. Wait for **Typing paused** on the displays. A timed session turns orange for the last five seconds. Take your hands off the keys before the time runs out.
4. Click **Unlock Keyboard** on any display or hold **Escape** continuously for three seconds to finish early. Manual mode has no time limit.

## What the pause covers

The app uses a session event tap for keyboard, modifier and system-defined events. It checks for Escape locally and never records or transmits keystrokes. The mouse and trackpad stay available. macOS can handle protected input, hardware controls and power actions separately. Keep the Mac attended and use the system lock when you step away.

Sleep, display sleep, an inactive login session, loss of all displays, a disabled event tap or loss of Accessibility access ends cleaning. If the cover disappears, assume typing has resumed. Quit the app to end a session.

## Reproduce a display change

A display notification could queue a redraw, then unlock could hide the windows before the redraw ran. The old job put the cover back. Each job now checks that the session which requested it is still current.

Run this from the folder containing the app, or use `swift run KeyboardCleaner --replay` in the repository.

```sh
"./Keyboard Cleaner.app/Contents/MacOS/KeyboardCleaner" --replay
```

The replay uses a private notification center and counts redraws without opening windows, pausing input or requesting permission. Expect one queued update, **zero redraws after unlock** and **one redraw during the next active session**. A mismatch exits with a failure code.

## Build and test

Use a Mac with Xcode and a Swift 6 or later toolchain.

```sh
xcrun swift test
xcrun swift test -c release
./build_app.sh
cd dist
shasum -a 256 -c SHA256SUMS
```

The script packages both architectures, checks the ad hoc signature and runs the replay. It writes the app, ZIP and `SHA256SUMS` to `dist/` or to a directory passed as the first argument. Set `KEYBOARD_SCREENSHOTS` to an existing folder while running tests to export the offscreen views.

The tests use a simulated keyboard, display surface and permission state. For hardware checks, use a short timed session in an empty document. Check mouse unlock, a short and a sustained Escape press, automatic expiry, a display change and sleep in separate sessions. Verify that ordinary typing returns after each.

## How it started

The original version came together in about 20 minutes with OpenAI Codex. The starting idea was a single button that would pause typing long enough to wipe a keyboard. The first design pass led to a simpler native window, a countdown and two ways to unlock.
