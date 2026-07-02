import SwiftUI
import UIKit

@main
struct AveronProCameraApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var brightnessManager = ScreenBrightnessManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .task {
                    brightnessManager.applyManagedBrightness()
                }
        }
        .onChange(of: scenePhase) { _, newPhase in
            brightnessManager.handleScenePhase(newPhase)
        }
    }
}

@MainActor
private final class ScreenBrightnessManager: ObservableObject {
    private let managedBrightness: CGFloat = 0.5
    private var originalBrightness: CGFloat?

    func handleScenePhase(_ scenePhase: ScenePhase) {
        switch scenePhase {
        case .active:
            applyManagedBrightness()
        case .inactive, .background:
            restoreOriginalBrightness()
        @unknown default:
            restoreOriginalBrightness()
        }
    }

    func applyManagedBrightness() {
        if originalBrightness == nil {
            originalBrightness = UIScreen.main.brightness
        }

        guard abs(UIScreen.main.brightness - managedBrightness) > 0.001 else {
            return
        }

        UIScreen.main.brightness = managedBrightness
    }

    func restoreOriginalBrightness() {
        guard let originalBrightness else {
            return
        }

        guard abs(UIScreen.main.brightness - originalBrightness) > 0.001 else {
            return
        }

        UIScreen.main.brightness = originalBrightness
    }
}
