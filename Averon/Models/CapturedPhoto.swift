import Foundation

enum CapturedPhotoPreviewOrientation: String, Equatable {
    case portrait
    case landscapeRight
}

struct CapturedPhoto: Equatable, Identifiable {
    let id: UUID
    let data: Data
    let format: PhotoCaptureFormat
    let capturedAt: Date
    let previewOrientation: CapturedPhotoPreviewOrientation

    init(
        id: UUID = UUID(),
        data: Data,
        format: PhotoCaptureFormat,
        capturedAt: Date = Date(),
        previewOrientation: CapturedPhotoPreviewOrientation = .portrait
    ) {
        self.id = id
        self.data = data
        self.format = format
        self.capturedAt = capturedAt
        self.previewOrientation = previewOrientation
    }

    var byteCount: Int {
        data.count
    }

    var filename: String {
        "Averon-\(id.uuidString).\(format.fileExtension)"
    }

    func withPreviewOrientation(_ previewOrientation: CapturedPhotoPreviewOrientation) -> CapturedPhoto {
        CapturedPhoto(
            id: id,
            data: data,
            format: format,
            capturedAt: capturedAt,
            previewOrientation: previewOrientation
        )
    }
}

struct PhotoCaptureResult: Equatable {
    let requestedFormat: PhotoCaptureFormat
    let photo: CapturedPhoto
    let fallbackMessage: String?

    var usedFallback: Bool {
        requestedFormat != photo.format
    }
}
