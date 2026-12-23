import Foundation
import AVFoundation
import CoreMedia

// Explicit PCM copy from ScreenCaptureKit and format conversion for Speech.
enum AudioInput {
    static func pcm(from sample: CMSampleBuffer) -> AVAudioPCMBuffer? {
        guard sample.isValid, CMSampleBufferDataIsReady(sample),
              var description = sample.formatDescription?.audioStreamBasicDescription,
              let format = AVAudioFormat(streamDescription: &description),
              format.sampleRate > 0, format.channelCount > 0,
              sample.numSamples > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sample.numSamples)) else { return nil }
        buffer.frameLength = AVAudioFrameCount(sample.numSamples)
        guard CMSampleBufferCopyPCMDataIntoAudioBufferList(sample, at: 0, frameCount: Int32(sample.numSamples), into: buffer.mutableAudioBufferList) == noErr else { return nil }
        return buffer
    }

    static func peak(_ buffer: AVAudioPCMBuffer) -> Float {
        let frames = Int(buffer.frameLength), channels = Int(buffer.format.channelCount)
        guard frames > 0, channels > 0 else { return 0 }
        let count = buffer.format.isInterleaved ? frames * channels : frames
        let planes = buffer.format.isInterleaved ? 1 : channels
        var maxValue: Float = 0
        for plane in 0..<planes {
            if let floats = buffer.floatChannelData {
                for i in 0..<count { let v = abs(floats[plane][i]); if v.isFinite { maxValue = max(maxValue, v) } }
            } else if let ints = buffer.int16ChannelData {
                for i in 0..<count { maxValue = max(maxValue, abs(Float(ints[plane][i]) / 32768)) }
            } else if let ints = buffer.int32ChannelData {
                for i in 0..<count { maxValue = max(maxValue, abs(Float(ints[plane][i]) / 2147483648)) }
            }
        }
        return min(maxValue, 1)
    }
}

final class SpeechPCMConverter {
    private var converter: AVAudioConverter?
    private var input: AVAudioFormat?
    private var target: AVAudioFormat?
    func convert(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard buffer.frameLength > 0, format.sampleRate > 0, format.channelCount > 0 else { return nil }
        if buffer.format == format { return buffer }
        if input != buffer.format || target != format {
            converter = AVAudioConverter(from: buffer.format, to: format)
            converter?.primeMethod = .none
            input = buffer.format; target = format
        }
        guard let converter else { return nil }
        let frameCount = max(1, Int(ceil(Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate)) + 32)
        guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frameCount)) else { return nil }
        var supplied = false
        var error: NSError?
        let result = converter.convert(to: out, error: &error) { _, status in
            if supplied { status.pointee = .noDataNow; return nil }
            supplied = true; status.pointee = .haveData; return buffer
        }
        guard result != .error, error == nil, out.frameLength > 0 else { return nil }
        return out
    }
}
