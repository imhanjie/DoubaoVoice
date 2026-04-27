import AVFoundation
import Foundation

public final class AudioRecorderService: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let targetSampleRate: Double = 16_000
    private let chunkSize = 4_096
    private var sourceSamples: [Float] = []
    private var readPosition = 0.0
    private var pending = Data()
    private var inputSampleRate = 48_000.0
    private var onChunk: (@Sendable (Data) -> Void)?
    private var onLevel: (@Sendable (Double) -> Void)?

    public init() {}

    public func start(
        onLevel: (@Sendable (Double) -> Void)? = nil,
        onChunk: @escaping @Sendable (Data) -> Void
    ) async throws {
        guard await Self.requestMicrophoneAccess() else {
            throw DoubaoVoiceError.microphoneDenied
        }

        self.onChunk = onChunk
        self.onLevel = onLevel
        sourceSamples.removeAll(keepingCapacity: true)
        pending.removeAll(keepingCapacity: true)
        readPosition = 0

        let input = engine.inputNode
        let inputFormat = input.outputFormat(forBus: 0)
        guard inputFormat.channelCount > 0 else {
            throw DoubaoVoiceError.audioFormatUnavailable
        }
        inputSampleRate = inputFormat.sampleRate

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1_024, format: inputFormat) { [weak self] buffer, _ in
            self?.consume(buffer: buffer)
        }

        engine.prepare()
        try engine.start()
    }

    public func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        sourceSamples.removeAll(keepingCapacity: false)
        pending.removeAll(keepingCapacity: false)
        onChunk = nil
        onLevel = nil
    }

    private func consume(buffer: AVAudioPCMBuffer) {
        guard let floatData = buffer.floatChannelData else { return }
        let channels = Int(buffer.format.channelCount)
        let frameCount = Int(buffer.frameLength)
        guard channels > 0, frameCount > 0 else { return }

        var sumSquares = 0.0
        for frame in 0..<frameCount {
            var mixed: Float = 0
            for channel in 0..<channels {
                mixed += floatData[channel][frame]
            }
            let sample = mixed / Float(channels)
            sourceSamples.append(sample)
            sumSquares += Double(sample * sample)
        }

        onLevel?(Self.normalizedLevel(rms: sqrt(sumSquares / Double(frameCount))))
        emitResampledPCM()
    }

    private func emitResampledPCM() {
        let step = inputSampleRate / targetSampleRate
        guard step > 0 else { return }

        while readPosition + 1 < Double(sourceSamples.count) {
            let lowerIndex = Int(readPosition)
            let upperIndex = lowerIndex + 1
            let fraction = Float(readPosition - Double(lowerIndex))
            let lower = sourceSamples[lowerIndex]
            let upper = sourceSamples[upperIndex]
            let sample = lower + (upper - lower) * fraction
            appendPCM16(sample)
            readPosition += step

            while pending.count >= chunkSize {
                let chunk = pending.prefix(chunkSize)
                onChunk?(Data(chunk))
                pending.removeFirst(chunkSize)
            }
        }

        let consumed = Int(readPosition)
        if consumed > 0 {
            sourceSamples.removeFirst(min(consumed, sourceSamples.count))
            readPosition -= Double(consumed)
        }
    }

    private func appendPCM16(_ sample: Float) {
        let clamped = max(-1, min(1, sample))
        var intSample = Int16(clamped * Float(Int16.max)).littleEndian
        withUnsafeBytes(of: &intSample) { bytes in
            pending.append(contentsOf: bytes)
        }
    }

    private static func normalizedLevel(rms: Double) -> Double {
        guard rms > 0 else { return 0 }
        let decibels = 20 * log10(rms)
        let normalized = (decibels + 55) / 45
        return min(max(normalized, 0), 1)
    }

    private static func requestMicrophoneAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    continuation.resume(returning: granted)
                }
            }
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }
}
