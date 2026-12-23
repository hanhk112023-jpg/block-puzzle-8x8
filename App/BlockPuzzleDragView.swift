import SwiftUI
import BlockPuzzleCore

/// First-version drag-and-drop prototype on top of `GameEngine`.
///
/// This is intentionally theme-neutral: flat colors mapped from each
/// shape's `variant`, no artwork, sound or effects. The UI/theme side can
/// restyle or replace this view without touching the game logic.
struct BlockPuzzleDragView: View {
    @State private var engine = GameEngine(bestScore: BestScoreStore.load())
    @State private var drag: DragState?
    @State private var dragLocation: CGPoint?
    @State private var boardFrame: CGRect = .zero
    @State private var comboMessage: String?
    @State private var comboID = 0

    private let palette: [Color] = [
        .blue, .teal, .green, .orange, .pink, .purple, .indigo
    ]

    var body: some View {
        GeometryReader { geometry in
            let boardSize = min(geometry.size.width - 32, geometry.size.height * 0.58)
            let cellSize = boardSize / CGFloat(engine.config.boardSize)

            ZStack {
                LinearGradient(colors: [.white, Color(red: 0.94, green: 0.96, blue: 1.0)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack(spacing: 20) {
                    header
                    board(cellSize: cellSize)
                    tray(cellSize: cellSize)
                    Spacer(minLength: 0)
                }
                .padding(.top, 24)

                if let drag, let dragLocation {
                    PieceView(
                        shape: drag.shape,
                        cellSize: cellSize,
                        color: color(for: drag.shape)
                    )
                    .opacity(0.85)
                    .position(dragLocation)
                    .allowsHitTesting(false)
                }
                if let comboMessage {
                    Text(comboMessage)
                        .font(.title.bold()).foregroundStyle(.orange)
                        .shadow(color: .orange.opacity(0.35), radius: 8, y: 2)
                        .allowsHitTesting(false)
                }
                if engine.isGameOver { gameOverOverlay }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .coordinateSpace(name: "game")
        .onPreferenceChange(BoardFrameKey.self) { boardFrame = $0 }
        .onChange(of: engine.bestScore) { newBestScore in
            BestScoreStore.save(newBestScore)
        }
    }

    private var header: some View {
        HStack(spacing: 32) {
            VStack(spacing: 2) {
                Text("Điểm")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(engine.score)")
                    .font(.title2.bold())
                    .monospacedDigit()
            }
            VStack(spacing: 2) {
                Text("Kỷ lục")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(engine.bestScore)")
                    .font(.title2.bold())
                    .monospacedDigit()
            }
            Button("Chơi lại") { restart() }
            .buttonStyle(.borderedProminent).tint(.blue)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Color.white.opacity(0.85))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    private func restart() {
        engine.restart(); drag = nil; dragLocation = nil; comboMessage = nil
        TonePlayer.shared.play(frequency: 440, duration: 0.09); Haptics.light()
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.18).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("Hết chỗ đặt rồi!").font(.title3.bold())
                Text("Điểm của bạn: \(engine.score)").font(.headline)
                Text("Kỷ lục: \(engine.bestScore)").font(.subheadline).foregroundStyle(.secondary)
                Button("Chơi lại") { restart() }
                    .buttonStyle(.borderedProminent).tint(.blue)
            }
            .padding(24).background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.15), radius: 20, y: 8).padding(32)
        }
    }

