enum PhotoLibrarySaveState: Equatable {
    case idle
    case requestingPermission
    case saving
    case saved(format: PhotoCaptureFormat, byteCount: Int)
    case failed(message: String)

    var isWorking: Bool {
        switch self {
        case .requestingPermission, .saving:
            return true
        case .idle, .saved, .failed:
            return false
        }
    }
}
