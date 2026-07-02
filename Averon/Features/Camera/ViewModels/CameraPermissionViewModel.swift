import Foundation

@MainActor
final class CameraPermissionViewModel: ObservableObject {
    @Published private(set) var status: CameraAuthorizationStatus
    @Published private(set) var isRequestingAccess = false

    private let cameraPermissionService: CameraPermissionService

    init(cameraPermissionService: CameraPermissionService = CameraPermissionService()) {
        self.cameraPermissionService = cameraPermissionService
        self.status = cameraPermissionService.currentStatus()
    }

    func refreshStatus() {
        status = cameraPermissionService.currentStatus()
    }

    func requestAccess() async {
        guard status == .notDetermined else {
            refreshStatus()
            return
        }

        isRequestingAccess = true
        status = await cameraPermissionService.requestAccess()
        isRequestingAccess = false
    }
}
