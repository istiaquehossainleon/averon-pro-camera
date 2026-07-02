@preconcurrency import AVFoundation
import CoreMedia
import CoreVideo
import Foundation
import QuartzCore

final class HistogramService: NSObject, @unchecked Sendable {
    let outputQueue = DispatchQueue(label: "com.averon.camera.histogram")

    private let binCount = 64
    private let minimumUpdateInterval: CFTimeInterval = 0.12
    private var continuation: AsyncStream<LuminanceHistogram>.Continuation?
    private var lastUpdateTime: CFTimeInterval = 0

    func histogramUpdates() -> AsyncStream<LuminanceHistogram> {
        AsyncStream { continuation in
            self.continuation = continuation
            continuation.onTermination = { [weak self] _ in
                self?.continuation = nil
            }
        }
    }

    func reset() {
        lastUpdateTime = 0
        continuation?.yield(.empty)
    }
}

extension HistogramService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let now = CACurrentMediaTime()

        guard now - lastUpdateTime >= minimumUpdateInterval else {
            return
        }

        lastUpdateTime = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let histogram = makeHistogram(from: pixelBuffer) else {
            return
        }

        continuation?.yield(histogram)
    }
}

private extension HistogramService {
    func makeHistogram(from pixelBuffer: CVPixelBuffer) -> LuminanceHistogram? {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer {
            CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly)
        }

        guard CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_32BGRA,
              let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else {
            return nil
        }

        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let pointer = baseAddress.assumingMemoryBound(to: UInt8.self)

        var bins = Array(repeating: 0, count: binCount)
        let sampleStep = max(4, min(width, height) / 90)

        for y in stride(from: 0, to: height, by: sampleStep) {
            let rowOffset = y * bytesPerRow

            for x in stride(from: 0, to: width, by: sampleStep) {
                let pixelOffset = rowOffset + x * 4
                let blue = Double(pointer[pixelOffset])
                let green = Double(pointer[pixelOffset + 1])
                let red = Double(pointer[pixelOffset + 2])
                let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
                let binIndex = min(binCount - 1, Int((luminance / 256.0) * Double(binCount)))
                bins[binIndex] += 1
            }
        }

        guard let maxCount = bins.max(),
              maxCount > 0 else {
            return .empty
        }

        let normalizedBins = bins.map { Double($0) / Double(maxCount) }
        return LuminanceHistogram(bins: normalizedBins)
    }
}
