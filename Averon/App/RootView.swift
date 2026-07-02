import SwiftUI

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var cameraPermissionViewModel = CameraPermissionViewModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch cameraPermissionViewModel.status {
            case .authorized:
                CameraView()
            case .notDetermined, .denied, .restricted, .unknown:
                CameraPermissionView(viewModel: cameraPermissionViewModel)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            cameraPermissionViewModel.refreshStatus()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            cameraPermissionViewModel.refreshStatus()
        }
    }
}

#Preview {
    RootView()
}