    private func board(cellSize: CGFloat) -> some View {
        let size = cellSize * CGFloat(engine.config.boardSize)
        return ZStack(alignment: .topLeading) {
            ForEach(0..<engine.config.boardSize, id: \.self) { row in
                ForEach(0..<engine.config.boardSize, id: \.self) { col in
                    let cell = Cell(row: row, col: col)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(boardCellColor(cell))
                        .frame(width: cellSize - 2, height: cellSize - 2)
                        .offset(x: CGFloat(col) * cellSize + 1,
                                y: CGFloat(row) * cellSize + 1)
                }
            }

            if let drag, let origin = drag.hoverOrigin {
                ForEach(Array(drag.shape.cells.enumerated()), id: \.offset) { _, offset in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(drag.isValidPlacement
                              ? Color.green.opacity(0.55)
                              : Color.red.opacity(0.55))
                        .frame(width: cellSize - 2, height: cellSize - 2)
                        .offset(x: CGFloat(origin.col + offset.col) * cellSize + 1,
                                y: CGFloat(origin.row + offset.row) * cellSize + 1)
                }
            }
        }
        .frame(width: size, height: size)
        .background(Color.white.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.07), radius: 14, y: 6)
        .background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: BoardFrameKey.self,
                    value: proxy.frame(in: .named("game"))
                )
            }
        )
    }

    private func boardCellColor(_ cell: Cell) -> Color {
        if let drag,
           drag.wouldClearRows.contains(cell.row)
            || drag.wouldClearCols.contains(cell.col) {
            return Color.yellow.opacity(0.45)
        }
        return engine.isOccupied(cell)
            ? Color.primary.opacity(0.75)
            : Color.primary.opacity(0.08)
    }

    private func tray(cellSize: CGFloat) -> some View {
        // Three square slots spanning exactly the board width, so the
        // tray never overflows the screen on a phone. The longest piece
        // is 5 cells, so tray cells shrink to fit a slot when needed.
        let boardWidth = cellSize * CGFloat(engine.config.boardSize)
        let slotSide = (boardWidth - 48) / 3
        let trayCellSize = min(cellSize * 0.62, (slotSide - 8) / 5)
        return HStack(spacing: 24) {
            ForEach(Array(engine.tray.enumerated()), id: \.offset) { index, piece in
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.7))
                        .frame(width: slotSide, height: slotSide)
                    if let piece {
                        PieceView(
                            shape: piece.shape,
                            cellSize: trayCellSize,
                            color: color(for: piece.shape)
                        )
                        .contentShape(Rectangle())
                        .opacity(drag?.trayIndex == index ? 0.25 : (engine.canPlaceAnywhere(piece.shape) ? 1 : 0.3))
                        .gesture(dragGesture(trayIndex: index, cellSize: cellSize))
                    }
                }
                .frame(width: slotSide, height: slotSide)
            }
        }
    }

    private func dragGesture(trayIndex: Int, cellSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named("game"))
            .onChanged { value in
                dragLocation = value.location
                drag = engine.dragState(
                    trayIndex: trayIndex,
                    hoverOrigin: hoverOrigin(
                        for: value.location,
                        trayIndex: trayIndex,
                        cellSize: cellSize
                    )
                )
            }
            .onEnded { _ in
                if let drag, drag.isValidPlacement, let origin = drag.hoverOrigin,
                   let result = engine.place(trayIndex: drag.trayIndex, at: origin) {
                    handle(result)
                }
                drag = nil
                dragLocation = nil
            }
    }

    private func handle(_ result: PlacementResult) {
        if result.isGameOver {
            TonePlayer.shared.play(frequency: 196, duration: 0.4, volume: 0.26); Haptics.error()
        } else if result.linesCleared > 0 {
            TonePlayer.shared.play(frequency: 740 + Double(result.linesCleared) * 90,
                                   duration: 0.16, volume: 0.28)
            if result.linesCleared > 1 { Haptics.success() } else { Haptics.medium() }
            comboID += 1; let id = comboID
            comboMessage = result.linesCleared > 1 ? "Combo ×\(result.linesCleared)!" : "Xoá \(result.linesCleared) hàng!"
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                if comboID == id { comboMessage = nil }
            }
        } else {
            TonePlayer.shared.play(frequency: 523, duration: 0.08); Haptics.light()
        }
    }

    /// Converts a finger position into the board cell the piece's top-left
    /// would land on, treating the finger as the piece's center. Returns
    /// nil when the finger is well outside the board.
    private func hoverOrigin(
        for location: CGPoint,
        trayIndex: Int,
        cellSize: CGFloat
    ) -> Cell? {
        guard boardFrame.width > 0,
              engine.tray.indices.contains(trayIndex),
              let piece = engine.tray[trayIndex] else {
            return nil
        }
        let expanded = boardFrame.insetBy(dx: -cellSize, dy: -cellSize)
        guard expanded.contains(location) else { return nil }

        // Continuous rounding keeps the snapped preview aligned with the
        // floating piece for even-sized shapes too, where integer
        // division of the height/width would bias the origin by a cell.
        let col = Int(
            ((location.x - boardFrame.minX) / cellSize
                - CGFloat(piece.shape.width) / 2).rounded()
        )
        let row = Int(
            ((location.y - boardFrame.minY) / cellSize
                - CGFloat(piece.shape.height) / 2).rounded()
        )
        return Cell(row: row, col: col)
    }

    private func color(for shape: PieceShape) -> Color {
        palette[abs(shape.variant) % palette.count]
    }
}

private struct PieceView: View {
    var shape: PieceShape
    var cellSize: CGFloat
    var color: Color

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(shape.cells.enumerated()), id: \.offset) { _, cell in
                RoundedRectangle(cornerRadius: 4)
                    .fill(color)
                    .frame(width: cellSize - 2, height: cellSize - 2)
                    .offset(x: CGFloat(cell.col) * cellSize + 1,
                            y: CGFloat(cell.row) * cellSize + 1)
            }
        }
        .frame(
            width: CGFloat(shape.width) * cellSize,
            height: CGFloat(shape.height) * cellSize
        )
    }
}

private struct BoardFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

// PreviewProvider instead of the #Preview macro, which needs iOS 17;
// the package and README promise iOS 16+.
struct BlockPuzzleDragView_Previews: PreviewProvider {
    static var previews: some View {
        BlockPuzzleDragView()
    }
}
