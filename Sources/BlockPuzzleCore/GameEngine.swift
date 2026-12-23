import Foundation

/// Deterministic random source so games and tests are reproducible.
/// A seed of 0 is replaced with a fixed non-zero value.
public struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// The complete offline game logic: board, tray, placement, line clears,
/// scoring, piece generation and game-over detection.
///
/// The engine knows nothing about colors, theme, sound or persistence.
/// The UI side reads `board`, `tray`, `score` and `isGameOver`, asks for
/// a `DragState` while dragging, and calls `place(trayIndex:at:)` on drop.
public struct GameEngine {
    public let config: GameConfig
    public let shapes: [PieceShape]

    public private(set) var board: Set<Cell>
    /// Fixed-size tray; a slot becomes nil once its piece is placed.
    /// The tray refills only when every slot is empty.
    public private(set) var tray: [TrayPiece?]
    public private(set) var score: Int
    /// Highest score seen by this engine instance. Persisting it between
    /// launches is left to the app/UI side.
    public private(set) var bestScore: Int

    private var rng: SplitMix64

    public init(
        config: GameConfig = GameConfig(),
        shapes: [PieceShape] = ShapeCatalog.standard,
        bestScore: Int = 0,
        seed: UInt64 = UInt64.random(in: UInt64.min...UInt64.max)
    ) {
        self.config = config
        self.shapes = shapes.isEmpty ? ShapeCatalog.standard : shapes
        self.board = []
        self.tray = Array(repeating: nil, count: config.traySize)
        self.score = 0
        self.bestScore = max(0, bestScore)
        self.rng = SplitMix64(seed: seed)
        refillTray()
    }

    /// Restores an exact position. Used by tests and by any future
    /// save/resume feature.
    public init(
        config: GameConfig = GameConfig(),
        shapes: [PieceShape] = ShapeCatalog.standard,
        board: Set<Cell>,
        trayShapes: [PieceShape?],
        score: Int = 0,
        bestScore: Int = 0,
        seed: UInt64 = 1
    ) {
        self.config = config
        self.shapes = shapes.isEmpty ? ShapeCatalog.standard : shapes
        self.board = board
        var restored = trayShapes.map { $0.map { TrayPiece(shape: $0) } }
        while restored.count < config.traySize { restored.append(nil) }
        self.tray = Array(restored.prefix(config.traySize))
        self.score = score
        self.bestScore = max(bestScore, score)
        self.rng = SplitMix64(seed: seed)
    }

    // MARK: - Queries

    public func isOccupied(_ cell: Cell) -> Bool {
        board.contains(cell)
    }

    public func cells(of shape: PieceShape, at origin: Cell) -> [Cell] {
        shape.cells.map { origin + $0 }
    }

    public func canPlace(_ shape: PieceShape, at origin: Cell) -> Bool {
        cells(of: shape, at: origin).allSatisfy { cell in
            cell.row >= 0 && cell.row < config.boardSize
                && cell.col >= 0 && cell.col < config.boardSize
                && !board.contains(cell)
        }
    }

    public func canPlaceAnywhere(_ shape: PieceShape) -> Bool {
        for row in 0..<config.boardSize {
            for col in 0..<config.boardSize
            where canPlace(shape, at: Cell(row: row, col: col)) {
                return true
            }
        }
        return false
    }

    /// Game over when none of the remaining tray pieces fits anywhere.
    public var isGameOver: Bool {
        let remaining = tray.compactMap { $0 }
        guard !remaining.isEmpty else { return false }
        return remaining.allSatisfy { !canPlaceAnywhere($0.shape) }
    }

    /// Rows and columns that would clear if `shape` were placed at `origin`.
    /// Returns empty lists when the placement itself is invalid.
    public func linesThatWouldClear(
        placing shape: PieceShape,
        at origin: Cell
    ) -> (rows: [Int], cols: [Int]) {
        guard canPlace(shape, at: origin) else { return ([], []) }
        let preview = board.union(cells(of: shape, at: origin))
        return fullLines(in: preview)
    }

