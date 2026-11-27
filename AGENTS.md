# Sprite Cutter

A small SwiftUI app for cutting a sprite-sheet image into individual sprite files. Drop or import a spritesheet, set the sprite size / count / spacing, and export each sprite as a PNG. Also exposed as a Shortcuts / App Intent.

> **Duplicated logic:** The core cutting functionality here is also (intentionally) duplicated in the **Sprite Catalog** app. When changing cutting behavior (`Cutter.swift`, the App Intent, sizing math), keep the two apps in sync.

## Platforms

Built from one target with `#if` compilation conditions, not separate targets:
- The Mac build is a **native macOS app**, not Catalyst (`SUPPORTS_MACCATALYST = NO`); don't add `targetEnvironment(macCatalyst)` checks.
- Sprite pixels travel as `CGImage` everywhere. `PlatformImage` (`UIImage`/`NSImage`) is only for asset lookup and `NSItemProvider`.
- `os(macOS)` — denser layout, an editable spacing `IntField`, no toolbar items (File > Import Spritesheet… ⌘O, links in the Help menu), and an explicit "Cut" button row; other platforms use a stepper + full-width button and a toolbar overflow menu.
- `os(visionOS)` uses `.borderedProminent`; iOS uses `.glassProminent`.

When editing UI or image code, check whether a change needs to be mirrored across these branches.

## Architecture

- `Cutter.swift` — **the core, platform-agnostic engine.** `Cutter` struct holds the source `CGImage`, `spriteSize` (`PixelSize`), and `spacing`. Computes `spriteCounts` (cols × rows) bidirectionally — setting either the size or the count recomputes the other. `cut()` crops via `cropping(to:)` row-by-row and returns `[CGImage]`. Identical to Sprite Catalog's `Models/Cutter.swift` — keep it that way.
- `PlatformImage.swift` — `CGImage` loading / PNG encoding helpers (a subset of Sprite Catalog's file of the same name).
- `CutterView.swift` — main view + `DropDelegate`. Handles drag-and-drop, file import (`.fileImporter`), and export (`.fileExporter` writing `[ImageDocument]`). Exported sprites are named `Sprite 1`, `Sprite 2`, …
- `ImageDocument.swift` — `FileDocument` wrapper that serializes a single sprite to PNG.
- `IntField.swift` — reusable numeric `TextField` (numpad, defaults invalid input to `1`).
- `Sprite_CutterApp.swift` — `@main` app, window scene, menu/toolbar links, and an App Store event deep-link handler. Canonical link: `https://www.256arts.com/spritecutter/appstoreevent` (exact host + path; any other URL, including other paths on this domain, is ignored). Optional query items: `title` (decoded plain text shown in place of the generic "Event Intro" heading — never a localization key) and `destination` (one of the ids below, routed to with native navigation after the intro alert is dismissed). A malformed, duplicate, bare, or unrecognized `destination`/`title` falls back to the generic intro with no navigation. Visiting the link never mutates data or fires an action on its own. Supported `destination` ids:
  - `import` — opens the spritesheet file importer (`CutterView`'s existing import sheet).
- `App Intent/` — `CutSprites` (App Intent / Shortcuts action; reuses `Cutter`, caps input at 512×512px) and `SpriteCutterAppShortcutsProvider` (voice phrases).

## Key conventions

- All sprite-cutting math lives in `Cutter`; views and the App Intent are thin wrappers over it. Add new cutting features there so both UI and Shortcuts benefit (and remember to port to Sprite Catalog).
- `spriteCounts` is a computed property with a setter — editing column/row fields mutates `spriteSize`, and vice versa. Be careful with rounding when touching this.
- Build & run via Xcode (`Sprite Cutter.xcodeproj`).

## App Store screenshots

Automated: `Scripts/screenshots.sh [iphone|ipad|mac|vision]` (add `--upload` to send them to App
Store Connect) wraps the shared runner in `Repos/Scripts/screenshots`, which owns simulator boot,
the 9:41 status bar, and the Mac window capture. Shots land in `Raw Assets/Screenshots/` as
`Phone 6.9 1.png`, `Pad 13 1.png`, `Mac 1.png`, `Vision 1.png` — a symlink out to iCloud, so nothing
lands in the repo — beside the `Old (Manual)/` archive of the hand-made ones. The app's part is
`.screenshots.conf`,
`ScreenshotMode.swift` (the demo spritesheet, switched on by the `-screenshotMode` launch argument),
and `Sprite CutterUITests/ScreenshotTests.swift` (run by the `Screenshots` scheme — the only tests
in the project). One shot per platform: the loaded spritesheet. The app is sandboxed, so the runner
cannot clear its saved Mac window frame — `screenshotWindowSize()` pins the content to the scene's
`defaultSize` and `.windowResizability(.contentSize)` makes the window take it.
