import Foundation

nonisolated struct StreakStats: Equatable, Sendable {
    let current: Int
    let longest: Int
    let total: Int
}
