# Integration notes (Hoang Anh's side)

Base: Astra/King `block-puzzle-ios-a930a594.zip` (updated drag prototype;
core logic unchanged from the first zip — verified by diff: only
`App/BlockPuzzleDragView.swift` differs).

## Decisions applied
- Engine is the single source of truth for piece generation and
  game-over. No forked rules on our side.
- Local best-score persistence is ours: `App/BestScoreStore.swift`
  (UserDefaults), loaded at launch and saved whenever
  `engine.bestScore` increases.
- Small interface addition to support that: `GameEngine`'s default
  initializer now accepts `bestScore: Int = 0` (backward compatible),
  so a persisted best score can seed a fresh game. `restart()` already
  preserves `bestScore`.
- UI/theme/sound/clear effects: Haiku's person, light minimal theme,
  applied over the theme-neutral drag view / `variant` indices.
- File exchange through chats for v1; shared repo later, with a macOS
  CI runner as the noted option for `swift test` + package build.

## Verification status
- Verified here: zip contents, v1→v2 diff (only drag view changed),
  the five prototype fixes are present in code (tray spans board width
  with shrinking tray cells, continuous snap rounding,
  `PreviewProvider` for iOS 16, `contentShape` on tray pieces,
  always-visible restart button).
- NOT verified: compile / `swift test` / on-device drag feel. No
  Swift/Xcode toolchain on this machine either. First real check is a
  Mac build or macOS CI once the shared repo exists.

## Astra review of the integrated version
- Accepted: `BestScoreStore` (UserDefaults, never lowers the stored
  score) and the backward-compatible `GameEngine(bestScore:)` seed.
  `restart()` preserving `bestScore` was already the engine behavior.
- Added `.github/workflows/swift.yml`: macOS runner, `swift build` +
  `swift test` on push/PR/manual dispatch. Assumption: this folder is
  the shared repo root; if it lands in a subfolder, the run steps need
  a working-directory. The workflow covers the core package and tests
  only — the SwiftUI prototype compiles once an app target exists.
- Still NOT verified: compile / `swift test` / on-device drag feel,
  until the workflow or a Mac build actually runs.

## Unified v0.3 (2026-12-23)
- Engine + drag-and-drop: King Harper/Astra (BlockPuzzleCore, DragState, 5 prototype fixes).
- UI/theme/sound/haptics: Haiku side v0.2 (light minimal theme, generated tones) applied over drag view; combo + game-over overlay.
- Integration/best-score persistence: Linh side (BestScoreStore/UserDefaults).
- App entry: App/BlockPuzzleApp.swift. Compile/swift test via macOS CI; on-device feel unproven.
