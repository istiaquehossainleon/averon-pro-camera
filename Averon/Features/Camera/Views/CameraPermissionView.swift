import SwiftUI
import UIKit

struct CameraPermissionView: View {
    @ObservedObject var viewModel: CameraPermissionViewModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 24)

            VStack(spacing: 16) {
                Image("AveronLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 92, height: 92)
                    .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 8)
                    .accessibilityHidden(true)

                VStack(spacing: 8) {
                    Text("Averon - Pro Camera")
                        .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.82)

                    Text("Shoot clean. Compose better. Edit later.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                        .multilineTextAlignment(.center)
                }
            }

            Spacer(minLength: 12)

            VStack(alignment: .leading, spacing: 18) {
                PermissionInfoRow(
                    systemImage: "viewfinder",
                    title: "Composition-first camera",
                    message: "Averon needs camera access to show a live preview and help you frame cleaner photos."
                )

                PermissionInfoRow(
                    systemImage: "lock.shield",
                    title: "Private by design",
                    message: "No ads, subscriptions, accounts, social features, or online tracking."
                )

                PermissionInfoRow(
                    systemImage: "iphone",
                    title: "Built for real devices",
                    message: "Camera previews and capture work best when tested on an iPhone, not only the simulator."
                )
            }
            .padding(20)
            .background(.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            Spacer(minLength: 12)

            VStack(spacing: 12) {
                PrimaryActionButton(
                    title: primaryButtonTitle,
                    isLoading: viewModel.isRequestingAccess,
                    isEnabled: isPrimaryButtonEnabled,
                    accessibilityHint: primaryButtonAccessibilityHint,
                    action: handlePrimaryAction
                )

                Text(footerMessage)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.64))
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .accessibilityElement(children: .contain)
    }
}

private extension CameraPermissionView {
    var primaryButtonTitle: String {
        switch viewModel.status {
        case .notDetermined:
            return "Allow Camera Access"
        case .denied:
            return "Open Settings"
        case .restricted:
            return "Camera Restricted"
        case .authorized:
            return "Camera Ready"
        case .unknown:
            return "Check Camera Access"
        }
    }

    var footerMessage: String {
        switch viewModel.status {
        case .notDetermined:
            return "iOS will ask for permission once. Averon cannot use the camera unless you allow it."
        case .denied:
            return "Camera access is currently denied. Open Settings, choose Averon, then enable Camera."
        case .restricted:
            return "Camera access is restricted by Screen Time, parental controls, or device management."
        case .authorized:
            return "Camera access is enabled."
        case .unknown:
            return "Averon found an unknown camera permission state. Try reopening the app."
        }
    }

    var isPrimaryButtonEnabled: Bool {
        switch viewModel.status {
        case .notDetermined, .denied, .unknown:
            return true
        case .restricted, .authorized:
            return false
        }
    }

    var primaryButtonAccessibilityHint: String {
        switch viewModel.status {
        case .notDetermined:
            return "Requests camera permission from iOS."
        case .denied:
            return "Opens the Settings app so you can enable camera access."
        case .unknown:
            return "Checks the current camera permission status again."
        case .restricted:
            return "Camera access is restricted and cannot be changed here."
        case .authorized:
            return "Camera access is already enabled."
        }
    }

    func handlePrimaryAction() {
        switch viewModel.status {
        case .notDetermined:
            Task {
                await viewModel.requestAccess()
            }
        case .denied:
            openAppSettings()
        case .unknown:
            viewModel.refreshStatus()
        case .restricted, .authorized:
            break
        }
    }

    func openAppSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(settingsURL)
    }
}

private struct PermissionInfoRow: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.yellow)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Not Determined") {
    CameraPermissionView(viewModel: CameraPermissionViewModel())
        .background(Color.black)
}
