import XCTest
import AVFoundation
@testable import ICRIP

final class AudioTapTests: XCTestCase {
    func testSpeechConversionPreservesDurationAndAudibleSamples() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2))
        let converter = try XCTUnwrap(TapSpeechConverter(input: format))
        var frames = 0
        var peak: Float = 0
        for chunk in 0..<40 {
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 480))
            buffer.frameLength = 480
            let channels = try XCTUnwrap(buffer.floatChannelData)
            for channel in 0..<2 {
                for sample in 0..<480 {
                    channels[channel][sample] = Float(0.2 * sin(2 * Double.pi * 1000 * Double(chunk * 480 + sample) / 48000))
                }
            }
            if let output = converter.convert(buffer) {
                XCTAssertEqual(output.format.sampleRate, 16000)
                XCTAssertEqual(output.format.channelCount, 1)
                frames += Int(output.frameLength)
                let samples = try XCTUnwrap(output.floatChannelData)[0]
                for index in 0..<Int(output.frameLength) { peak = max(peak, abs(samples[index])) }
            }
        }
        XCTAssertEqual(Double(frames) / 16000, 0.4, accuracy: 0.02)
        XCTAssertGreaterThan(peak, 0.05, "Resampling must deliver audible samples, not silence")
    }

    func testTapCopiesMonoAndStereoWithoutSharingHALMemory() throws {
        for channels: AVAudioChannelCount in [1, 2] {
            for interleaved in [false, true] {
                let format = try XCTUnwrap(AVAudioFormat(commonFormat: .pcmFormatFloat32,
                    sampleRate: 48000, channels: channels, interleaved: interleaved))
                let original = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4))
                original.frameLength = 4
                let inputs = UnsafeMutableAudioBufferListPointer(original.mutableAudioBufferList)
                for input in inputs {
                    let samples = try XCTUnwrap(input.mData).assumingMemoryBound(to: Float.self)
                    for index in 0..<Int(input.mDataByteSize) / MemoryLayout<Float>.size { samples[index] = Float(index + 1) }
                }
                let copy = try XCTUnwrap(TapPCM.copy(format: format, input: original.audioBufferList))
                XCTAssertEqual(copy.frameLength, 4)
                XCTAssertEqual(copy.format, format)
                let outputs = UnsafeMutableAudioBufferListPointer(copy.mutableAudioBufferList)
                for (input, output) in zip(inputs, outputs) {
                    let originalData = try XCTUnwrap(input.mData)
                    memset(originalData, 0, Int(input.mDataByteSize))
                    let copiedSamples = try XCTUnwrap(output.mData).assumingMemoryBound(to: Float.self)
                    for index in 0..<Int(output.mDataByteSize) / MemoryLayout<Float>.size {
                        XCTAssertEqual(copiedSamples[index], Float(index + 1), "HAL can reuse its buffers without changing the delivered samples")
                    }
                }
            }
        }
    }

    func testTapRejectsEmptyOrMisalignedFrames() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4))
        XCTAssertNil(TapPCM.copy(format: format, input: buffer.audioBufferList))
        buffer.frameLength = 4
        let raw = buffer.mutableAudioBufferList
        let list = UnsafeMutableAudioBufferListPointer(raw)
        list[0].mDataByteSize = 3
        XCTAssertNil(TapPCM.copy(format: format, input: UnsafePointer(raw)))
    }

    func testTapRejectsTruncatedSecondChannel() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4))
        buffer.frameLength = 4
        let raw = buffer.mutableAudioBufferList
        let list = UnsafeMutableAudioBufferListPointer(raw)
        list[1].mDataByteSize = 4
        XCTAssertNil(TapPCM.copy(format: format, input: UnsafePointer(raw)))
    }
}
