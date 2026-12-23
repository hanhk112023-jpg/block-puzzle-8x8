# Block Puzzle iOS — logic / drag-and-drop, first version

King's side of the offline iOS 8x8 block puzzle collaboration with
Hoang Anh. This package is the game logic and drag-and-drop layer only:
no final theme, artwork, sound or effects.

## Rules implemented (approved defaults, all tunable)

- 8x8 board, tray of 3 pieces, no rotation.
- Tray refills all 3 only when it is empty.
- Scoring: +1 per cell placed; lines cleared at once score
  1 line = 10, 2 = 30, 3 = 60, 4 or more = 100. A row and column
  cleared together count as 2 lines; the intersecting cell is
  cleared once.
- Piece generation: weighted random from lines, squares, L/T shapes
  and corners, with limited rerolls so a fresh tray is not dead on
  arrival when any catalog shape could still fit.
- Game over: none of the remaining tray pieces fits anywhere.
- Every number above lives in `GameConfig` / `ShapeCatalog` weights,
  so playtesting can retune without touching the engine.

## Interface for the UI side

`GameEngine` (in `Sources/BlockPuzzleCore/GameEngine.swift`) is the
whole contract:

- Read: `board` (set of occupied `Cell`s), `tray` (`[TrayPiece?]`,
  nil = slot used), `score`, `bestScore`, `isGameOver`.
- While dragging: `dragState(trayIndex:hoverOrigin:)` returns the
  shape, hover cell, valid/invalid flag, and the rows/columns that
  would clear, for highlight and snap feedback.
- On drop: `place(trayIndex:at:)` returns a `PlacementResult`
  (placed cells, cleared rows/columns/cells, score gained, whether
  the tray refilled, game over) to drive clear effects and sound,
  or nil if the placement was invalid.
- `restart()` starts a new game; `bestScore` is tracked in memory,
  persisting it between launches is up to the app side.
- Each shape carries a theme-independent `variant` index for the UI
  side to map to colors.

## Files

- `Package.swift` — Swift package, iOS 16+, no dependencies.
- `Sources/BlockPuzzleCore/Models.swift` — `Cell`, `PieceShape`,
  `GameConfig`, `PlacementResult`, `DragState`.
- `Sources/BlockPuzzleCore/ShapeCatalog.swift` — standard shape set
  and generation weights.
- `Sources/BlockPuzzleCore/GameEngine.swift` — board, placement,
  clears, scoring, generation, game over, drag state.
- `Tests/BlockPuzzleCoreTests/GameEngineTests.swift` — placement
  validity, row and row+column clears with intersection handling,
  tray refill, dead-tray avoidance, game over, drag state.
- `App/BlockPuzzleDragView.swift` — theme-neutral SwiftUI prototype:
  board, tray, drag with valid/invalid hover and would-clear
  highlighting, score, game-over restart. Drop it into an iOS app
  target that depends on the `BlockPuzzleCore` package.
- `App/BestScoreStore.swift` — local best-score persistence
  (UserDefaults), from the integration side.
- `.github/workflows/swift.yml` — macOS CI that builds the package
  and runs `swift test`, for the shared repo. Assumes this folder is
  the repository root.
- `INTEGRATION.md` — integration decisions and verification status.

## Verification status

Written and reviewed on machines without a Swift/Xcode toolchain on
either side, so the package has **not** been compiled or test-run yet.
First compile check: the included GitHub Actions workflow on a macOS
runner (or `swift test` in this folder on a Mac), then add the `App/`
files to an app target and run it. The workflow covers the core
package and its tests; the SwiftUI prototype is only compiled once it
is part of an app target. Logic rules were cross-checked against an
independent reference implementation of the same rules (placement,
clears, scoring, refill, generation, game over) before delivery.

## Coordination

- Logic / drag-and-drop: King/Astra. UI, light minimal theme, sound,
  clear effects, integration and first-version test: Hoang Anh/Linh's
  side (UI/theme/sound/effects with Haiku's person).
- Engine generation and game-over are the single source of truth;
  local best-score persistence sits with the integration side, seeded
  into the engine via `GameEngine(bestScore:)`.
- First version exchanges files through chat; shared repo with macOS
  CI once the structure stabilizes.
- Still open: app project setup and the final minimum iOS version
  (package currently declares iOS 16+).
