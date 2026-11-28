import Foundation

/// The settings a workout was started with, small enough to save and replay later.
struct WorkoutRecipe: Codable, Hashable {
    var kind: WorkoutKind
    var minutes = 0     // AMRAP length
    var interval = 0    // EMOM interval (seconds)
    var rounds = 0      // EMOM / Intervals
    var work = 0        // Intervals work (seconds)
    var rest = 0        // Intervals rest (seconds)
    var capMinutes = 0  // For Time cap (0 = none)
    var seconds = 0     // Rest length
    var leadIn = 0      // Get Ready countdown
    var startedAt = Date()

    func makeWorkout() -> Workout {
        switch kind {
        case .amrap: return .amrap(minutes: minutes, leadIn: leadIn)
        case .emom: return .emom(interval: interval, rounds: rounds, leadIn: leadIn)
        case .intervals: return .intervals(work: work, rest: rest, rounds: rounds, leadIn: leadIn)
        case .forTime: return .forTime(capMinutes: capMinutes, leadIn: leadIn)
        case .rest: return .rest(seconds: seconds)
        }
    }
}

/// Remembers the most recent workout (rest timers don't count, so a rest
/// between sets never replaces the workout you're actually doing).
enum RecentWorkout {
    static let storageKey = "recentWorkout"

    static func decode(_ data: Data) -> WorkoutRecipe? {
        guard !data.isEmpty else { return nil }
        return try? JSONDecoder().decode(WorkoutRecipe.self, from: data)
    }

    static func encode(_ recipe: WorkoutRecipe) -> Data {
        (try? JSONEncoder().encode(recipe)) ?? Data()
    }
}
