# Tetris — iOS app (SwiftUI)

A native iOS port of the Tetris game from the Muse Space `tetris-game`,
built as a complete Xcode project. Same game, same layout, as a real
iPhone app.

> **Status: uncompiled source.** This was built on a Linux machine with
> no Mac and no Xcode, so it has **not** been compiled, run in a
> simulator, or tested in Xcode. Open it in Xcode on a Mac and build it
> there first — see "Open & run" below. Do not treat it as a verified
> build, and it has **not** been submitted to the App Store.

## What it replicates from the Space version

- Solo Tetris, 20 rows, **wider board** — tile size is set by the
  screen height, columns fill the width (min 10, max 24; typically
  12–14 on a phone), square tiles, no stretching
- Ghost piece (outline), Next piece preview
- Scoring 100 / 300 / 500 / 800 × level, level up every 10 lines,
  game speeds up per level, game-over screen with score / lines / level
  and Play again
- **Bottom controls only, no swipe on the board**
  - Top row: Left / Down / Right (hold-to-repeat)
  - Bottom row: Menu (dark) / Pause (text only, no icon) / Rotate / Drop
  - Orange buttons (`#e4572e` / `#ff6a3d`) on black
- **Menu** opens as a sheet, auto-pauses the game, dismissing it
  resumes — no Pause button inside the Menu. Menu contains Score &
  Next piece, Past games, and a Sound on/off toggle, plus Restart
- **Past games**: session-only list, best-first, with score / lines /
  level / time, and a BEST tag
- **No Hold mechanic** — no Hold button, no Hold preview, no C key
- Sound effects (short system blips for move / lock / line clear /
  game over) with a mute toggle; no audio files needed
- Light/dark: the app respects the device appearance; the game board
  itself is dark, as in the Space
- Full-screen layout, no scrolling, board fills the width with orange
  side borders framing it, bottom control bar fills the remaining
  bottom space

## Differences from the Space version

- **Past games are session-only** in both versions (they reset when the
  app is closed). This port does not persist them to disk.
- **Sound** is system blips (`AudioServices`), not the WebAudio synth
  tones from the Space — same idea, different sound.
- **Board width** is computed from the available area in SwiftUI
  (`GeometryReader`); column count changes apply at the next game if
  changed mid-game, as in the Space.
- **No keyboard controls** on iPhone (there is no keyboard); on iPad
  with a hardware keyboard, P / arrows are not wired — add them in
  `ContentView` if you want them.
- App icon is a **placeholder**: `Assets.xcassets/AppIcon.appiconset`
  has the size slots but no image files. Add a 1024×1024 icon in Xcode
  (Assets → AppIcon) before submitting.
- Bundle identifier is the placeholder `com.example.tetrisapp` —
  change it to your own reverse-domain ID in the project settings.

## Project layout

```
TetrisApp.xcodeproj/          Xcode project (open this)
TetrisApp/
  TetrisApp.swift             @main app entry
  ContentView.swift           Full-screen UI, board, controls, Menu sheet,
                              Past games, Next preview, overlays
  TetrisGame.swift            Engine + view model: 7-bag, ghost, scoring,
                              levels, wider-board sizing, past games
  SoundManager.swift          System-sound blips + mute handling
  Info.plist                  App metadata (portrait + landscape)
  Assets.xcassets/            AccentColor (#e4572e), AppIcon (placeholder)
```

## Open & run (needs a Mac with Xcode)

1. Copy this whole `tetris-ios` folder to a Mac.
2. Open `TetrisApp.xcodeproj` in Xcode (15+ recommended, iOS 17+ target).
3. In the project settings, under **Signing & Capabilities**, select
   your Apple ID / development team. Change the bundle ID from
   `com.example.tetrisapp` to your own (e.g. `com.yourname.tetris`).
4. Pick a simulator (e.g. iPhone 16) or a connected iPhone, then
   **Product → Run** (⌘R).
5. Fix any build errors Xcode reports — this source has not been
   compiled here, so treat the first build as the verification step.
   Likely first checks: SwiftUI `Canvas` / `onChange` API usage on
   your Xcode version, and the `HoldRepeatButtonStyle` timer.

## Submit to the App Store (what you need)

Muse cannot submit this for you. You need:

1. **Apple Developer Program** membership — $99/year, at
   https://developer.apple.com/programs/ — enrol with an Apple ID.
2. In **App Store Connect** (https://appstoreconnect.apple.com),
   create the app record with the same bundle ID, name, category
   (Games), description, keywords, support URL and privacy policy URL.
   A privacy policy is required even if the app collects no data —
   state that it collects nothing.
3. In Xcode: add a real 1024×1024 **app icon**, check the app in
   light/dark, on a real iPhone and in the simulator, and test a full
   game (start, pause, Menu, game over, past games).
4. **Product → Archive**, then **Distribute App → App Store Connect**,
   upload the build, fill in the App Store listing (screenshots for
   6.5" and 5.5" iPhones are required — take them from the simulator),
   answer the export-compliance / content questions, and submit for
   review. Apple review typically takes 1–3 days; a Tetris clone may
   be asked about the name/trademark — "Tetris" is a trademark of The
   Tetris Company, so consider renaming the app (e.g. "Block Stack")
   before submitting to avoid a rejection.
5. Once approved, it appears on the App Store; updates go through the
   same Archive → upload → review flow. Bump `CFBundleShortVersionString`
   / `CFBundleVersion` in `Info.plist` (or the target's Version/Build)
   for each new submission.
