import AVFoundation
import UniformTypeIdentifiers

enum PhotoCaptureFormat: String, CaseIterable, Equatable, Identifiable {
    case heif
    case jpeg
    case raw
    case proRAW

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .heif:
            return "HEIF"
        case .jpeg:
            return "JPEG"
        case .raw:
            return "RAW"
        case .proRAW:
            return "ProRAW"
        }
    }

    var fileExtension: String {
        switch self {
        case .heif:
            return "heic"
        case .jpeg:
            return "jpg"
        case .raw, .proRAW:
            return "dng"
        }
    }

    var codecType: AVVideoCodecType? {
        switch self {
        case .heif:
            return .hevc
        case .jpeg:
            return .jpeg
        case .raw, .proRAW:
            return nil
        }
    }

    var uniformTypeIdentifier: String {
        switch self {
        case .heif:
            return UTType.heic.identifier
        case .jpeg:
            return UTType.jpeg.identifier
        case .raw, .proRAW:
            return AVFileType.dng.rawValue
        }
    }

    var isRawFormat: Bool {
        switch self {
        case .raw, .proRAW:
            return true
        case .heif, .jpeg:
            return false
        }
    }
}

enum PhotoCaptureFormatSupportState: Equatable {
    case supported
    case fallsBack(to: PhotoCaptureFormat, message: String)

    var isSupported: Bool {
        switch self {
        case .supported:
            return true
        case .fallsBack:
            return false
        }
    }

    var fallbackFormat: PhotoCaptureFormat? {
        switch self {
        case .supported:
            return nil
        case .fallsBack(let format, _):
            return format
        }
    }

    var fallbackMessage: String? {
        switch self {
        case .supported:
            return nil
        case .fallsBack(_, let message):
            return message
        }
    }
}

struct PhotoCaptureFormatAvailability: Equatable, Identifiable {
    let format: PhotoCaptureFormat
    let resolvedCaptureFormat: PhotoCaptureFormat
    let supportState: PhotoCaptureFormatSupportState

    var id: String {
        format.id
    }

    var isNativelySupported: Bool {
        supportState.isSupported
    }

    var fallbackMessage: String? {
        supportState.fallbackMessage
    }

    var displayName: String {
        switch supportState {
        case .supported:
            return format.isRawFormat ? "\(format.displayName) ✓" : format.displayName
        case .fallsBack(let fallbackFormat, _):
            return "\(format.displayName) → \(fallbackFormat.displayName)"
        }
    }

    var statusLabel: String? {
        switch supportState {
        case .supported:
            return format.isRawFormat ? "Supported" : nil
        case .fallsBack:
            return "Not Supported"
        }
    }

    var accessibilityLabel: String {
        switch supportState {
        case .supported:
            return "\(format.displayName) supported"
        case .fallsBack(let fallbackFormat, _):
            return "\(format.displayName) unavailable, uses \(fallbackFormat.displayName)"
        }
    }
}
