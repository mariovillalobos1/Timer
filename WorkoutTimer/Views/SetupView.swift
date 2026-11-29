import SwiftUI

/// Configure a workout. Every value is remembered, so next time you can just press Start.
/// Focus starts on the first setting; swipe left/right to change it, down to move on.
struct SetupView: View {
    let kind: WorkoutKind
    let onStart: (WorkoutRecipe) -> Void

    @AppStorage("leadIn") private var leadIn = 10
    @AppStorage("amrap.minutes") private var amrapMinutes = 20
    @AppStorage("emom.interval") private var emomInterval = 60
    @AppStorage("emom.rounds") private var emomRounds = 10
    @AppStorage("intervals.work") private var intervalWork = 20
    @AppStorage("intervals.rest") private var intervalRest = 10
    @AppStorage("intervals.rounds") private var intervalRounds = 8
    @AppStorage("forTime.cap") private var forTimeCap = 0
    @AppStorage("rest.seconds") private var restSeconds = 60
    @AppStorage(SavedWorkouts.storageKey) private var savedData = Data()

    private enum Field: Hashable { case firstSetting }
    @FocusState private var focus: Field?

    @State private var naming = false
    @State private var saveName = ""
    @State private var confirmation: String?

    var body: some View {
        VStack(spacing: 40) {
            VStack(spacing: 10) {
                Label(kind.title, systemImage: kind.systemImage)
                    .font(.system(size: 60, weight: .heavy, design: .rounded))
                Text(kind.subtitle)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 20) {
                switch kind {
                case .amrap:
                    ValueAdjuster(title: "Duration", value: $amrapMinutes, range: 1...90, step: { _ in 1 }) { "\($0) min" }
                        .focused($focus, equals: .firstSetting)
                case .emom:
                    ValueAdjuster(title: "Every", value: $emomInterval, range: 10...600, step: SetupView.secondsStep, format: TimeFormat.clock)
                        .focused($focus, equals: .firstSetting)
                    ValueAdjuster(title: "Rounds", value: $emomRounds, range: 1...99, step: { _ in 1 }) { "\($0)" }
                case .intervals:
                    ValueAdjuster(title: "Work", value: $intervalWork, range: 5...900, step: SetupView.secondsStep, format: TimeFormat.clock)
                        .focused($focus, equals: .firstSetting)
                    ValueAdjuster(title: "Rest", value: $intervalRest, range: 0...900, step: SetupView.secondsStep, format: TimeFormat.clock)
                    ValueAdjuster(title: "Rounds", value: $intervalRounds, range: 1...99, step: { _ in 1 }) { "\($0)" }
                case .forTime:
                    ValueAdjuster(title: "Time cap", value: $forTimeCap, range: 0...90, step: { _ in 1 }) { $0 == 0 ? "None" : "\($0) min" }
                        .focused($focus, equals: .firstSetting)
                case .rest:
                    ValueAdjuster(title: "Rest", value: $restSeconds, range: 5...900, step: SetupView.secondsStep, format: TimeFormat.clock)
                        .focused($focus, equals: .firstSetting)
                }

                if kind != .rest {
                    ValueAdjuster(title: "Countdown", value: $leadIn, range: 0...30, step: { _ in 5 }) { $0 == 0 ? "Off" : "\($0)s" }
                }
            }
            .frame(width: 1100)
            .focusSection()

            Text(confirmation ?? "\(summary)  ·  Swipe left or right to change a value")
                .font(.title3)
                .foregroundStyle(confirmation == nil ? Color.secondary : Color.brand)
                .animation(.easeInOut, value: confirmation)

            HStack(spacing: 40) {
                Button {
                    saveName = recipe.makeWorkout().name
                    naming = true
                } label: {
                    Label("Save", systemImage: "bookmark.fill")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .padding(.horizontal, 30)
                        .padding(.vertical, 8)
                }

                Button {
                    onStart(recipe)
                } label: {
                    Label("Start", systemImage: "play.fill")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .padding(.horizontal, 50)
                        .padding(.vertical, 8)
                }
            }
            .focusSection()
        }
        .padding(50)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultFocus($focus, .firstSetting)
        .onAppear { focus = .firstSetting }
        .alert("Save Workout", isPresented: $naming) {
            TextField("Name", text: $saveName)
            Button("Save") { save() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will appear under Saved Workouts on the home screen.")
        }
    }

    private var recipe: WorkoutRecipe {
        WorkoutRecipe(
            kind: kind,
            minutes: amrapMinutes,
            interval: emomInterval,
            rounds: kind == .emom ? emomRounds : intervalRounds,
            work: intervalWork,
            rest: intervalRest,
            capMinutes: forTimeCap,
            seconds: restSeconds,
            leadIn: leadIn
        )
    }

    private func save() {
        var new = recipe
        let trimmed = saveName.trimmingCharacters(in: .whitespacesAndNewlines)
        new.name = trimmed.isEmpty ? nil : trimmed
        savedData = SavedWorkouts.encode(SavedWorkouts.decode(savedData) + [new])

        confirmation = "Saved “\(new.displayName)”"
        Task {
            try? await Task.sleep(for: .seconds(3))
            confirmation = nil
        }
    }

    private var summary: String {
        guard let total = recipe.makeWorkout().totalDuration else { return "Open-ended" }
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

/// One setting row. When focused, swipe (or press) left/right on the remote to change it.
struct ValueAdjuster: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    /// Step size to use when moving up from / down to a given value.
    let step: (Int) -> Int
    let format: (Int) -> String

    var body: some View {
        AdjusterRow(title: title, value: format(value),
                    canDecrease: value > range.lowerBound,
                    canIncrease: value < range.upperBound)
            .focusable()
            .onMoveCommand { direction in
                switch direction {
                case .left: value = max(range.lowerBound, value - step(value - 1))
                case .right: value = min(range.upperBound, value + step(value))
                default: break
                }
            }
    }
}

/// Visual for `ValueAdjuster`; reads focus from the environment so it can highlight itself.
private struct AdjusterRow: View {
    let title: String
    let value: String
    let canDecrease: Bool
    let canIncrease: Bool

    @Environment(\.isFocused) private var isFocused

    var body: some View {
        HStack(spacing: 30) {
            Text(title)
                .font(.system(size: 36, weight: .semibold, design: .rounded))
            Spacer()
            Image(systemName: "chevron.left")
                .opacity(canDecrease ? 1 : 0.25)
            Text(value)
                .font(.system(size: 54, weight: .bold, design: .rounded))
                .monospacedDigit()
                .frame(minWidth: 240)
            Image(systemName: "chevron.right")
                .opacity(canIncrease ? 1 : 0.25)
        }
        .font(.system(size: 34, weight: .bold))
        .foregroundStyle(isFocused ? Color.black : Color.primary)
        .padding(.horizontal, 40)
        .frame(height: 100)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(isFocused ? Color.white : Color.white.opacity(0.08))
        )
        .scaleEffect(isFocused ? 1.03 : 1)
        .shadow(color: .black.opacity(isFocused ? 0.4 : 0), radius: 16, y: 8)
        .animation(.easeOut(duration: 0.15), value: isFocused)
    }
}
