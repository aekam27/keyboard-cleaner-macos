<p align="center">
  <img src="Resources/AppIcon-1024.png" width="112" alt="Keyboard Cleaner icon">
</p>

<h1 align="center">Keyboard Cleaner</h1>

<p align="center">
  A focused native macOS utility that pauses keyboard input while you clean.
</p>

Keyboard Cleaner temporarily discards system keyboard events and places a clear lock screen over every display. The mouse remains active, so unlocking is always one click away.

## Built with AI in about 20 minutes

This app began with a simple idea: *make a button that locks the keyboard long enough to clean it*. From the first project file at 8:36 PM to the polished native interface and verified build at roughly 8:56 PM, the initial version came together in about 20 minutes.

The app was built through a rapid conversation with OpenAI Codex:

1. The idea was translated into a native SwiftUI macOS utility.
2. Codex implemented keyboard interception with a protected macOS event tap.
3. Safety features were added: a countdown, mouse-based unlock, and hold-Escape fallback.
4. The first visual direction was reviewed and rejected as too artificial.
5. The interface was redesigned around restrained native macOS controls and typography.
6. Codex generated the app icon, built a universal Intel/Apple Silicon binary, signed it locally, and verified the final archive.

The timeline is an honest session estimate rather than a benchmark: the core source went from creation to its final design pass in about 16 minutes, with packaging and verification bringing the end-to-end build to roughly 20 minutes. AI accelerated the implementation, while the product idea, feedback, and final direction came from the human–AI collaboration.

## Features

- Blocks regular keys, modifiers, shortcuts, and media keys
- Shows a three-second safety countdown before locking
- Provides a large mouse-accessible unlock button
- Supports an emergency unlock by holding Escape for three seconds
- Covers every connected display and follows display changes
- Never records, stores, or transmits keystrokes
- Runs natively on Apple Silicon and Intel Macs

## Install

1. Download `Keyboard-Cleaner-macOS.zip` from the [latest release](../../releases/latest).
2. Unzip it and move **Keyboard Cleaner.app** to Applications.
3. Open the app and click **Enable Keyboard Lock**.
4. Allow Keyboard Cleaner in **System Settings → Privacy & Security → Accessibility**.
5. Return to the app and click **Check Again**.

The downloadable build is ad-hoc signed rather than Apple-notarized. If macOS blocks the first launch, right-click the app and choose **Open**.

## How it works

The app installs a macOS `CGEventTap` while the lock is active. Its callback returns `nil` for keyboard events, which discards them before applications receive them. Stopping the lock, quitting the app, or holding Escape for three seconds removes the event tap immediately.

Accessibility permission is required because macOS protects software that can intercept or suppress input. Keyboard Cleaner does not retain the intercepted event data.

## Requirements

- macOS 13 Ventura or later
- Accessibility permission

## Build from source

Xcode with Swift 6 is required.

```bash
./build_app.sh
```

The script creates a universal, ad-hoc signed app and zip in `dist/`. For a development build, run:

```bash
swift build
```

## Safety

The full-screen shield always includes a mouse-accessible unlock button. If that is unavailable, hold Escape continuously for three seconds. Quitting Keyboard Cleaner also disables the keyboard interception before the process exits.
