import SwiftUI

extension Color {
    /// The orange-red used for the clock hands in the app icon.
    static let brand = Color(red: 1.0, green: 0.353, blue: 0.122)
}

struct HomeView: View {
    @State private var activeWorkout: Workout?
    @AppStorage(RecentWorkout.storageKey) private var recentData = Data()

    private let quickRests = [30, 45, 60, 90, 120, 180]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    Text("Workout Timer")
                        .font(.system(size: 64, weight: .heavy, design: .rounded))

                    section("Quick Rest") {
                        HStack(spacing: 30) {
                            ForEach(quickRests, id: \.self) { seconds in
                                Button {
                                    activeWorkout = .rest(seconds: seconds)
                                } label: {
                                    Text(TimeFormat.short(seconds))
                                        .font(.system(size: 40, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 90)
                                }
                            }
                        }
                    }

                    section("Workouts") {
                        HStack(spacing: 40) {
                            ForEach(WorkoutKind.allCases) { kind in
                                NavigationLink(value: kind) {
                                    WorkoutCard(kind: kind)
                                }
                                .buttonStyle(.card)
                            }
                        }
                    }

                    if let recent = RecentWorkout.decode(recentData) {
                        section("Last Workout") {
                            Button {
                                start(recent)
                            } label: {
                                RecentWorkoutRow(recipe: recent)
                            }
                            .buttonStyle(.card)
                        }
                    }
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationDestination(for: WorkoutKind.self) { kind in
                SetupView(kind: kind) { recipe in
                    start(recipe)
                }
            }
        }
        .fullScreenCover(item: $activeWorkout) { workout in
            TimerView(workout: workout)
        }
    }

    /// Starts a workout and, unless it's just a rest, remembers it as the last workout.
    private func start(_ recipe: WorkoutRecipe) {
        if recipe.kind != .rest {
            var saved = recipe
            saved.startedAt = Date()
            recentData = RecentWorkout.encode(saved)
        }
        activeWorkout = recipe.makeWorkout()
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
            content()
        }
        .focusSection()
    }
}

private struct WorkoutCard: View {
    let kind: WorkoutKind

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: kind.systemImage)
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(height: 70)
            Text(kind.title)
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(kind.subtitle)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .frame(height: 60, alignment: .top)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .frame(height: 250)
    }
}

private struct RecentWorkoutRow: View {
    let recipe: WorkoutRecipe

    private var workout: Workout { recipe.makeWorkout() }

    private var detail: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        let now = Date()
        // Within the last minute read "just now" rather than "in 0 seconds".
        let when = now.timeIntervalSince(recipe.startedAt) < 60
            ? "just now"
            : formatter.localizedString(for: recipe.startedAt, relativeTo: now)
        if let total = workout.totalDuration {
            return "\(TimeFormat.clock(Int(total))) total · \(when)"
        }
        return "Open-ended · \(when)"
    }

    var body: some View {
        HStack(spacing: 36) {
            Image(systemName: recipe.kind.systemImage)
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(width: 80)

            VStack(alignment: .leading, spacing: 6) {
                Text(workout.name)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(detail)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 20)

            Label("Start Again", systemImage: "play.fill")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(Color.brand)
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity)
        .frame(height: 120)
    }
}
