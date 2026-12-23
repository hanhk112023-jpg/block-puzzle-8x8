import Foundation

/// A board coordinate. Rows increase downward, columns increase rightward.
public struct Cell: Hashable, Equatable {
    public var row: Int
    public var col: Int

    public init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }

    public static func + (lhs: Cell, rhs: Cell) -> Cell {
        Cell(row: lhs.row + rhs.row, col: lhs.col + rhs.col)
    }
}

/// A piece shape, described by cell offsets from its top-left origin.
/// Shapes are never rotated in the first version.
public struct PieceShape: Identifiable, Hashable {
    public var id: String
    public var cells: [Cell]
    /// Relative probability weight used by piece generation.
    public var weight: Int
    /// Theme-independent variant index. The UI side maps this to a color.
    public var variant: Int

    public init(id: String, cells: [Cell], weight: Int = 1, variant: Int = 0) {
        self.id = id
        self.cells = cells
        self.weight = max(1, weight)
        self.variant = variant
    }

    /// Builds a shape from rows such as ["XX", "X."], where "X" is filled.
    public init(id: String, rows: [String], weight: Int = 1, variant: Int = 0) {
        var parsed: [Cell] = []
        for (row, line) in rows.enumerated() {
            for (col, character) in line.enumerated() where character == "X" {
                parsed.append(Cell(row: row, col: col))
            }
        }
        self.init(id: id, cells: parsed, weight: weight, variant: variant)
    }

    public var width: Int {
        (cells.map(\.col).max() ?? -1) + 1
    }

    public var height: Int {
        (cells.map(\.row).max() ?? -1) + 1
    }
}

/// One piece currently sitting in the tray.
public struct TrayPiece: Identifiable, Equatable {
    public var id: UUID
    public var shape: PieceShape

    public init(id: UUID = UUID(), shape: PieceShape) {
        self.id = id
        self.shape = shape
    }
}

/// Tunable rules for the first version. Every number here is a constant
/// the team can adjust after playtesting without touching the engine.
public struct GameConfig: Equatable {
    public var boardSize: Int
    public var traySize: Int
    public var pointsPerCell: Int
    /// Score by number of lines cleared at once; index 4 means "4 or more".
    public var lineScores: [Int]
    /// How many trays generation may reroll while avoiding a dead tray.
    public var maxGenerationAttempts: Int

    public init(
        boardSize: Int = 8,
        traySize: Int = 3,
        pointsPerCell: Int = 1,
        lineScores: [Int] = [0, 10, 30, 60, 100],
        maxGenerationAttempts: Int = 20
    ) {
        self.boardSize = boardSize
        self.traySize = traySize
        self.pointsPerCell = pointsPerCell
        self.lineScores = lineScores
        self.maxGenerationAttempts = max(1, maxGenerationAttempts)
    }

    public func score(forLinesCleared lines: Int) -> Int {
        guard lines > 0, !lineScores.isEmpty else { return 0 }
        return lineScores[min(lines, lineScores.count - 1)]
    }
}

/// What happened when a piece was placed. The UI side uses this to drive
/// clear effects, sound and score animation.
public struct PlacementResult: Equatable {
    public var placedCells: [Cell]
    public var clearedRows: [Int]
    public var clearedCols: [Int]
    public var clearedCells: [Cell]
    public var scoreGained: Int
    public var trayRefilled: Bool
    public var isGameOver: Bool

    public var linesCleared: Int {
        clearedRows.count + clearedCols.count
    }
}

/// Drag-and-drop state the UI side renders while a piece is being dragged.
/// `hoverOrigin` is the board cell the piece's top-left would land on,
/// or nil when the drag is not over the board.
public struct DragState: Equatable {
    public var trayIndex: Int
    public var shape: PieceShape
    public var hoverOrigin: Cell?
    public var isValidPlacement: Bool
    /// Rows/columns that would clear if the piece were dropped here.
    public var wouldClearRows: [Int]
    public var wouldClearCols: [Int]

    public init(
        trayIndex: Int,
        shape: PieceShape,
        hoverOrigin: Cell?,
        isValidPlacement: Bool,
        wouldClearRows: [Int] = [],
        wouldClearCols: [Int] = []
    ) {
        self.trayIndex = trayIndex
        self.shape = shape
        self.hoverOrigin = hoverOrigin
        self.isValidPlacement = isValidPlacement
        self.wouldClearRows = wouldClearRows
        self.wouldClearCols = wouldClearCols
    }
}
