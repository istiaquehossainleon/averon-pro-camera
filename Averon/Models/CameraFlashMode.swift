import AVFoundation

enum CameraFlashMode: String, CaseIterable, Equatable, Hashable, Identifiable {
    case auto
    case on
    case off

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .auto:
            return "Auto"
        case .on:
            return "On"
        case .off:
            return "Off"
        }
    }

    var shortDisplayName: String {
        switch self {
        case .auto:
            return "Auto"
        case .on:
            return "On"
        case .off:
            return "Off"
        }
    }

    var systemImageName: String {
        switch self {
        case .auto:
            return "bolt.circle"
        case .on:
            return "bolt.fill"
        case .off:
            return "bolt.slash.fill"
        }
    }

    var avFlashMode: AVCaptureDevice.FlashMode {
        switch self {
        case .auto:
            return .auto
        case .on:
            return .on
        case .off:
            return .off
        }
    }

    init?(avFlashMode: AVCaptureDevice.FlashMode) {
        switch avFlashMode {
        case .auto:
            self = .auto
        case .on:
            self = .on
        case .off:
            self = .off
        @unknown default:
            return nil
        }
    }
}
