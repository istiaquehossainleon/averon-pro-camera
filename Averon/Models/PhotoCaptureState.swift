enum PhotoCaptureState: Equatable {
    case idle
    case capturing
    case captured(format: PhotoCaptureFormat, byteCount: Int)
    case failed(message: String)

    var isCapturing: Bool {
        self == .capturing
    }
}
