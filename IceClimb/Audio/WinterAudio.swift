import AVFoundation
import UIKit

/// Gentle procedural winter audio (no external files required) and crisp haptics.
final class WinterAudio {
    static let shared = WinterAudio()

    var isMuted: Bool = UserDefaults.standard.bool(forKey: "ice_climb_muted") {
        didSet {
            UserDefaults.standard.set(isMuted, forKey: "ice_climb_muted")
            engine.mainMixerNode.outputVolume = isMuted ? 0.0 : 0.35
        }
    }

    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var phase: Double = 0.0
    private var chimePhase: Double = 0.0
    private var chimeFreq: Double = 0.0
    private var chimeEnv: Double = 0.0
    private var ambientTimer: Double = 0.0
    private var noteIndex: Int = 0
    private let scale: [Double] = [261.63, 311.13, 392.00, 466.16, 523.25, 392.00] // soft C minor pentatonic-ish winter feel

    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let notify = UINotificationFeedbackGenerator()

    private init() {}

    func prepare() {
        impactLight.prepare()
        impactMedium.prepare()
        notify.prepare()

        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            return
        }

        let sampleRate = engine.outputNode.inputFormat(forBus: 0).sampleRate
        let validRate = sampleRate > 0 ? sampleRate : 44100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: validRate, channels: 1) else { return }

        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let dt = 1.0 / validRate

            for frame in 0..<Int(frameCount) {
                self.ambientTimer += dt
                // Soft slow ambient chord drone
                self.phase += 2.0 * .pi * 130.81 * dt
                let pad = sin(self.phase) * 0.08 + sin(self.phase * 1.5) * 0.05

                // Periodic delicate bell chime
                if self.ambientTimer > 2.8 {
                    self.ambientTimer = 0.0
                    self.chimeFreq = self.scale[self.noteIndex % self.scale.count]
                    self.noteIndex += 1
                    self.chimeEnv = 0.14
                }

                // Active chime (either ambient or pickup)
                var chime: Double = 0.0
                if self.chimeEnv > 0.0005 {
                    self.chimePhase += 2.0 * .pi * self.chimeFreq * dt
                    chime = sin(self.chimePhase) * self.chimeEnv
                    self.chimeEnv *= 0.99982
                }

                let sample = Float(max(-0.8, min(0.8, pad + chime)))
                for buffer in ablPointer {
                    let buf: UnsafeMutableBufferPointer<Float> = UnsafeMutableBufferPointer(buffer)
                    buf[frame] = sample
                }
            }
            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = isMuted ? 0.0 : 0.35

        try? engine.start()
    }

    func playCoin() {
        guard !isMuted else { return }
        chimeFreq = 880.0
        chimeEnv = 0.22
        impactLight.impactOccurred()
    }

    func playFuel() {
        guard !isMuted else { return }
        chimeFreq = 587.33
        chimeEnv = 0.26
        impactMedium.impactOccurred()
    }

    func playStunt() {
        guard !isMuted else { return }
        chimeFreq = 1046.50
        chimeEnv = 0.28
        notify.notificationOccurred(.success)
    }

    func playLand(intensity: CGFloat) {
        impactLight.impactOccurred(intensity: max(0.25, min(1.0, intensity)))
    }

    func playCrash() {
        notify.notificationOccurred(.error)
    }
}
