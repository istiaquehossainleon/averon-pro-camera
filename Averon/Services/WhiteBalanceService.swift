@preconcurrency import AVFoundation
import Foundation

enum WhiteBalanceServiceError: LocalizedError {
    case unavailable

    var errorDescription: String? {
        "Manual white balance is not available on the selected camera."
    }
}

final class WhiteBalanceService: @unchecked Sendable {
    func supportedModes(for device: AVCaptureDevice) -> [WhiteBalanceMode] {
        guard device.isWhiteBalanceModeSupported(.locked) else {
            return [.auto]
        }

        return WhiteBalanceMode.allCases
    }

    func apply(_ mode: WhiteBalanceMode, to device: AVCaptureDevice) throws -> WhiteBalanceMode {
        if mode == .auto {
            try applyAutomaticWhiteBalance(to: device)
            return .auto
        }

        guard device.isWhiteBalanceModeSupported(.locked) else {
            try applyAutomaticWhiteBalance(to: device)
            return .auto
        }

        let gains = clampedGains(
            device.deviceWhiteBalanceGains(for: temperatureAndTintValues(for: mode)),
            maxGain: device.maxWhiteBalanceGain
        )

        do {
            try device.lockForConfiguration()
            defer {
                device.unlockForConfiguration()
            }

            device.setWhiteBalanceModeLocked(with: gains, completionHandler: nil)
            return mode
        } catch {
            throw WhiteBalanceServiceError.unavailable
        }
    }
}

private extension WhiteBalanceService {
    func applyAutomaticWhiteBalance(to device: AVCaptureDevice) throws {
        do {
            try device.lockForConfiguration()
            defer {
                device.unlockForConfiguration()
            }

            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            } else if device.isWhiteBalanceModeSupported(.autoWhiteBalance) {
                device.whiteBalanceMode = .autoWhiteBalance
            } else {
                throw WhiteBalanceServiceError.unavailable
            }
        } catch let error as WhiteBalanceServiceError {
            throw error
        } catch {
            throw WhiteBalanceServiceError.unavailable
        }
    }

    func temperatureAndTintValues(for mode: WhiteBalanceMode) -> AVCaptureDevice.WhiteBalanceTemperatureAndTintValues {
        switch mode {
        case .auto:
            return AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(temperature: 5_200, tint: 0)
        case .daylight:
            return AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(temperature: 5_200, tint: 0)
        case .cloudy:
            return AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(temperature: 6_500, tint: 0)
        case .tungsten:
            return AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(temperature: 3_200, tint: 0)
        case .fluorescent:
            return AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(temperature: 4_000, tint: 10)
        }
    }

    func clampedGains(
        _ gains: AVCaptureDevice.WhiteBalanceGains,
        maxGain: Float
    ) -> AVCaptureDevice.WhiteBalanceGains {
        AVCaptureDevice.WhiteBalanceGains(
            redGain: clampedGain(gains.redGain, maxGain: maxGain),
            greenGain: clampedGain(gains.greenGain, maxGain: maxGain),
            blueGain: clampedGain(gains.blueGain, maxGain: maxGain)
        )
    }

    func clampedGain(_ gain: Float, maxGain: Float) -> Float {
        min(max(gain, 1.0), maxGain)
    }
}
