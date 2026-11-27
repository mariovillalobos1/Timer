import Foundation
import Observation

/// Drives a `Workout`. Time is derived from wall-clock timestamps, so the clock
/// never drifts no matter how often the UI ticks or how many times you pause.
@Observable
final class TimerEngine {
    enum State: Equatable { case ready, running, paused, finished }

    let workout: Workout

    private(set) var state: State = .ready
    private(set) var segmentIndex = 0
    private(set) var segmentElapsed: TimeInterval = 0
    private(set) var totalElapsed: TimeInterval = 0
    var rounds = 0

    @ObservationIgnored private var accumulated: TimeInterval = 0
    @ObservationIgnored private var resumedAt: Date?
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var lastCueSecond: Int?
    private let sound = SoundPlayer.shared

    init(workout: Workout) {
        self.workout = workout
    }

    // MARK: Derived values for the UI

    var segment: Segment { workout.segments[segmentIndex] }

    var nextSegment: Segment? {
        let next = segmentIndex + 1
        return next < workout.segments.count ? workout.segments[next] : nil
    }

    /// Whole seconds to show on the big clock.
    var displaySeconds: Int {
        if segment.countsUp || segment.duration == nil {
            return Int(segmentElapsed.rounded(.down))
        }
        return Int((segment.duration! - segmentElapsed).rounded(.up))
    }

    /// 0...1 progress through the current segment (0 if open-ended).
    var segmentProgress: Double {
        guard let d = segment.duration, d > 0 else { return 0 }
        return min(1, max(0, segmentElapsed / d))
    }

    // MARK: Controls

    func start() {
        guard state == .ready else { return }
        accumulated = 0
        resumedAt = Date()
        segmentIndex = 0
        segmentElapsed = 0
        totalElapsed = 0
        lastCueSecond = nil
        state = .running
        announceStart(of: segment)
        startTicker()
    }

    func togglePause() {
        switch state {
        case .ready: start()
        case .running: pause()
        case .paused: resume()
        case .finished: break
        }
    }

    func pause() {
        guard state == .running else { return }
        tick()
        if let resumedAt { accumulated += Date().timeIntervalSince(resumedAt) }
        resumedAt = nil
        stopTicker()
        if state == .running { state = .paused }
    }

    func resume() {
        guard state == .paused else { return }
        resumedAt = Date()
        state = .running
        startTicker()
    }

    /// Stop the clock now and show the summary (used to stop a For Time clock).
    func finishNow() {
        guard state == .running || state == .paused else { return }
        if state == .running {
            if let resumedAt { accumulated += Date().timeIntervalSince(resumedAt) }
            resumedAt = nil
        }
        totalElapsed = accumulated
        stopTicker()
        state = .finished
        sound.play(.finish)
    }

    func restart() {
        stopTicker()
        state = .ready
        rounds = 0
        start()
    }

    func stop() {
        stopTicker()
    }

    func adjustRounds(by delta: Int) {
        rounds = max(0, rounds + delta)
    }

    // MARK: Ticking

    private func startTicker() {
        stopTicker()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
        tick()
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func elapsedNow() -> TimeInterval {
        accumulated + (resumedAt.map { Date().timeIntervalSince($0) } ?? 0)
    }

    /// Finds which segment the given total elapsed time falls in.
    private func locate(_ elapsed: TimeInterval) -> (index: Int, offset: TimeInterval)? {
        var remaining = elapsed
        for (index, segment) in workout.segments.enumerated() {
            guard let duration = segment.duration else { return (index, remaining) }
            if remaining < duration { return (index, remaining) }
            remaining -= duration
        }
        return nil
    }

    private func tick() {
        guard state == .running else { return }
        let elapsed = elapsedNow()
        totalElapsed = elapsed

        guard let location = locate(elapsed) else {
            complete()
            return
        }
        let index = location.index
        let offset = location.offset

        if index != segmentIndex {
            segmentIndex = index
            lastCueSecond = nil
            announceStart(of: workout.segments[index])
        }
        segmentElapsed = offset

        if let duration = segment.duration {
            let remaining = Int((duration - offset).rounded(.up))
            if remaining != lastCueSecond {
                let isFirstCheck = lastCueSecond == nil
                lastCueSecond = remaining
                if (1...3).contains(remaining) {
                    sound.play(.tick)
                } else if !isFirstCheck, remaining == 60, segment.phase == .work, duration >= 120 {
                    sound.play(.warning)
                }
            }
        }
    }

    private func complete() {
        stopTicker()
        segmentIndex = workout.segments.count - 1
        segmentElapsed = segment.duration ?? segmentElapsed
        if let total = workout.totalDuration { totalElapsed = total }
        accumulated = totalElapsed
        resumedAt = nil
        state = .finished
        sound.play(.finish)
    }

    private func announceStart(of segment: Segment) {
        switch segment.phase {
        case .prep: break
        case .work: sound.play(.go)
        case .rest: sound.play(.rest)
        }
    }
}
