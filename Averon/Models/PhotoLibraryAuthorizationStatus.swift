import Photos

enum PhotoLibraryAuthorizationStatus: Equatable {
    case notDetermined
    case restricted
    case denied
    case authorized
    case limited
    case unknown

    var canAddPhotos: Bool {
        switch self {
        case .authorized, .limited:
            return true
        case .notDetermined, .restricted, .denied, .unknown:
            return false
        }
    }

    var needsSettingsAction: Bool {
        switch self {
        case .restricted, .denied:
            return true
        case .notDetermined, .authorized, .limited, .unknown:
            return false
        }
    }
}

extension PhotoLibraryAuthorizationStatus {
    init(phAuthorizationStatus: PHAuthorizationStatus) {
        switch phAuthorizationStatus {
        case .notDetermined:
            self = .notDetermined
        case .restricted:
            self = .restricted
        case .denied:
            self = .denied
        case .authorized:
            self = .authorized
        case .limited:
            self = .limited
        @unknown default:
            self = .unknown
        }
    }
}
