import SwiftUI

struct HomeView: View {
    @State private var activeWorkout: Workout?

    private let quickRests = [30, 45, 60, 90, 120, 180]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 70) {
                    Text("Workout Timer")
                        .font(.system(size: 76, weight: .heavy, design: .rounded))

                    VStack(alignment: .leading, spacing: 24) {
                        Text("Quick Rest")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 30) {
                            ForEach(quickRests, id: \.self) { seconds in
                                Button {
                                    activeWorkout = .rest(seconds: seconds)
                                } label: {
                                    Text(TimeFormat.short(seconds))
                                        .font(.system(size: 44, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                        .frame(width: 180, height: 90)
                                }
                            }
                        }
                    }
                    .focusSection()

                    VStack(alignment: .leading, spacing: 24) {
                        Text("Workouts")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 40) {
                            ForEach(WorkoutKind.allCases) { kind in
                                NavigationLink(value: kind) {
                                    WorkoutCard(kind: kind)
                                }
                                .buttonStyle(.card)
                            }
                        }
                    }
                    .focusSection()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationDestination(for: WorkoutKind.self) { kind in
                SetupView(kind: kind) { workout in
                    activeWorkout = workout
                }
            }
        }
        .fullScreenCover(item: $activeWorkout) { workout in
            TimerView(workout: workout)
        }
    }
}

private struct WorkoutCard: View {
    let kind: WorkoutKind

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: kind.systemImage)
                .font(.system(size: 64, weight: .semibold))
            Text(kind.title)
                .font(.title2.weight(.bold))
            Text(kind.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(24)
        .frame(width: 270, height: 300)
    }
}
