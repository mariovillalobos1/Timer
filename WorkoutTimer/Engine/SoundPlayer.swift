import AVFoundation

/// Synthesizes short beeps in memory so the app ships with no audio files.
final class SoundPlayer {
    static let shared = SoundPlayer()

    enum Cue: Hashable {
        case tick      // 3-2-1 countdown
        case go        // a work segment starts
        case rest      // a rest segment starts
        case warning   // one minute left
        case finish    // workout complete
    }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var buffers: [Cue: AVAudioPCMBuffer] = [:]

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

        // Mix with other audio so your music keeps playing. Activating the session
        // can block, so do it off the main thread to keep the UI responsive.
        DispatchQueue.global(qos: .userInitiated).async {
            try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
        }

        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)

        buffers[.tick] = Self.makeBuffer([(880, 0.18)], format: format)
        buffers[.go] = Self.makeBuffer([(1320, 0.7)], format: format)
        buffers[.rest] = Self.makeBuffer([(660, 0.25), (0, 0.08), (440, 0.5)], format: format)
        buffers[.warning] = Self.makeBuffer([(990, 0.15), (0, 0.1), (990, 0.15)], format: format)
        buffers[.finish] = Self.makeBuffer([(1320, 0.3), (0, 0.12), (1320, 0.3), (0, 0.12), (1760, 1.0)], format: format)

        try? engine.start()
    }

    func play(_ cue: Cue) {
        guard let buffer = buffers[cue] else { return }
        if !engine.isRunning { try? engine.start() }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    /// Builds a buffer from (frequency, seconds) notes. Frequency 0 = silence.
    private static func makeBuffer(_ notes: [(Double, Double)], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let totalFrames = notes.reduce(0) { $0 + Int($1.1 * sampleRate) }
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalFrames)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(totalFrames)

        var index = 0
        for (frequency, duration) in notes {
            let frames = Int(duration * sampleRate)
            for i in 0..<frames {
                let t = Double(i) / sampleRate
                var sample = 0.0
                if frequency > 0 {
                    // Short attack / release so the beeps don't click.
                    let envelope = min(1.0, t / 0.005, (duration - t) / 0.04)
                    let wave = sin(2 * .pi * frequency * t) + 0.3 * sin(4 * .pi * frequency * t)
                    sample = 0.55 * envelope * wave
                }
                channel[index] = Float(sample)
                index += 1
            }
        }
        return buffer
    }
}
