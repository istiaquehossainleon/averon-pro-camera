import AVFoundation

@MainActor
struct CameraPermissionService {
    func currentStatus() -> CameraAuthorizationStatus {
        CameraAuthorizationStatus(avAuthorizationStatus: AVCaptureDevice.authorizationStatus(for: .video))
    }

    func requestAccess() async -> CameraAuthorizationStatus {
        let granted = await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .video) { granted in
                continuation.resume(returning: granted)
            }
        }

        if granted {
            return .authorized
        } else {
            return currentStatus()
        }
    }
}

private extension CameraAuthorizationStatus {
    init(avAuthorizationStatus: AVAuthorizationStatus) {
        switch avAuthorizationStatus {
        case .notDetermined:
            self = .notDetermined
        case .restricted:
            self = .restricted
        case .denied:
            self = .denied
        case .authorized:
            self = .authorized
        @unknown default:
            self = .unknown
        }
    }
}
