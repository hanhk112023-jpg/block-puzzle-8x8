import XCTest
@testable import BlockPuzzleCore

final class GameEngineTests: XCTestCase {
    private let single = PieceShape(id: "single", rows: ["X"])
    private let domino = PieceShape(id: "domino-h", rows: ["XX"])
    private let line3 = PieceShape(id: "line3-h", rows: ["XXX"])

    func testNewGameStartsWithFullTrayOnEmptyBoard() {
        let engine = GameEngine(seed: 42)
        XCTAssertTrue(engine.board.isEmpty)
        XCTAssertEqual(engine.tray.count, 3)
        XCTAssertEqual(engine.tray.compactMap { $0 }.count, 3)
        XCTAssertEqual(engine.score, 0)
        XCTAssertFalse(engine.isGameOver)
    }

    func testPlacementRejectsOverlapAndOutOfBounds() {
        var engine = GameEngine(
            board: [Cell(row: 0, col: 0)],
            trayShapes: [domino, nil, nil]
        )
        XCTAssertNil(engine.place(trayIndex: 0, at: Cell(row: 0, col: 0)))
        XCTAssertNil(engine.place(trayIndex: 0, at: Cell(row: 0, col: 7)))
        XCTAssertNil(engine.place(trayIndex: 0, at: Cell(row: -1, col: 0)))
        XCTAssertEqual(engine.board, [Cell(row: 0, col: 0)])
        XCTAssertNotNil(engine.tray[0])
    }

    func testPlacingScoresOnePointPerCell() {
        var engine = GameEngine(board: [], trayShapes: [line3, single, nil])
        let result = engine.place(trayIndex: 0, at: Cell(row: 2, col: 2))
        XCTAssertEqual(result?.scoreGained, 3)
        XCTAssertEqual(result?.linesCleared, 0)
        XCTAssertEqual(engine.score, 3)
        XCTAssertNil(engine.tray[0])
        XCTAssertNotNil(engine.tray[1])
    }

    func testClearingOneRowScoresTenBonus() {
        var board = Set((0..<7).map { Cell(row: 0, col: $0) })
        board.insert(Cell(row: 3, col: 3))
        var engine = GameEngine(board: board, trayShapes: [single, domino, nil])

        let result = engine.place(trayIndex: 0, at: Cell(row: 0, col: 7))
        XCTAssertEqual(result?.clearedRows, [0])
        XCTAssertEqual(result?.clearedCols, [])
        XCTAssertEqual(result?.clearedCells.count, 8)
        XCTAssertEqual(result?.scoreGained, 1 + 10)
        XCTAssertEqual(engine.board, [Cell(row: 3, col: 3)])
    }

    func testClearingRowAndColumnTogetherCountsIntersectionOnce() {
        var board = Set<Cell>()
        for col in 0..<8 where col != 7 { board.insert(Cell(row: 0, col: col)) }
        for row in 0..<8 where row != 0 { board.insert(Cell(row: row, col: 7)) }
        var engine = GameEngine(board: board, trayShapes: [single, domino, nil])

        let result = engine.place(trayIndex: 0, at: Cell(row: 0, col: 7))
        XCTAssertEqual(result?.clearedRows, [0])
        XCTAssertEqual(result?.clearedCols, [7])
        XCTAssertEqual(result?.linesCleared, 2)
        // 8 + 8 - 1 shared corner cell.
        XCTAssertEqual(result?.clearedCells.count, 15)
        XCTAssertEqual(result?.scoreGained, 1 + 30)
        XCTAssertTrue(engine.board.isEmpty)
    }

    func testTrayRefillsOnlyWhenEmpty() {
        var engine = GameEngine(board: [], trayShapes: [single, single, single], seed: 7)
        let first = engine.place(trayIndex: 0, at: Cell(row: 0, col: 0))
        XCTAssertEqual(first?.trayRefilled, false)
        XCTAssertNil(engine.tray[0])

        _ = engine.place(trayIndex: 1, at: Cell(row: 0, col: 2))
        let last = engine.place(trayIndex: 2, at: Cell(row: 0, col: 4))
        XCTAssertEqual(last?.trayRefilled, true)
        XCTAssertEqual(engine.tray.compactMap { $0 }.count, 3)
    }

    func testGameOverWhenNoRemainingPieceFits() {
        var board = Set<Cell>()
        for row in 0..<8 {
            for col in 0..<8 where (row + col) % 2 == 0 {
                board.insert(Cell(row: row, col: col))
            }
        }
        let engine = GameEngine(board: board, trayShapes: [domino, line3, nil])
        XCTAssertTrue(engine.isGameOver)
    }

    func testGeneratedTrayIsNotDeadOnArrivalWhenAShapeFits() {
        // Board full except one cell: only the single can ever fit.
        var board = Set<Cell>()
        for row in 0..<8 {
            for col in 0..<8 where !(row == 4 && col == 4) {
                board.insert(Cell(row: row, col: col))
            }
        }
        var engine = GameEngine(
            shapes: [line3, domino, single],
            board: board,
            trayShapes: [nil, nil, nil],
            seed: 99
        )
        engine.refillTray()
        XCTAssertTrue(
            engine.tray.compactMap { $0 }.contains { engine.canPlaceAnywhere($0.shape) }
        )
        XCTAssertFalse(engine.isGameOver)
    }

    func testDragStateReportsValidityAndWouldClearLines() {
        let board = Set((0..<7).map { Cell(row: 0, col: $0) })
        let engine = GameEngine(board: board, trayShapes: [single, nil, nil])

        let good = engine.dragState(trayIndex: 0, hoverOrigin: Cell(row: 0, col: 7))
        XCTAssertEqual(good?.isValidPlacement, true)
        XCTAssertEqual(good?.wouldClearRows, [0])

        let bad = engine.dragState(trayIndex: 0, hoverOrigin: Cell(row: 0, col: 0))
        XCTAssertEqual(bad?.isValidPlacement, false)
        XCTAssertEqual(bad?.wouldClearRows, [])

        let outside = engine.dragState(trayIndex: 0, hoverOrigin: nil)
        XCTAssertEqual(outside?.isValidPlacement, false)
        XCTAssertNil(outside?.hoverOrigin)
    }

    func testBestScoreSeedAndRestartPreservesIt() {
        var engine = GameEngine(bestScore: 250, seed: 3)
        XCTAssertEqual(engine.bestScore, 250)
        XCTAssertEqual(engine.score, 0)
        engine.restart(seed: 4)
        XCTAssertEqual(engine.bestScore, 250)
        XCTAssertEqual(GameEngine(bestScore: -5, seed: 3).bestScore, 0)
    }
}
