enum CameraPreviewState: Equatable {
    case idle
    case configuring
    case running
    case failed(message: String)

    var isPreviewVisible: Bool {
        switch self {
        case .running:
            return true
        case .idle, .configuring, .failed:
            return false
        }
    }
}
