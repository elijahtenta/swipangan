import AVFoundation
import Foundation
@main struct AudioInputTests {
    static func main() {
        let inFormat = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
        let outFormat = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
        let source = AVAudioPCMBuffer(pcmFormat: inFormat, frameCapacity: 4800)!
        source.frameLength = 4800
        for channel in 0..<2 {
            for i in 0..<4800 { source.floatChannelData![channel][i] = 0.2 * sin(Float(i) * 0.03) }
        }
        precondition(AudioInput.peak(source) > 0.19)
        let converter = SpeechPCMConverter()
        let out = converter.convert(source, to: outFormat)!
        print("First output: ", out.frameLength, out.format, AudioInput.peak(out))
        precondition(out.format == outFormat && out.frameLength > 0 && out.frameLength <= 1632)
        precondition(AudioInput.peak(out) > 0.05)
        let next = converter.convert(source, to: outFormat)!
        print("Next output:", next.frameLength, AudioInput.peak(next))
        precondition(next.frameLength > 0)
        var total = Int(out.frameLength) + Int(next.frameLength)
        for _ in 0..<18 { total += Int(converter.convert(source, to: outFormat)!.frameLength) }
        precondition(abs(total - 32000) < 1600, "Continuous sample count is not within 5% of expected")
        let silent = AVAudioPCMBuffer(pcmFormat: inFormat, frameCapacity: 4800)!
        silent.frameLength = 4800
        for c in 0..<2 { for i in 0..<4800 { silent.floatChannelData![c][i] = 0 } }
        precondition(AudioInput.peak(silent) == 0)
        print("Audio pipeline: signal measurement, stereo-to-native PCM conversion and continuous chunks passed.")
    }
}
