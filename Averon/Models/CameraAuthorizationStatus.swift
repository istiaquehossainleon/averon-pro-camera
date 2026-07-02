enum CameraAuthorizationStatus: Equatable {
    case notDetermined
    case restricted
    case denied
    case authorized
    case unknown

    var canUseCamera: Bool {
        self == .authorized
    }
}
