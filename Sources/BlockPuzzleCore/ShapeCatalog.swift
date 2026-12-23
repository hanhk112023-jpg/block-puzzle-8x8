import Foundation

/// The standard first-version shape set: lines, squares, L/T shapes and
/// corners. Weights keep the largest pieces rarer than the small ones.
public enum ShapeCatalog {
    public static let standard: [PieceShape] = [
        PieceShape(id: "single", rows: ["X"], weight: 4, variant: 0),

        PieceShape(id: "domino-h", rows: ["XX"], weight: 6, variant: 1),
        PieceShape(id: "domino-v", rows: ["X", "X"], weight: 6, variant: 1),

        PieceShape(id: "line3-h", rows: ["XXX"], weight: 6, variant: 2),
        PieceShape(id: "line3-v", rows: ["X", "X", "X"], weight: 6, variant: 2),
        PieceShape(id: "line4-h", rows: ["XXXX"], weight: 4, variant: 2),
        PieceShape(id: "line4-v", rows: ["X", "X", "X", "X"], weight: 4, variant: 2),
        PieceShape(id: "line5-h", rows: ["XXXXX"], weight: 2, variant: 2),
        PieceShape(id: "line5-v", rows: ["X", "X", "X", "X", "X"], weight: 2, variant: 2),

        PieceShape(id: "square2", rows: ["XX", "XX"], weight: 6, variant: 3),
        PieceShape(id: "square3", rows: ["XXX", "XXX", "XXX"], weight: 2, variant: 3),

        PieceShape(id: "corner-tl", rows: ["XX", "X."], weight: 5, variant: 4),
        PieceShape(id: "corner-tr", rows: ["XX", ".X"], weight: 5, variant: 4),
        PieceShape(id: "corner-bl", rows: ["X.", "XX"], weight: 5, variant: 4),
        PieceShape(id: "corner-br", rows: [".X", "XX"], weight: 5, variant: 4),

        PieceShape(id: "l3-a", rows: ["X..", "X..", "XXX"], weight: 3, variant: 5),
        PieceShape(id: "l3-b", rows: ["..X", "..X", "XXX"], weight: 3, variant: 5),
        PieceShape(id: "l3-c", rows: ["XXX", "X..", "X.."], weight: 3, variant: 5),
        PieceShape(id: "l3-d", rows: ["XXX", "..X", "..X"], weight: 3, variant: 5),

        PieceShape(id: "t-up", rows: ["XXX", ".X."], weight: 4, variant: 6),
        PieceShape(id: "t-down", rows: [".X.", "XXX"], weight: 4, variant: 6),
        PieceShape(id: "t-left", rows: ["X.", "XX", "X."], weight: 4, variant: 6),
        PieceShape(id: "t-right", rows: [".X", "XX", ".X"], weight: 4, variant: 6)
    ]
}
