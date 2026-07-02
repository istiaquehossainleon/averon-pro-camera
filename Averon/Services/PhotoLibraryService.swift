@preconcurrency import Photos
import Foundation

enum PhotoLibraryError: LocalizedError {
    case accessDenied
    case accessRestricted
    case accessUnknown
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Photos access is denied. Open Settings to allow Averon to save photos."
        case .accessRestricted:
            return "Photos access is restricted by Screen Time, parental controls, or device management."
        case .accessUnknown:
            return "Averon found an unknown Photos permission state."
        case .saveFailed:
            return "iOS could not save this photo to the Photos library."
        }
    }
}

struct PhotoLibraryService {
    func currentAuthorizationStatus() -> PhotoLibraryAuthorizationStatus {
        PhotoLibraryAuthorizationStatus(
            phAuthorizationStatus: PHPhotoLibrary.authorizationStatus(for: .addOnly)
        )
    }

    func requestAddOnlyAccess() async -> PhotoLibraryAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                continuation.resume(
                    returning: PhotoLibraryAuthorizationStatus(phAuthorizationStatus: status)
                )
            }
        }
    }

    func savePhoto(_ photo: CapturedPhoto) async throws -> PhotoLibraryAuthorizationStatus {
        let authorizationStatus = await effectiveAuthorizationStatus()

        switch authorizationStatus {
        case .authorized, .limited:
            try await saveAuthorizedPhoto(photo)
            return authorizationStatus
        case .denied:
            throw PhotoLibraryError.accessDenied
        case .restricted:
            throw PhotoLibraryError.accessRestricted
        case .unknown:
            throw PhotoLibraryError.accessUnknown
        case .notDetermined:
            throw PhotoLibraryError.accessDenied
        }
    }
}

private extension PhotoLibraryService {
    func effectiveAuthorizationStatus() async -> PhotoLibraryAuthorizationStatus {
        let currentStatus = currentAuthorizationStatus()

        if currentStatus == .notDetermined {
            return await requestAddOnlyAccess()
        }

        return currentStatus
    }

    func saveAuthorizedPhoto(_ photo: CapturedPhoto) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let photoData = photo.data
            let filename = photo.filename
            let uniformTypeIdentifier = photo.format.uniformTypeIdentifier

            PHPhotoLibrary.shared().performChanges {
                let creationRequest = PHAssetCreationRequest.forAsset()
                let options = PHAssetResourceCreationOptions()
                options.originalFilename = filename
                options.uniformTypeIdentifier = uniformTypeIdentifier
                creationRequest.addResource(with: .photo, data: photoData, options: options)
            } completionHandler: { success, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: PhotoLibraryError.saveFailed)
                }
            }
        }
    }
}
