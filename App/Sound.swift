import AVFoundation
import UIKit

// Sound/haptics by Haiku's side (v0.2): generated tones, no audio assets, offline.
// MARK: - Sound (generated tones, no audio assets needed, works offline)

final class TonePlayer {
    static let shared = TonePlayer()
    private var players: [String: AVAudioPlayer] = [:]

    func play(frequency: Double, duration: Double, volume: Float = 0.22) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)

        let key = "\(Int(frequency))-\(duration)"
        if players[key] == nil {
            players[key] = try? AVAudioPlayer(data: Self.toneData(frequency: frequency, duration: duration))
            players[key]?.prepareToPlay()
        }
        guard let player = players[key] else { return }
        player.currentTime = 0
        player.volume = volume
        player.play()
    }

    private static func toneData(frequency: Double, duration: Double) -> Data {
        let sampleRate = 44_100
        let frames = Int(Double(sampleRate) * duration)
        var samples = Data()
        for frame in 0..<frames {
            let t = Double(frame) / Double(sampleRate)
            let envelope = min(1.0, Double(frames - frame) / (Double(sampleRate) * 0.03))
            let value = Int16(sin(2 * Double.pi * frequency * t) * envelope * 0.55 * Double(Int16.max))
            appendLE(UInt16(bitPattern: value), to: &samples)
        }
        var wav = Data()
        wav.append(contentsOf: Array("RIFF".utf8))
        appendLE(UInt32(36 + samples.count), to: &wav)
        wav.append(contentsOf: Array("WAVEfmt ".utf8))
        appendLE(UInt32(16), to: &wav)                 // fmt chunk size
        appendLE(UInt16(1), to: &wav)                  // PCM
        appendLE(UInt16(1), to: &wav)                  // mono
        appendLE(UInt32(sampleRate), to: &wav)
        appendLE(UInt32(sampleRate * 2), to: &wav)     // byte rate
        appendLE(UInt16(2), to: &wav)                  // block align
        appendLE(UInt16(16), to: &wav)                 // bits per sample
        wav.append(contentsOf: Array("data".utf8))
        appendLE(UInt32(samples.count), to: &wav)
        wav.append(samples)
        return wav
    }

    private static func appendLE(_ value: UInt16, to data: inout Data) {
        var little = value.littleEndian
        withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
    }

    private static func appendLE(_ value: UInt32, to data: inout Data) {
        var little = value.littleEndian
        withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
    }
}

enum Haptics {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

