import Foundation

/// Local best-score persistence (our side of the split).
/// The engine remains the single source of truth for generation,
/// game-over and the in-session best score; this only stores it
/// between launches.
enum BestScoreStore {
    private static let key = "blockPuzzle.bestScore"

    static func load(defaults: UserDefaults = .standard) -> Int {
        max(0, defaults.integer(forKey: key))
    }

    static func save(_ bestScore: Int, defaults: UserDefaults = .standard) {
        let current = load(defaults: defaults)
        guard bestScore > current else { return }
        defaults.set(bestScore, forKey: key)
    }
}