    /// Builds the drag state for the UI to render. Pass `hoverOrigin: nil`
    /// when the drag is outside the board.
    public func dragState(trayIndex: Int, hoverOrigin: Cell?) -> DragState? {
        guard tray.indices.contains(trayIndex), let piece = tray[trayIndex] else {
            return nil
        }
        guard let origin = hoverOrigin else {
            return DragState(
                trayIndex: trayIndex,
                shape: piece.shape,
                hoverOrigin: nil,
                isValidPlacement: false
            )
        }
        let valid = canPlace(piece.shape, at: origin)
        let lines = valid
            ? linesThatWouldClear(placing: piece.shape, at: origin)
            : (rows: [Int](), cols: [Int]())
        return DragState(
            trayIndex: trayIndex,
            shape: piece.shape,
            hoverOrigin: origin,
            isValidPlacement: valid,
            wouldClearRows: lines.rows,
            wouldClearCols: lines.cols
        )
    }

    // MARK: - Moves

    /// Places the tray piece at `trayIndex` with its top-left at `origin`.
    /// Returns nil without changing anything when the placement is invalid.
    @discardableResult
    public mutating func place(trayIndex: Int, at origin: Cell) -> PlacementResult? {
        guard tray.indices.contains(trayIndex),
              let piece = tray[trayIndex],
              canPlace(piece.shape, at: origin) else {
            return nil
        }

        let placed = cells(of: piece.shape, at: origin)
        board.formUnion(placed)
        tray[trayIndex] = nil

        let lines = fullLines(in: board)
        var cleared = Set<Cell>()
        for row in lines.rows {
            for col in 0..<config.boardSize {
                cleared.insert(Cell(row: row, col: col))
            }
        }
        for col in lines.cols {
            for row in 0..<config.boardSize {
                cleared.insert(Cell(row: row, col: col))
            }
        }
        // The intersecting cell of a cleared row and column is in the set
        // once, so it is cleared (and counted) only once.
        board.subtract(cleared)

        let gained = placed.count * config.pointsPerCell
            + config.score(forLinesCleared: lines.rows.count + lines.cols.count)
        score += gained
        bestScore = max(bestScore, score)

        var refilled = false
        if tray.allSatisfy({ $0 == nil }) {
            refillTray()
            refilled = true
        }

        return PlacementResult(
            placedCells: placed,
            clearedRows: lines.rows,
            clearedCols: lines.cols,
            clearedCells: Array(cleared),
            scoreGained: gained,
            trayRefilled: refilled,
            isGameOver: isGameOver
        )
    }

    public mutating func restart(seed: UInt64 = UInt64.random(in: UInt64.min...UInt64.max)) {
        board = []
        tray = Array(repeating: nil, count: config.traySize)
        score = 0
        rng = SplitMix64(seed: seed)
        refillTray()
    }

    // MARK: - Piece generation

    /// Weighted-random tray generation with limited rerolls: a fresh tray
    /// should not be dead on arrival when any shape could still fit.
    /// If rerolls run out and a fitting shape exists in the catalog, the
    /// first slot is swapped for one so the guarantee actually holds.
    public mutating func refillTray() {
        var candidate: [TrayPiece?] = []
        for _ in 0..<config.maxGenerationAttempts {
            candidate = (0..<config.traySize).map { _ in
                TrayPiece(shape: randomShape())
            }
            if candidate.compactMap({ $0 }).contains(where: { canPlaceAnywhere($0.shape) }) {
                tray = candidate
                return
            }
        }

        if let fitting = shapes.first(where: { canPlaceAnywhere($0) }),
           !candidate.isEmpty {
            candidate[0] = TrayPiece(shape: fitting)
        }
        tray = candidate
    }

    private mutating func randomShape() -> PieceShape {
        let totalWeight = shapes.reduce(0) { $0 + $1.weight }
        var roll = Int.random(in: 0..<totalWeight, using: &rng)
        for shape in shapes {
            if roll < shape.weight { return shape }
            roll -= shape.weight
        }
        return shapes[shapes.count - 1]
    }

    private func fullLines(in occupied: Set<Cell>) -> (rows: [Int], cols: [Int]) {
        var rows: [Int] = []
        var cols: [Int] = []
        for index in 0..<config.boardSize {
            let rowFull = (0..<config.boardSize).allSatisfy {
                occupied.contains(Cell(row: index, col: $0))
            }
            if rowFull { rows.append(index) }
            let colFull = (0..<config.boardSize).allSatisfy {
                occupied.contains(Cell(row: $0, col: index))
            }
            if colFull { cols.append(index) }
        }
        return (rows, cols)
    }
}
