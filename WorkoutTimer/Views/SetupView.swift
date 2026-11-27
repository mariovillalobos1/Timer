import SwiftUI

/// Configure a workout. Every value is remembered, so next time you can just press Start.
struct SetupView: View {
    let kind: WorkoutKind
    let onStart: (Workout) -> Void

    @AppStorage("leadIn") private var leadIn = 10
    @AppStorage("amrap.minutes") private var amrapMinutes = 20
    @AppStorage("emom.interval") private var emomInterval = 60
    @AppStorage("emom.rounds") private var emomRounds = 10
    @AppStorage("intervals.work") private var intervalWork = 20
    @AppStorage("intervals.rest") private var intervalRest = 10
    @AppStorage("intervals.rounds") private var intervalRounds = 8
    @AppStorage("forTime.cap") private var forTimeCap = 0
    @AppStorage("rest.seconds") private var restSeconds = 60

    @FocusState private var startFocused: Bool

    var body: some View {
        VStack(spacing: 50) {
            VStack(spacing: 10) {
                Label(kind.title, systemImage: kind.systemImage)
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                Text(kind.subtitle)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 24) {
                switch kind {
                case .amrap:
                    ValueAdjuster(title: "Duration", value: $amrapMinutes, range: 1...90, step: { _ in 1 }) { "\($0) min" }
                case .emom:
                    ValueAdjuster(title: "Every", value: $emomInterval, range: 10...600, step: SetupView.secondsStep, format: TimeFormat.clock)
                    ValueAdjuster(title: "Rounds", value: $emomRounds, range: 1...99, step: { _ in 1 }) { "\($0)" }
                case .intervals:
                    ValueAdjuster(title: "Work", value: $intervalWork, range: 5...900, step: SetupView.secondsStep, format: TimeFormat.clock)
                    ValueAdjuster(title: "Rest", value: $intervalRest, range: 0...900, step: SetupView.secondsStep, format: TimeFormat.clock)
                    ValueAdjuster(title: "Rounds", value: $intervalRounds, range: 1...99, step: { _ in 1 }) { "\($0)" }
                case .forTime:
                    ValueAdjuster(title: "Time cap", value: $forTimeCap, range: 0...90, step: { _ in 1 }) { $0 == 0 ? "None" : "\($0) min" }
                case .rest:
                    ValueAdjuster(title: "Rest", value: $restSeconds, range: 5...900, step: SetupView.secondsStep, format: TimeFormat.clock)
                }

                if kind != .rest {
                    ValueAdjuster(title: "Countdown", value: $leadIn, range: 0...30, step: { _ in 5 }) { $0 == 0 ? "Off" : "\($0)s" }
                }
            }
            .focusSection()

            Text(summary)
                .font(.title3)
                .foregroundStyle(.secondary)

            Button {
                onStart(buildWorkout())
            } label: {
                Label("Start", systemImage: "play.fill")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .padding(.horizontal, 60)
                    .padding(.vertical, 8)
            }
            .focused($startFocused)
        }
        .padding(60)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultFocus($startFocused, true)
    }

    private func buildWorkout() -> Workout {
        switch kind {
        case .amrap: return .amrap(minutes: amrapMinutes, leadIn: leadIn)
        case .emom: return .emom(interval: emomInterval, rounds: emomRounds, leadIn: leadIn)
        case .intervals: return .intervals(work: intervalWork, rest: intervalRest, rounds: intervalRounds, leadIn: leadIn)
        case .forTime: return .forTime(capMinutes: forTimeCap, leadIn: leadIn)
        case .rest: return .rest(seconds: restSeconds)
        }
    }

    private var summary: String {
        let workout = buildWorkout()
        guard let total = workout.totalDuration else { return "Open-ended — stop the clock when you finish" }
        return "Total time \(TimeFormat.clock(Int(total)))"
    }

    /// Fine steps for short times, bigger steps for long ones.
    static func secondsStep(_ value: Int) -> Int {
        switch value {
        case ..<60: return 5
        case ..<180: return 15
        default: return 30
        }
    }
}

/// "Label   [ − ]  1:30  [ + ]" row that works with the Siri Remote focus engine.
struct ValueAdjuster: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    /// Step size to use when moving up from / down to a given value.
    let step: (Int) -> Int
    let format: (Int) -> String

    var body: some View {
        HStack(spacing: 36) {
            Text(title)
                .font(.title2.weight(.semibold))
                .frame(width: 300, alignment: .leading)

            Button {
                value = max(range.lowerBound, value - step(value - 1))
            } label: {
                Image(systemName: "minus")
                    .font(.title2.weight(.bold))
                    .frame(width: 70, height: 50)
            }

            Text(format(value))
                .font(.system(size: 60, weight: .bold, design: .rounded))
                .monospacedDigit()
                .frame(width: 300)

            Button {
                value = min(range.upperBound, value + step(value))
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.bold))
                    .frame(width: 70, height: 50)
            }
        }
    }
}
