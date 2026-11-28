import SwiftUI

/// One continuous block of time on the clock (e.g. "GET READY 0:10", "WORK 0:20", "REST 1:00").
struct Segment: Hashable {
    enum Phase: Hashable {
        case prep, work, rest

        var color: Color {
            switch self {
            case .prep: return .orange
            case .work: return .green
            case .rest: return .red
            }
        }
    }

    var phase: Phase
    var title: String
    var subtitle: String?
    /// `nil` means open-ended (only used by an uncapped For Time clock).
    var duration: TimeInterval?
    /// Count up (stopwatch) instead of down.
    var countsUp: Bool = false
}

/// A full timer session: an ordered list of segments.
struct Workout: Hashable, Identifiable {
    let id = UUID()
    var name: String
    var segments: [Segment]
    /// Show a round counter that the remote can bump up/down (AMRAP, For Time).
    var tracksRounds: Bool = false

    /// Total planned length, or `nil` if open-ended.
    var totalDuration: TimeInterval? {
        var total: TimeInterval = 0
        for segment in segments {
            guard let d = segment.duration else { return nil }
            total += d
        }
        return total
    }
}

// MARK: - Builders

extension Workout {
    private static func leadIn(_ seconds: Int) -> [Segment] {
        guard seconds > 0 else { return [] }
        return [Segment(phase: .prep, title: "GET READY", subtitle: nil, duration: TimeInterval(seconds))]
    }

    static func amrap(minutes: Int, leadIn seconds: Int) -> Workout {
        Workout(
            name: "\(minutes) min AMRAP",
            segments: leadIn(seconds) + [
                Segment(phase: .work, title: "AMRAP", subtitle: "\(minutes) minutes", duration: TimeInterval(minutes * 60))
            ],
            tracksRounds: true
        )
    }

    static func emom(interval: Int, rounds: Int, leadIn seconds: Int) -> Workout {
        let work = (1...max(1, rounds)).map { round in
            Segment(phase: .work, title: "EMOM", subtitle: "Round \(round) of \(rounds)", duration: TimeInterval(interval))
        }
        return Workout(name: "EMOM · every \(TimeFormat.clock(interval)) × \(rounds)", segments: leadIn(seconds) + work)
    }

    static func intervals(work: Int, rest: Int, rounds: Int, leadIn seconds: Int) -> Workout {
        var segments = leadIn(seconds)
        for round in 1...max(1, rounds) {
            segments.append(Segment(phase: .work, title: "WORK", subtitle: "Round \(round) of \(rounds)", duration: TimeInterval(work)))
            if rest > 0 && round < rounds {
                segments.append(Segment(phase: .rest, title: "REST", subtitle: "Up next: round \(round + 1) of \(rounds)", duration: TimeInterval(rest)))
            }
        }
        return Workout(name: "Intervals · \(TimeFormat.short(work)) on / \(TimeFormat.short(rest)) off × \(rounds)", segments: segments)
    }

    static func forTime(capMinutes: Int, leadIn seconds: Int) -> Workout {
        let capped = capMinutes > 0
        return Workout(
            name: capped ? "For Time · \(capMinutes) min cap" : "For Time",
            segments: leadIn(seconds) + [
                Segment(
                    phase: .work,
                    title: "FOR TIME",
                    subtitle: capped ? "Time cap \(capMinutes):00" : nil,
                    duration: capped ? TimeInterval(capMinutes * 60) : nil,
                    countsUp: true
                )
            ],
            tracksRounds: true
        )
    }

    static func rest(seconds: Int) -> Workout {
        Workout(
            name: "Rest \(TimeFormat.short(seconds))",
            segments: [Segment(phase: .rest, title: "REST", subtitle: nil, duration: TimeInterval(seconds))]
        )
    }
}

// MARK: - Kinds shown on the home screen

enum WorkoutKind: String, CaseIterable, Identifiable, Hashable, Codable {
    case amrap, emom, intervals, forTime, rest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .amrap: return "AMRAP"
        case .emom: return "EMOM"
        case .intervals: return "Intervals"
        case .forTime: return "For Time"
        case .rest: return "Rest"
        }
    }

    var subtitle: String {
        switch self {
        case .amrap: return "As many rounds as possible"
        case .emom: return "Every minute on the minute"
        case .intervals: return "Work / rest × rounds"
        case .forTime: return "Stopwatch with optional cap"
        case .rest: return "Custom rest between sets"
        }
    }

    var systemImage: String {
        switch self {
        case .amrap: return "repeat"
        case .emom: return "metronome"
        case .intervals: return "arrow.left.arrow.right"
        case .forTime: return "stopwatch"
        case .rest: return "pause.circle"
        }
    }
}

// MARK: - Formatting

enum TimeFormat {
    /// "0:45", "20:00", "1:05:30"
    static func clock(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }

    /// "30s", "1:30", "2 min"
    static func short(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        if seconds % 60 == 0 { return "\(seconds / 60) min" }
        return clock(seconds)
    }
}
