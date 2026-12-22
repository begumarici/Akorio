//
//  ChordSoundEngine.swift
//  Akorio
//

import AVFoundation
import UIKit

/// Strums a chord shape. The strings are synthesized (Karplus-Strong), so no
/// sampled sound bank has to be bundled or licensed.
final class ChordSoundEngine {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()

    private static let seconds = 2.0
    private static let strumDelay = 0.035
    private static let stringVolume: Float = 0.16

    /// MIDI notes of the sounding strings, low E to high E in standard tuning.
    static func midiNotes(for shape: ChordShape) -> [Int] {
        let openStrings = [40, 45, 50, 55, 59, 64]
        return zip(openStrings, shape.frets).compactMap { open, fret in fret.map { open + $0 } }
    }

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: nil)
    }

    func play(_ shape: ChordShape) {
        // Starting a player while the app is backgrounding throws an uncatchable exception.
        guard UIApplication.shared.applicationState == .active else { return }
        try? AudioSessionCoordinator.shared.prepareForPlayback()
        if !engine.isRunning { try? engine.start() }
        guard engine.isRunning, let buffer = makeBuffer(for: shape) else { return }

        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    func stop() {
        player.stop()
        engine.stop()
    }

    private func makeBuffer(for shape: ChordShape) -> AVAudioPCMBuffer? {
        let format = player.outputFormat(forBus: 0)
        let sampleRate = format.sampleRate
        let frameCount = Int(sampleRate * Self.seconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frameCount)),
              let channels = buffer.floatChannelData else { return nil }
        buffer.frameLength = AVAudioFrameCount(frameCount)

        var mix = [Float](repeating: 0, count: frameCount)
        for (index, note) in Self.midiNotes(for: shape).enumerated() {
            let frequency = 440 * pow(2, Double(note - 69) / 12)
            let start = Int(Double(index) * Self.strumDelay * sampleRate)
            addString(frequency: frequency, from: start, sampleRate: sampleRate, to: &mix)
        }

        // Fade the tail so the cut-off doesn't click.
        let fadeCount = Int(sampleRate * 0.3)
        for offset in 0..<fadeCount {
            mix[frameCount - 1 - offset] *= Float(offset) / Float(fadeCount)
        }

        for channel in 0..<Int(format.channelCount) {
            channels[channel].update(from: mix, count: frameCount)
        }
        return buffer
    }

    /// A burst of noise circulating in a delay line one period long, losing its
    /// highs on every pass the way a plucked string does.
    private func addString(frequency: Double, from start: Int, sampleRate: Double, to mix: inout [Float]) {
        // The averaging filter adds half a sample; an all-pass supplies the fraction that keeps the pitch in tune.
        let period = sampleRate / frequency - 0.5
        let length = Int(period)
        let fraction = Float(period - Double(length))
        let coefficient = (1 - fraction) / (1 + fraction)

        var line = (0..<length).map { _ in Float.random(in: -1...1) }
        for i in 1..<length { line[i] = (line[i] + line[i - 1]) / 2 }

        var position = 0
        var previousOutput: Float = 0
        var previousAverage: Float = 0
        var allPassOutput: Float = 0

        for frame in start..<mix.count {
            let output = line[position]
            mix[frame] += output * Self.stringVolume

            let average = (output + previousOutput) * 0.498
            previousOutput = output
            allPassOutput = coefficient * average + previousAverage - coefficient * allPassOutput
            previousAverage = average

            line[position] = allPassOutput
            position = (position + 1) % length
        }
    }
}
