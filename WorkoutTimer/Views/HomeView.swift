import SwiftUI

extension Color {
    /// The orange-red used for the clock hands in the app icon.
    static let brand = Color(red: 1.0, green: 0.353, blue: 0.122)
}

struct HomeView: View {
    @State private var activeWorkout: Workout?
    @AppStorage(SavedWorkouts.storageKey) private var savedData = Data()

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

                    section("Saved Workouts") {
                        let saved = SavedWorkouts.decode(savedData)
                        if saved.isEmpty {
                            Text("Set up any workout and press Save to keep it here.")
                                .font(.system(size: 26, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(height: 120, alignment: .leading)
                        } else {
                            ScrollView(.horizontal) {
                                HStack(spacing: 40) {
                                    ForEach(saved) { recipe in
                                        Button {
                                            start(recipe)
                                        } label: {
                                            SavedWorkoutCard(recipe: recipe)
                                        }
                                        .buttonStyle(.card)
                                        .contextMenu {
                                            Button("Delete “\(recipe.displayName)”", systemImage: "trash", role: .destructive) {
                                                delete(recipe)
                                            }
                                        }
                                    }
                                }
                                .padding(.vertical, 20)
                            }
                            .scrollClipDisabled()
                            .padding(.vertical, -20)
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
        // Keep the Top Shelf in sync: on launch and whenever a workout is saved or deleted.
        .onChange(of: savedData, initial: true) { _, data in
            SavedWorkouts.publishToTopShelf(SavedWorkouts.decode(data))
        }
        // A Top Shelf card opens workouttimer://start/<id>.
        .onOpenURL { url in
            guard url.scheme == TopShelfStore.urlScheme, url.host == "start",
                  let recipe = SavedWorkouts.decode(savedData)
                    .first(where: { $0.id.uuidString == url.lastPathComponent })
            else { return }
            start(recipe)
        }
    }

    private func start(_ recipe: WorkoutRecipe) {
        activeWorkout = recipe.makeWorkout()
    }

    private func delete(_ recipe: WorkoutRecipe) {
        savedData = SavedWorkouts.encode(SavedWorkouts.decode(savedData).filter { $0.id != recipe.id })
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

private struct SavedWorkoutCard: View {
    let recipe: WorkoutRecipe

    private var detail: String {
        let workout = recipe.makeWorkout()
        let total = workout.totalDuration.map { TimeFormat.clock(Int($0)) + " total" } ?? "Open-ended"
        // Show the type only when the name doesn't already say it ("Monday Tabata" vs "20 min AMRAP").
        let nameSaysType = recipe.displayName.localizedCaseInsensitiveContains(recipe.kind.title)
        return nameSaysType ? total : "\(recipe.kind.title) · \(total)"
    }

    var body: some View {
        HStack(spacing: 28) {
            Image(systemName: recipe.kind.systemImage)
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(width: 70)

            VStack(alignment: .leading, spacing: 6) {
                Text(recipe.displayName)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(detail)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 32)
        .frame(width: 520, height: 120)
    }
}
