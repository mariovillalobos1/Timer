import SwiftUI
import UIKit

/// Full-screen clock, readable from across the room.
///
/// Siri Remote:
/// - Click (Select) or Play/Pause: pause / resume
/// - Swipe or press Up / Down: add / remove a round (AMRAP, For Time)
/// - Menu / Back: pause and ask whether to end
struct TimerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var engine: TimerEngine
    @State private var confirmingExit = false
    @FocusState private var focus: FocusTarget?

    private enum FocusTarget: Hashable { case clock, again, done }

    init(workout: Workout) {
        _engine = State(initialValue: TimerEngine(workout: workout))
    }

    private var phaseColor: Color {
        engine.state == .paused ? .gray : engine.segment.phase.color
    }

    var body: some View {
        ZStack {
            // Solid base: full-screen covers are see-through on recent tvOS,
            // so without this the setup screen shows behind the clock.
            Color.black
                .ignoresSafeArea()

            LinearGradient(
                colors: [phaseColor.opacity(0.75), phaseColor.opacity(0.25), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.4), value: phaseColor)

            if engine.state == .finished {
                finishedView
            } else {
                clockView
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            focus = .clock
            engine.start()
        }
        .onDisappear {
            engine.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: engine.state) { _, newState in
            focus = newState == .finished ? .again : .clock
        }
        .onPlayPauseCommand { engine.togglePause() }
        .onExitCommand { handleExit() }
        .alert("End workout?", isPresented: $confirmingExit) {
            Button("Resume", role: .cancel) { engine.resume() }
            if engine.segment.countsUp {
                Button("Stop Clock") { engine.finishNow() }
            }
            Button("Exit", role: .destructive) { dismiss() }
        } message: {
            Text(engine.workout.name)
        }
    }

    // MARK: Running

    private var clockView: some View {
        Button {
            engine.togglePause()
        } label: {
            VStack(spacing: 20) {
                Text(engine.state == .paused ? "PAUSED" : engine.segment.title)
                    .font(.system(size: 96, weight: .black, design: .rounded))
                    .foregroundStyle(engine.state == .paused ? .yellow : .white)

                Text(engine.segment.subtitle ?? " ")
                    .font(.system(size: 48, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))

                Text(TimeFormat.clock(engine.displaySeconds))
                    .font(.system(size: 400, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(.white.opacity(engine.state == .paused ? 0.5 : 1))

                ProgressBar(progress: engine.segmentProgress, color: .white)
                    .frame(width: 1400, height: 22)
                    .opacity(engine.segment.duration == nil ? 0 : 1)

                footer
                    .padding(.top, 30)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(InvisibleButtonStyle())
        .focused($focus, equals: .clock)
        .onMoveCommand { direction in
            guard engine.workout.tracksRounds else { return }
            switch direction {
            case .up: engine.adjustRounds(by: 1)
            case .down: engine.adjustRounds(by: -1)
            default: break
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if engine.workout.tracksRounds {
            VStack(spacing: 8) {
                Text("ROUNDS  \(engine.rounds)")
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                Text("Swipe up on the remote to add a round · down to undo")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.6))
            }
        } else if let next = engine.nextSegment {
            Text("Next: \(next.title) \(next.duration.map { TimeFormat.clock(Int($0)) } ?? "")")
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.75))
        } else {
            Text("Click to pause · Menu to end")
                .font(.title3)
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: Finished

    private var finishedView: some View {
        VStack(spacing: 40) {
            Text("DONE")
                .font(.system(size: 200, weight: .black, design: .rounded))

            Text(engine.workout.name)
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))

            HStack(spacing: 80) {
                stat("TIME", TimeFormat.clock(Int(engine.totalElapsed.rounded())))
                if engine.workout.tracksRounds {
                    stat("ROUNDS", "\(engine.rounds)")
                }
            }

            HStack(spacing: 40) {
                Button {
                    engine.restart()
                } label: {
                    Label("Again", systemImage: "arrow.counterclockwise")
                        .font(.title2.weight(.bold))
                        .padding(.horizontal, 30)
                }
                .focused($focus, equals: .again)

                Button {
                    dismiss()
                } label: {
                    Label("Done", systemImage: "checkmark")
                        .font(.title2.weight(.bold))
                        .padding(.horizontal, 30)
                }
                .focused($focus, equals: .done)
            }
            .padding(.top, 30)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
            Text(value)
                .font(.system(size: 110, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
    }

    private func handleExit() {
        switch engine.state {
        case .running, .paused:
            engine.pause()
            confirmingExit = true
        case .ready, .finished:
            dismiss()
        }
    }
}

private struct InvisibleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

private struct ProgressBar: View {
    let progress: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.2))
                Capsule()
                    .fill(color)
                    .frame(width: proxy.size.width * progress)
            }
        }
    }
}
