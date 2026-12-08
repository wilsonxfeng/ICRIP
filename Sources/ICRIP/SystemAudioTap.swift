import AVFoundation
import CoreAudio
import OSLog
import ICRIPCore

/// Audio-only HAL capture. It neither enumerates screens nor creates a screen stream.
@available(macOS 14.2, *)
@MainActor final class SystemAudioTap {
    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var ioProc: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "co.icrip.system-audio")

    func start(onBuffer: @escaping (AVAudioPCMBuffer) -> Void) throws {
        stop()
        do {
            var process = AudioObjectID(kAudioObjectUnknown)
            var pid = ProcessInfo.processInfo.processIdentifier
            var size = UInt32(MemoryLayout<AudioObjectID>.size)
            var address = property(kAudioHardwarePropertyTranslatePIDToProcessObject)
            let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address,
                UInt32(MemoryLayout<pid_t>.size), &pid, &size, &process)
            let exclusions = status == noErr && process != kAudioObjectUnknown ? [process] : []
            let description = CATapDescription(monoGlobalTapButExcludeProcesses: exclusions)
            description.name = "ICRIP Meeting Audio"
            description.uuid = UUID()
            description.isPrivate = true
            description.muteBehavior = .unmuted
            try check(AudioHardwareCreateProcessTap(description, &tap), "create audio tap")

            var asbd = AudioStreamBasicDescription()
            size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
            address = property(kAudioTapPropertyFormat)
            try check(AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &asbd), "read audio format")
            guard asbd.mFormatID == kAudioFormatLinearPCM, asbd.mBytesPerFrame > 0,
                  let format = AVAudioFormat(streamDescription: &asbd) else {
                throw ICRIPError.message("Meeting audio returned an unsupported PCM format. Try Microphone input.")
            }
            let configuration: [String: Any] = [
                kAudioAggregateDeviceNameKey: "ICRIP Meeting Audio",
                kAudioAggregateDeviceUIDKey: "co.icrip.audio." + UUID().uuidString,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceIsStackedKey: false,
                kAudioAggregateDeviceSubDeviceListKey: [],
                kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString,
                                                 kAudioSubTapDriftCompensationKey: true]],
                kAudioAggregateDeviceTapAutoStartKey: false
            ]
            try check(AudioHardwareCreateAggregateDevice(configuration as CFDictionary, &device), "create audio input")
            var deviceFormat = AudioStreamBasicDescription()
            size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
            address = property(kAudioDevicePropertyStreamFormat)
            address.mScope = kAudioObjectPropertyScopeInput
            try check(AudioObjectGetPropertyData(device, &address, 0, nil, &size, &deviceFormat), "read input format")
            guard let inputFormat = AVAudioFormat(streamDescription: &deviceFormat),
                  let converter = TapSpeechConverter(input: inputFormat) else {
                throw ICRIPError.message("Meeting audio cannot be converted for speech recognition.")
            }
            Logger(subsystem: "co.icrip.desktop", category: "audioTap").info("Tap rate=\(format.sampleRate, privacy: .public) channels=\(format.channelCount, privacy: .public); input rate=\(inputFormat.sampleRate, privacy: .public) channels=\(inputFormat.channelCount, privacy: .public)")
            try check(AudioDeviceCreateIOProcIDWithBlock(&ioProc, device, queue) { _, input, _, _, _ in
                // Own the samples before returning to HAL; its input memory is reused.
                if let buffer = TapPCM.copy(format: inputFormat, input: input),
                   let speech = converter.convert(buffer) { onBuffer(speech) }
            }, "attach audio input")
            try check(AudioDeviceStart(device, ioProc), "start audio input")
        } catch {
            stop()
            throw error
        }
    }

    func stop() {
        if let ioProc, device != kAudioObjectUnknown {
            AudioDeviceStop(device, ioProc)
            AudioDeviceDestroyIOProcID(device, ioProc)
        }
        ioProc = nil
        if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device) }
        device = AudioObjectID(kAudioObjectUnknown)
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
        tap = AudioObjectID(kAudioObjectUnknown)
    }

    private func property(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private func check(_ status: OSStatus, _ operation: String) throws {
        guard status != noErr else { return }
        throw ICRIPError.message("Could not \(operation) (Core Audio \(status)). Allow ICRIP in Settings → Privacy & Security → Screen & System Audio Recording → System Audio Recording Only, then retry. No screen capture is used for Meeting audio. If access is already allowed, check your audio output device or try Microphone input.")
    }
}

/// Stateful resampling on the serial audio queue, matching the previous 16 kHz STT input.
final class TapSpeechConverter {
    private let converter: AVAudioConverter
    private let output: AVAudioFormat
    init?(input: AVAudioFormat) {
        guard let output = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000,
                                        channels: 1, interleaved: false),
              let converter = AVAudioConverter(from: input, to: output) else { return nil }
        self.converter = converter; self.output = output
    }
    func convert(_ input: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        let capacity = AVAudioFrameCount(ceil(Double(input.frameLength) * output.sampleRate / input.format.sampleRate)) + 32
        guard let buffer = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: capacity) else { return nil }
        var supplied = false
        var error: NSError?
        let status = converter.convert(to: buffer, error: &error) { _, inputStatus in
            if supplied { inputStatus.pointee = .noDataNow; return nil }
            supplied = true; inputStatus.pointee = .haveData; return input
        }
        guard status != .error, error == nil, buffer.frameLength > 0 else { return nil }
        return buffer
    }
}

enum TapPCM {
    static func copy(format: AVAudioFormat, input: UnsafePointer<AudioBufferList>) -> AVAudioPCMBuffer? {
        let sources = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        let bytesPerFrame = format.streamDescription.pointee.mBytesPerFrame
        guard bytesPerFrame > 0, let first = sources.first, first.mDataByteSize > 0,
              first.mDataByteSize % bytesPerFrame == 0 else { return nil }
        let frames = first.mDataByteSize / bytesPerFrame
        guard let result = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        result.frameLength = frames
        let destinations = UnsafeMutableAudioBufferListPointer(result.mutableAudioBufferList)
        guard sources.count == destinations.count else { return nil }
        for index in sources.indices {
            guard sources[index].mNumberChannels == destinations[index].mNumberChannels,
                  sources[index].mDataByteSize >= destinations[index].mDataByteSize,
                  let source = sources[index].mData, let destination = destinations[index].mData else { return nil }
            memcpy(destination, source, Int(destinations[index].mDataByteSize))
        }
        return result
    }
}
