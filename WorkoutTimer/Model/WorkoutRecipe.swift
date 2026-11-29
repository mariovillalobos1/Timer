import Foundation
import TVServices

/// The settings a workout is started with, small enough to save and replay later.
struct WorkoutRecipe: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String?   // set when you save it as one of your own workouts
    var kind: WorkoutKind
    var minutes = 0     // AMRAP length
    var interval = 0    // EMOM interval (seconds)
    var rounds = 0      // EMOM / Intervals
    var work = 0        // Intervals work (seconds)
    var rest = 0        // Intervals rest (seconds)
    var capMinutes = 0  // For Time cap (0 = none)
    var seconds = 0     // Rest length
    var leadIn = 0      // Get Ready countdown

    /// Your name for it if you gave one, otherwise a description like "20 min AMRAP".
    var displayName: String {
        if let name, !name.trimmingCharacters(in: .whitespaces).isEmpty { return name }
        return makeWorkout().name
    }

    func makeWorkout() -> Workout {
        var workout: Workout
        switch kind {
        case .amrap: workout = .amrap(minutes: minutes, leadIn: leadIn)
        case .emom: workout = .emom(interval: interval, rounds: rounds, leadIn: leadIn)
        case .intervals: workout = .intervals(work: work, rest: rest, rounds: rounds, leadIn: leadIn)
        case .forTime: workout = .forTime(capMinutes: capMinutes, leadIn: leadIn)
        case .rest: workout = .rest(seconds: seconds)
        }
        if let name, !name.trimmingCharacters(in: .whitespaces).isEmpty { workout.name = name }
        return workout
    }
}

/// Your saved workouts, stored as JSON in user defaults via `@AppStorage(SavedWorkouts.storageKey)`.
enum SavedWorkouts {
    static let storageKey = "savedWorkouts"

    static func decode(_ data: Data) -> [WorkoutRecipe] {
        guard !data.isEmpty else { return [] }
        return (try? JSONDecoder().decode([WorkoutRecipe].self, from: data)) ?? []
    }

    static func encode(_ recipes: [WorkoutRecipe]) -> Data {
        (try? JSONEncoder().encode(recipes)) ?? Data()
    }
}

extension SavedWorkouts {
    /// Copies the saved workouts to the Top Shelf extension and asks tvOS to refresh it.
    static func publishToTopShelf(_ recipes: [WorkoutRecipe]) {
        TopShelfStore.save(recipes.map {
            TopShelfWorkout(id: $0.id.uuidString, title: $0.displayName, kind: $0.kind.rawValue)
        })
        TVTopShelfContentProvider.topShelfContentDidChange()
    }
}
