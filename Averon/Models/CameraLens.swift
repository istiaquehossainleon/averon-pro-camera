import AVFoundation

enum CameraLens: String, CaseIterable, Equatable, Hashable, Identifiable {
    case ultraWide
    case wide

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .ultraWide:
            return "0.5×"
        case .wide:
            return "1×"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .ultraWide:
            return "Ultra-wide camera, 0.5 times"
        case .wide:
            return "Main camera, 1 times"
        }
    }

    var deviceType: AVCaptureDevice.DeviceType {
        switch self {
        case .ultraWide:
            return .builtInUltraWideCamera
        case .wide:
            return .builtInWideAngleCamera
        }
    }
}
