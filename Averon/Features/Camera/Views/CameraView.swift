import SwiftUI
import UIKit

private enum CameraLayout {
    static let horizontalPadding: CGFloat = 18
    static let verticalPadding: CGFloat = 14
    static let compactVerticalPadding: CGFloat = 10
    static let rowSpacing: CGFloat = 10
    static let compactRowSpacing: CGFloat = 8
    static let controlSpacing: CGFloat = 8
    static let controlHeight: CGFloat = 34
    static let formatControlHeight: CGFloat = 42
    static let lensButtonWidth: CGFloat = 42
    static let topControlSize: CGFloat = 36
    static let shutterRowHeight: CGFloat = 82
    static let thumbnailSize: CGFloat = 56
    static let thumbnailCornerRadius: CGFloat = 14
    static let shutterOuterSize: CGFloat = 74
    static let shutterInnerSize: CGFloat = 56
    static let histogramTopInset: CGFloat = 74
    static let histogramSideInset: CGFloat = 14
    static let topControlBackgroundOpacity = 0.38
    static let controlBackgroundOpacity = 0.42
    static let panelBackgroundOpacity = 0.58
    static let landscapeHorizontalPadding: CGFloat = 16
    static let landscapeVerticalPadding: CGFloat = 10
    static let landscapeRowSpacing: CGFloat = 7
    static let landscapeControlSpacing: CGFloat = 6
    static let landscapeControlHeight: CGFloat = 30
    static let landscapeGuideHeight: CGFloat = 30
    static let landscapeFormatControlHeight: CGFloat = 38
    static let landscapeTopControlSize: CGFloat = 32
    static let landscapeThumbnailSize: CGFloat = 48
    static let landscapeThumbnailCornerRadius: CGFloat = 12
    static let landscapeShutterRowHeight: CGFloat = 68
    static let landscapeShutterOuterSize: CGFloat = 64
    static let landscapeShutterInnerSize: CGFloat = 48
    static let landscapeSideColumnWidth: CGFloat = 78
    static let landscapeSideColumnSpacing: CGFloat = 14
    static let landscapeLensButtonWidth: CGFloat = 50
    static let landscapeFormatGroupWidth: CGFloat = 198
    static let landscapeFormatControlWidth: CGFloat = 58
    static let landscapeQuickControlMinWidth: CGFloat = 56
}

private struct CameraPressScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var pressedScale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(!reduceMotion && configuration.isPressed ? pressedScale : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.16), value: configuration.isPressed)
    }
}

private struct ExpandedHitArea: ViewModifier {
    let inset: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(inset)
            .contentShape(Rectangle())
            .padding(-inset)
    }
}

private extension View {
    func expandedHitArea(_ inset: CGFloat = 5) -> some View {
        modifier(ExpandedHitArea(inset: inset))
    }
}

struct CameraView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var viewModel = CameraViewModel()
    @State private var isSettingsPresented = false
    @State private var isExposureControlPresented = false
    @State private var previewPhoto: CapturedPhoto?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            previewStage

            countdownOverlay

            cameraChrome
        }
        .task {
            viewModel.startPreview()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                viewModel.refreshPhotoLibraryAuthorization()
                viewModel.startPreview()
            case .inactive, .background:
                viewModel.stopPreview()
            @unknown default:
                viewModel.stopPreview()
            }
        }
        .onDisappear {
            viewModel.stopPreview()
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView(viewModel: viewModel)
        }
        .fullScreenCover(item: $previewPhoto) { photo in
            PhotoPreviewView(photo: photo) {
                previewPhoto = nil
            }
        }
    }
}

private extension CameraView {
    var chromeRowSpacing: CGFloat {
        verticalSizeClass == .compact ? CameraLayout.compactRowSpacing : CameraLayout.rowSpacing
    }

    var chromeVerticalPadding: CGFloat {
        verticalSizeClass == .compact ? CameraLayout.compactVerticalPadding : CameraLayout.verticalPadding
    }

    var previewStage: some View {
        GeometryReader { geometry in
            let landscape = isLandscape(size: geometry.size)
            let previewSize = landscape
                ? landscapePreviewSize(containedIn: geometry.size)
                : viewModel.selectedAspectRatio.previewSize(containedIn: geometry.size)

            ZStack {
                CameraPreviewRepresentable(session: viewModel.session)
                    .opacity(viewModel.previewState.isPreviewVisible ? 1 : 0)

                CompositionGuideOverlayView(settings: viewModel.compositionGuideSettings)

                HorizonLevelIndicatorView(state: viewModel.horizonLevelState)

                histogramOverlay
            }
            .frame(width: previewSize.width, height: previewSize.height)
            .clipped()
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .ignoresSafeArea()
    }

    var cameraChrome: some View {
        GeometryReader { geometry in
            Group {
                if isLandscape(size: geometry.size) {
                    landscapeCameraChrome
                } else {
                    portraitCameraChrome
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }

    var portraitCameraChrome: some View {
        VStack(spacing: 0) {
            topBar

            Spacer(minLength: chromeRowSpacing)

            previewStatusPanel

            bottomControls
        }
        .padding(.horizontal, CameraLayout.horizontalPadding)
        .padding(.top, chromeVerticalPadding)
        .padding(.bottom, chromeVerticalPadding)
    }

    var landscapeCameraChrome: some View {
        HStack(alignment: .top, spacing: CameraLayout.landscapeSideColumnSpacing) {
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    landscapeTopCluster

                    Spacer(minLength: CameraLayout.landscapeControlSpacing)
                }

                Spacer(minLength: 0)

                VStack(spacing: CameraLayout.landscapeRowSpacing) {
                    landscapeTransientPanels

                    landscapeBottomControls
                }
            }
            .frame(maxWidth: .infinity)

            landscapeRightControlColumn
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, CameraLayout.landscapeHorizontalPadding)
        .padding(.top, CameraLayout.landscapeVerticalPadding)
        .padding(.bottom, CameraLayout.landscapeVerticalPadding)
    }

    var landscapeTopCluster: some View {
        VStack(alignment: .leading, spacing: 6) {
            landscapeTopBar

            landscapeStatusPanel
                .padding(.leading, 8)
        }
        .frame(maxWidth: 350, alignment: .leading)
    }

    var landscapeTopBar: some View {
        HStack(alignment: .center, spacing: CameraLayout.landscapeControlSpacing) {
            Text("Averon - Pro Camera")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            landscapeTopFlashControl
            landscapeTopTimerControl
            landscapeSettingsButton
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.black.opacity(CameraLayout.panelBackgroundOpacity))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    @ViewBuilder
    var landscapeTopFlashControl: some View {
        if viewModel.isFlashAvailable {
            Menu {
                ForEach(viewModel.supportedFlashModes) { flashMode in
                    Button {
                        viewModel.selectFlashMode(flashMode)
                    } label: {
                        Label(
                            flashMode.displayName,
                            systemImage: viewModel.selectedFlashMode == flashMode ? "checkmark" : flashMode.systemImageName
                        )
                    }
                }
            } label: {
                chromeIcon(
                    systemName: viewModel.selectedFlashMode.systemImageName,
                    frameSize: CameraLayout.landscapeTopControlSize
                )
            }
            .disabled(!viewModel.canChangeCameraControls)
            .accessibilityLabel("Flash \(viewModel.selectedFlashMode.displayName)")
            .accessibilityHint("Opens flash mode options.")
            .expandedHitArea(6)
        }
    }

    var landscapeTopTimerControl: some View {
        Menu {
            ForEach(CameraTimerOption.allCases) { timerOption in
                Button {
                    viewModel.selectTimerOption(timerOption)
                } label: {
                    Label(
                        timerOption.displayName,
                        systemImage: viewModel.selectedTimerOption == timerOption ? "checkmark" : "timer"
                    )
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "timer")
                    .font(.system(size: 11, weight: .semibold))
                    .accessibilityHidden(true)

                Text(viewModel.selectedTimerOption.shortDisplayName)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .frame(height: CameraLayout.landscapeTopControlSize)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(Capsule())
        }
        .disabled(!viewModel.canChangeCameraControls)
        .accessibilityLabel("Camera timer \(viewModel.selectedTimerOption.displayName)")
        .accessibilityHint("Opens timer options.")
        .expandedHitArea(6)
    }

    var landscapeSettingsButton: some View {
        Button {
            isSettingsPresented = true
        } label: {
            chromeIcon(
                systemName: "slider.horizontal.3",
                size: 14,
                frameSize: CameraLayout.landscapeTopControlSize
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open settings")
        .accessibilityHint("Opens capture, composition, display, and about settings.")
        .expandedHitArea(6)
    }

    @ViewBuilder
    var landscapeStatusPanel: some View {
        switch viewModel.previewState {
        case .idle:
            EmptyView()
        case .configuring:
            landscapeStatusLabel("Starting Camera")
        case .running:
            landscapeStatusLabel(captureStatusMessage)
        case .failed(let message):
            landscapeStatusLabel(message)
        }
    }

    func landscapeStatusLabel(_ message: String) -> some View {
        Text(message)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundStyle(.white.opacity(0.82))
            .lineLimit(1)
            .minimumScaleFactor(0.68)
            .padding(.horizontal, 12)
            .frame(height: CameraLayout.landscapeControlHeight)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }

    var topBar: some View {
        HStack(alignment: .center, spacing: CameraLayout.controlSpacing) {
            Text("Averon - Pro Camera")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: CameraLayout.controlSpacing) {
                topFlashControl
                topTimerControl
                settingsButton
            }
        }
    }

    @ViewBuilder
    var topFlashControl: some View {
        if viewModel.isFlashAvailable {
            Menu {
                ForEach(viewModel.supportedFlashModes) { flashMode in
                    Button {
                        viewModel.selectFlashMode(flashMode)
                    } label: {
                        Label(
                            flashMode.displayName,
                            systemImage: viewModel.selectedFlashMode == flashMode ? "checkmark" : flashMode.systemImageName
                        )
                    }
                }
            } label: {
                chromeIcon(systemName: viewModel.selectedFlashMode.systemImageName)
            }
            .disabled(!viewModel.canChangeCameraControls)
            .accessibilityLabel("Flash \(viewModel.selectedFlashMode.displayName)")
            .accessibilityHint("Opens flash mode options.")
            .expandedHitArea()
        }
    }

    var topTimerControl: some View {
        Menu {
            ForEach(CameraTimerOption.allCases) { timerOption in
                Button {
                    viewModel.selectTimerOption(timerOption)
                } label: {
                    Label(
                        timerOption.displayName,
                        systemImage: viewModel.selectedTimerOption == timerOption ? "checkmark" : "timer"
                    )
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "timer")
                    .font(.system(size: 12, weight: .semibold))
                    .accessibilityHidden(true)

                Text(viewModel.selectedTimerOption.shortDisplayName)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 11)
            .frame(height: CameraLayout.topControlSize)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(Capsule())
        }
        .disabled(!viewModel.canChangeCameraControls)
        .accessibilityLabel("Camera timer \(viewModel.selectedTimerOption.displayName)")
        .accessibilityHint("Opens timer options.")
        .expandedHitArea()
    }

    var settingsButton: some View {
        Button {
            isSettingsPresented = true
        } label: {
            chromeIcon(systemName: "slider.horizontal.3", size: 15)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open settings")
        .accessibilityHint("Opens capture, composition, display, and about settings.")
        .expandedHitArea()
    }

    @ViewBuilder
    var previewStatusPanel: some View {
        switch viewModel.previewState {
        case .idle:
            EmptyView()
        case .configuring:
            CameraStatusCard(
                systemImage: "camera.aperture",
                title: "Starting Camera",
                message: "Preparing the live preview."
            ) {
                ProgressView()
                    .tint(.white)
            }
        case .running:
            captureStatusText
        case .failed(let message):
            CameraStatusCard(
                systemImage: "exclamationmark.triangle",
                title: "Camera Unavailable",
                message: message
            ) {
                EmptyView()
            }
        }
    }

    var captureStatusText: some View {
        Text(captureStatusMessage)
            .font(.footnote)
            .fontWeight(.medium)
            .foregroundStyle(.white.opacity(0.78))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, 14)
            .frame(height: CameraLayout.controlHeight)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(Capsule())
            .padding(.bottom, chromeRowSpacing)
    }

    var captureStatusMessage: String {
        if let countdownSecondsRemaining = viewModel.countdownSecondsRemaining {
            return "Timer • \(countdownSecondsRemaining)"
        }

        switch viewModel.saveState {
        case .requestingPermission:
            return "Allow Photos access to save this shot"
        case .saving:
            return "Saving to Photos…"
        case .saved(let format, let byteCount):
            return "Saved \(format.displayName) • \(formattedByteCount(byteCount))"
        case .failed(let message):
            return "Save failed • \(message)"
        case .idle:
            break
        }

        switch viewModel.captureState {
        case .idle:
            return "\(viewModel.selectedFormatAvailability.displayName) • \(viewModel.selectedAspectRatio.displayName) • \(viewModel.formattedExposureBias) • \(selectedGuideName)"
        case .capturing:
            return "Capturing…"
        case .captured(let format, let byteCount):
            return "Captured \(format.displayName) • \(formattedByteCount(byteCount))"
        case .failed(let message):
            return message
        }
    }

    var bottomControls: some View {
        VStack(spacing: chromeRowSpacing) {
            guideSelector

            photosPermissionBanner

            formatNoticeBanner

            exposureAdjustmentPanel

            captureOptionControls

            formatAndGuideControls

            bottomCaptureRow
        }
    }

    var bottomCaptureRow: some View {
        ZStack {
            shutterButton

            HStack(alignment: .center) {
                capturedThumbnail

                Spacer()

                lensSelector
            }
        }
        .frame(height: CameraLayout.shutterRowHeight)
    }

    var formatAndGuideControls: some View {
        HStack(alignment: .center, spacing: CameraLayout.controlSpacing) {
            formatSelector
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)

            guideAdjustmentControls
                .layoutPriority(2)
        }
    }

    var landscapeTransientPanels: some View {
        VStack(spacing: CameraLayout.landscapeRowSpacing) {
            photosPermissionBanner

            formatNoticeBanner

            landscapeExposureAdjustmentPanel
        }
        .frame(maxWidth: 620)
    }

    var landscapeBottomControls: some View {
        VStack(spacing: CameraLayout.landscapeRowSpacing) {
            landscapeGuideSelector

            landscapeControlStrip
        }
        .frame(maxWidth: .infinity)
    }

    var landscapeGuideSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: CameraLayout.landscapeControlSpacing) {
                ForEach(CompositionGuide.allCases) { guide in
                    Button {
                        viewModel.selectCompositionGuide(guide)
                    } label: {
                        Text(guide.displayName)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .foregroundStyle(isSelected(guide) ? .black : .white)
                            .padding(.horizontal, 11)
                            .frame(height: CameraLayout.landscapeGuideHeight)
                            .background(isSelected(guide) ? .white : .black.opacity(CameraLayout.controlBackgroundOpacity))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Composition guide \(guide.displayName)")
                    .accessibilityValue(isSelected(guide) ? "Selected" : "Not selected")
                    .accessibilityAddTraits(isSelected(guide) ? .isSelected : [])
                    .expandedHitArea(7)
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: CameraLayout.landscapeGuideHeight)
        .accessibilityElement(children: .contain)
    }

    var landscapeControlStrip: some View {
        ZStack {
            landscapeQuickControls

            HStack(alignment: .center, spacing: CameraLayout.landscapeControlSpacing) {
                landscapeFormatSelector
                    .frame(width: CameraLayout.landscapeFormatGroupWidth, alignment: .leading)

                Spacer(minLength: CameraLayout.landscapeControlSpacing)

                landscapeGuideAdjustmentControls
            }
        }
        .frame(maxWidth: .infinity)
    }

    var landscapeQuickControls: some View {
        HStack(spacing: CameraLayout.landscapeControlSpacing) {
            Button {
                viewModel.toggleCompositionGuides()
            } label: {
                landscapeQuickControlLabel(
                    title: "Grid",
                    systemImage: "square.grid.3x3",
                    isActive: viewModel.compositionGuideSettings.isVisible,
                    activeBackground: .white
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.compositionGuideSettings.isVisible ? "Turn composition guides off" : "Turn composition guides on")
            .accessibilityValue(viewModel.compositionGuideSettings.isVisible ? "On" : "Off")
            .accessibilityHint("Shows or hides composition overlays.")
            .expandedHitArea(7)

            Button {
                viewModel.toggleHorizonLevel()
            } label: {
                landscapeQuickControlLabel(
                    title: "Level",
                    systemImage: "gyroscope",
                    isActive: viewModel.isHorizonLevelEnabled,
                    activeBackground: .yellow
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.isHorizonLevelEnabled ? "Turn horizon level off" : "Turn horizon level on")
            .accessibilityValue(viewModel.isHorizonLevelEnabled ? "On" : "Off")
            .accessibilityHint("Shows or hides the horizon level indicator.")
            .expandedHitArea(7)

            Menu {
                ForEach(CameraAspectRatio.allCases) { aspectRatio in
                    Button {
                        viewModel.selectAspectRatio(aspectRatio)
                    } label: {
                        Label(
                            aspectRatio.displayName,
                            systemImage: viewModel.selectedAspectRatio == aspectRatio ? "checkmark" : "rectangle"
                        )
                    }
                }
            } label: {
                landscapeQuickControlLabel(
                    title: viewModel.selectedAspectRatio.displayName,
                    isActive: false,
                    activeBackground: .yellow
                )
            }
            .disabled(!viewModel.canChangeCameraControls)
            .accessibilityLabel("Aspect ratio \(viewModel.selectedAspectRatio.displayName)")
            .accessibilityHint("Opens aspect ratio options.")
            .expandedHitArea(7)

            Button {
                performAnimated(.easeInOut(duration: 0.18)) {
                    isExposureControlPresented.toggle()
                }
            } label: {
                landscapeQuickControlLabel(
                    title: viewModel.formattedExposureBias,
                    isActive: isExposureControlPresented,
                    activeBackground: .yellow
                )
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.isExposureBiasAvailable || !viewModel.canChangeCameraControls)
            .accessibilityLabel("Exposure compensation \(viewModel.formattedExposureBias)")
            .accessibilityHint(isExposureControlPresented ? "Hides the exposure slider." : "Shows the exposure slider.")
            .expandedHitArea(7)

            Menu {
                ForEach(viewModel.supportedWhiteBalanceModes) { whiteBalanceMode in
                    Button {
                        viewModel.selectWhiteBalanceMode(whiteBalanceMode)
                    } label: {
                        Label(
                            whiteBalanceMode.displayName,
                            systemImage: viewModel.selectedWhiteBalanceMode == whiteBalanceMode ? "checkmark" : "sun.max"
                        )
                    }
                }
            } label: {
                landscapeQuickControlLabel(
                    title: viewModel.formattedWhiteBalanceMode,
                    isActive: viewModel.selectedWhiteBalanceMode != .auto,
                    activeBackground: .yellow
                )
            }
            .disabled(!viewModel.canChangeCameraControls)
            .accessibilityLabel("White balance \(viewModel.selectedWhiteBalanceMode.displayName)")
            .accessibilityHint("Opens white balance options.")
            .expandedHitArea(7)
        }
    }

    func landscapeQuickControlLabel(
        title: String,
        systemImage: String? = nil,
        isActive: Bool,
        activeBackground: Color
    ) -> some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .accessibilityHidden(true)
            }

            Text(title)
                .font(.caption2)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(isActive ? .black : .white)
        .frame(minWidth: CameraLayout.landscapeQuickControlMinWidth)
        .frame(height: CameraLayout.landscapeControlHeight)
        .background(isActive ? activeBackground : .black.opacity(CameraLayout.controlBackgroundOpacity))
        .clipShape(Capsule())
    }

    var landscapeFormatSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: CameraLayout.landscapeControlSpacing) {
                ForEach(viewModel.formatOptions) { option in
                    Button {
                        viewModel.selectFormat(option.format)
                    } label: {
                        VStack(spacing: 1) {
                            Text(option.displayName)
                                .font(.caption2)
                                .fontWeight(.semibold)
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)

                            if let statusLabel = option.statusLabel {
                                Text(statusLabel)
                                    .font(.caption2)
                                    .fontWeight(.medium)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }
                        }
                        .foregroundStyle(viewModel.selectedFormat == option.format ? .black : .white)
                        .padding(.horizontal, 10)
                        .frame(width: CameraLayout.landscapeFormatControlWidth)
                        .frame(height: CameraLayout.landscapeFormatControlHeight)
                        .background(viewModel.selectedFormat == option.format ? .white : .black.opacity(CameraLayout.controlBackgroundOpacity))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.canChangeCameraControls)
                    .accessibilityLabel(option.accessibilityLabel)
                    .accessibilityValue(viewModel.selectedFormat == option.format ? "Selected" : "Not selected")
                    .accessibilityAddTraits(viewModel.selectedFormat == option.format ? .isSelected : [])
                    .expandedHitArea(3)
                }
            }
            .padding(.horizontal, 2)
        }
        .accessibilityElement(children: .contain)
    }

    var landscapeGuideAdjustmentControls: some View {
        let hasSelectedGuide = viewModel.compositionGuideSettings.selectedGuide != nil

        return HStack(spacing: CameraLayout.landscapeControlSpacing) {
            landscapeGuideActionButton(
                title: viewModel.compositionGuideSettings.rotation.displayName,
                systemImage: "rotate.right",
                isEnabled: hasSelectedGuide,
                action: viewModel.rotateCompositionGuide
            )

            landscapeGuideActionButton(
                title: "Flip",
                systemImage: "arrow.left.and.right",
                isEnabled: hasSelectedGuide,
                action: viewModel.flipCompositionGuideHorizontally
            )
        }
    }

    var landscapeRightControlColumn: some View {
        VStack(spacing: 0) {
            landscapeCapturedThumbnail

            Spacer(minLength: 12)

            landscapeShutterButton

            Spacer(minLength: 12)

            landscapeLensSelector
        }
        .frame(width: CameraLayout.landscapeSideColumnWidth)
        .frame(maxHeight: .infinity)
        .padding(.vertical, 8)
        .background(.black.opacity(0.32))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    @ViewBuilder
    var landscapeLensSelector: some View {
        if !viewModel.availableLenses.isEmpty {
            VStack(spacing: 6) {
                ForEach(viewModel.availableLenses) { lens in
                    Button {
                        viewModel.selectLens(lens)
                    } label: {
                        Text(lens.displayName)
                            .font(.caption2)
                            .fontWeight(.bold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)
                            .foregroundStyle(viewModel.selectedLens == lens ? .black : .white)
                            .frame(width: CameraLayout.landscapeLensButtonWidth, height: CameraLayout.landscapeControlHeight)
                            .background(viewModel.selectedLens == lens ? .yellow : .black.opacity(CameraLayout.controlBackgroundOpacity))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.canChangeCameraControls)
                    .accessibilityLabel(lens.accessibilityLabel)
                    .accessibilityValue(viewModel.selectedLens == lens ? "Selected" : "Not selected")
                    .accessibilityHint("Switches camera lens.")
                    .accessibilityAddTraits(viewModel.selectedLens == lens ? .isSelected : [])
                    .expandedHitArea(7)
                }
            }
            .padding(3)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(Capsule())
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: viewModel.selectedLens)
        }
    }

    @ViewBuilder
    var landscapeExposureAdjustmentPanel: some View {
        if isExposureControlPresented, viewModel.isExposureBiasAvailable {
            HStack(spacing: 10) {
                Text(viewModel.formattedExposureBias)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundStyle(.yellow)
                    .frame(width: 56, alignment: .leading)

                Slider(
                    value: exposureBiasBinding,
                    in: Double(viewModel.exposureBiasRange.lowerBound)...Double(viewModel.exposureBiasRange.upperBound),
                    step: 0.3
                )
                .tint(.yellow)
                .disabled(!viewModel.canChangeCameraControls)
                .accessibilityLabel("Exposure compensation")
                .accessibilityValue(viewModel.formattedExposureBias)

                Button {
                    viewModel.resetExposureBias()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(.white.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canChangeCameraControls)
                .accessibilityLabel("Reset exposure compensation")
                .expandedHitArea(8)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: 520)
            .background(.black.opacity(CameraLayout.panelBackgroundOpacity))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    var exposureBiasBinding: Binding<Double> {
        Binding(
            get: {
                Double(viewModel.selectedExposureBias)
            },
            set: { newValue in
                viewModel.selectExposureBias(Float(newValue))
            }
        )
    }

    @ViewBuilder
    var lensSelector: some View {
        if viewModel.isLensSwitchingAvailable {
            HStack(spacing: 4) {
                ForEach(viewModel.availableLenses) { lens in
                    Button {
                        viewModel.selectLens(lens)
                    } label: {
                        Text(lens.displayName)
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(viewModel.selectedLens == lens ? .black : .white)
                            .frame(width: CameraLayout.lensButtonWidth, height: CameraLayout.controlHeight)
                            .background(viewModel.selectedLens == lens ? .yellow : .black.opacity(CameraLayout.controlBackgroundOpacity))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.canChangeCameraControls)
                    .accessibilityLabel(lens.accessibilityLabel)
                    .accessibilityValue(viewModel.selectedLens == lens ? "Selected" : "Not selected")
                    .accessibilityHint("Switches camera lens.")
                    .accessibilityAddTraits(viewModel.selectedLens == lens ? .isSelected : [])
                    .expandedHitArea()
                }
            }
            .padding(4)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(Capsule())
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: viewModel.selectedLens)
        }
    }

    @ViewBuilder
    var exposureAdjustmentPanel: some View {
        if isExposureControlPresented, viewModel.isExposureBiasAvailable {
            HStack(spacing: 12) {
                Text(viewModel.formattedExposureBias)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.yellow)
                    .frame(width: 62, alignment: .leading)

                Slider(
                    value: exposureBiasBinding,
                    in: Double(viewModel.exposureBiasRange.lowerBound)...Double(viewModel.exposureBiasRange.upperBound),
                    step: 0.3
                )
                .tint(.yellow)
                .disabled(!viewModel.canChangeCameraControls)
                .accessibilityLabel("Exposure compensation")
                .accessibilityValue(viewModel.formattedExposureBias)

                Button {
                    viewModel.resetExposureBias()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(.white.opacity(0.12))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canChangeCameraControls)
                .accessibilityLabel("Reset exposure compensation")
                .expandedHitArea(7)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.black.opacity(CameraLayout.panelBackgroundOpacity))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    var captureOptionControls: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: CameraLayout.controlSpacing) {
                Button {
                    viewModel.toggleCompositionGuides()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "square.grid.3x3")
                            .font(.system(size: 12, weight: .semibold))
                            .accessibilityHidden(true)

                        Text(viewModel.compositionGuideSettings.isVisible ? "Grid" : "Grid Off")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                    }
                    .foregroundStyle(viewModel.compositionGuideSettings.isVisible ? .black : .white)
                    .padding(.horizontal, 12)
                    .frame(height: CameraLayout.controlHeight)
                    .background(viewModel.compositionGuideSettings.isVisible ? .white : .black.opacity(CameraLayout.controlBackgroundOpacity))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.compositionGuideSettings.isVisible ? "Turn composition guides off" : "Turn composition guides on")
                .accessibilityValue(viewModel.compositionGuideSettings.isVisible ? "On" : "Off")
                .accessibilityHint("Shows or hides composition overlays.")
                .expandedHitArea()

                Button {
                    viewModel.toggleHorizonLevel()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "gyroscope")
                            .font(.system(size: 12, weight: .semibold))
                            .accessibilityHidden(true)

                        Text(viewModel.isHorizonLevelEnabled ? "Level" : "Level Off")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                    }
                    .foregroundStyle(viewModel.isHorizonLevelEnabled ? .black : .white)
                    .padding(.horizontal, 12)
                    .frame(height: CameraLayout.controlHeight)
                    .background(viewModel.isHorizonLevelEnabled ? .yellow : .black.opacity(CameraLayout.controlBackgroundOpacity))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(viewModel.isHorizonLevelEnabled ? "Turn horizon level off" : "Turn horizon level on")
                .accessibilityValue(viewModel.isHorizonLevelEnabled ? "On" : "Off")
                .accessibilityHint("Shows or hides the horizon level indicator.")
                .expandedHitArea()

                Menu {
                    ForEach(CameraAspectRatio.allCases) { aspectRatio in
                        Button {
                            viewModel.selectAspectRatio(aspectRatio)
                        } label: {
                            Label(
                                aspectRatio.displayName,
                                systemImage: viewModel.selectedAspectRatio == aspectRatio ? "checkmark" : "rectangle"
                            )
                        }
                    }
                } label: {
                    Text(viewModel.selectedAspectRatio.displayName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: CameraLayout.controlHeight)
                        .background(.black.opacity(CameraLayout.controlBackgroundOpacity))
                        .clipShape(Capsule())
                }
                .disabled(!viewModel.canChangeCameraControls)
                .accessibilityLabel("Aspect ratio \(viewModel.selectedAspectRatio.displayName)")
                .accessibilityHint("Opens aspect ratio options.")
                .expandedHitArea()

                if viewModel.isExposureBiasAvailable {
                    Button {
                        performAnimated(.easeInOut(duration: 0.18)) {
                            isExposureControlPresented.toggle()
                        }
                    } label: {
                        Text(viewModel.formattedExposureBias)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                            .foregroundStyle(isExposureControlPresented ? .black : .white)
                            .padding(.horizontal, 12)
                            .frame(height: CameraLayout.controlHeight)
                            .background(isExposureControlPresented ? .yellow : .black.opacity(CameraLayout.controlBackgroundOpacity))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.canChangeCameraControls)
                    .accessibilityLabel("Exposure compensation \(viewModel.formattedExposureBias)")
                    .accessibilityHint(isExposureControlPresented ? "Hides the exposure slider." : "Shows the exposure slider.")
                    .expandedHitArea()
                }

                Menu {
                    ForEach(viewModel.supportedWhiteBalanceModes) { whiteBalanceMode in
                        Button {
                            viewModel.selectWhiteBalanceMode(whiteBalanceMode)
                        } label: {
                            Label(
                                whiteBalanceMode.displayName,
                                systemImage: viewModel.selectedWhiteBalanceMode == whiteBalanceMode ? "checkmark" : "sun.max"
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "sun.max")
                            .font(.system(size: 12, weight: .semibold))
                            .accessibilityHidden(true)

                        Text(viewModel.formattedWhiteBalanceMode)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                    }
                    .foregroundStyle(viewModel.selectedWhiteBalanceMode == .auto ? .white : .black)
                    .padding(.horizontal, 12)
                    .frame(height: CameraLayout.controlHeight)
                    .background(viewModel.selectedWhiteBalanceMode == .auto ? .black.opacity(CameraLayout.controlBackgroundOpacity) : .yellow)
                    .clipShape(Capsule())
                }
                .disabled(!viewModel.canChangeCameraControls)
                .accessibilityLabel("White balance \(viewModel.selectedWhiteBalanceMode.displayName)")
                .accessibilityHint("Opens white balance options.")
                .expandedHitArea()
            }
            .padding(.horizontal, 2)
        }
        .accessibilityElement(children: .contain)
    }

    var guideSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: CameraLayout.controlSpacing) {
                ForEach(CompositionGuide.allCases) { guide in
                    Button {
                        viewModel.selectCompositionGuide(guide)
                    } label: {
                        Text(guide.displayName)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                            .foregroundStyle(isSelected(guide) ? .black : .white)
                            .padding(.horizontal, 13)
                            .frame(height: CameraLayout.controlHeight)
                            .background(isSelected(guide) ? .white : .black.opacity(CameraLayout.controlBackgroundOpacity))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Composition guide \(guide.displayName)")
                    .accessibilityValue(isSelected(guide) ? "Selected" : "Not selected")
                    .accessibilityAddTraits(isSelected(guide) ? .isSelected : [])
                    .expandedHitArea()
                }
            }
            .padding(.horizontal, 2)
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    var guideAdjustmentControls: some View {
        if viewModel.compositionGuideSettings.selectedGuide != nil {
            HStack(spacing: CameraLayout.controlSpacing) {
                guideActionButton(
                    title: viewModel.compositionGuideSettings.rotation.displayName,
                    systemImage: "rotate.right",
                    action: viewModel.rotateCompositionGuide
                )

                guideActionButton(
                    title: "Flip",
                    systemImage: "arrow.left.and.right",
                    action: viewModel.flipCompositionGuideHorizontally
                )
            }
        }
    }

    var selectedGuideName: String {
        viewModel.compositionGuideSettings.selectedGuide?.displayName ?? "Guides Off"
    }

    func isSelected(_ guide: CompositionGuide) -> Bool {
        viewModel.compositionGuideSettings.selectedGuide == guide
    }

    @ViewBuilder
    var photosPermissionBanner: some View {
        if viewModel.photoLibraryStatus.needsSettingsAction {
            Button {
                openAppSettings()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.system(size: 15, weight: .semibold))
                        .accessibilityHidden(true)

                    Text("Photos access is off. Open Settings to save.")
                        .font(.caption)
                        .fontWeight(.medium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: CameraLayout.controlHeight)
                .background(.black.opacity(0.5))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Photos settings")
            .accessibilityHint("Opens the Settings app so Averon can save photos.")
            .expandedHitArea()
        }
    }

    @ViewBuilder
    var formatNoticeBanner: some View {
        if let formatNotice = viewModel.formatNotice {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.yellow)
                    .accessibilityHidden(true)

                Text(formatNotice)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.black.opacity(CameraLayout.panelBackgroundOpacity))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Notice. \(formatNotice)")
        }
    }

    var formatSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.formatOptions) { option in
                    Button {
                        viewModel.selectFormat(option.format)
                    } label: {
                        VStack(spacing: 2) {
                            Text(option.displayName)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .lineLimit(1)

                            if let statusLabel = option.statusLabel {
                                Text(statusLabel)
                                    .font(.caption2)
                                    .fontWeight(.medium)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                            }
                        }
                        .foregroundStyle(viewModel.selectedFormat == option.format ? .black : .white)
                        .padding(.horizontal, 14)
                        .frame(height: CameraLayout.formatControlHeight)
                        .background(viewModel.selectedFormat == option.format ? .white : .black.opacity(CameraLayout.controlBackgroundOpacity))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.canChangeCameraControls)
                    .accessibilityLabel(option.accessibilityLabel)
                    .accessibilityValue(viewModel.selectedFormat == option.format ? "Selected" : "Not selected")
                    .accessibilityAddTraits(viewModel.selectedFormat == option.format ? .isSelected : [])
                    .expandedHitArea(2)
                }
            }
            .padding(.horizontal, 2)
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    var capturedThumbnail: some View {
        if let lastCapturedPhoto = viewModel.lastCapturedPhoto {
            Button {
                previewPhoto = lastCapturedPhoto
            } label: {
                capturedThumbnailContent
            }
            .buttonStyle(CameraPressScaleButtonStyle())
            .accessibilityLabel("Open last captured photo")
            .accessibilityHint("Opens the most recent Averon photo preview.")
        } else {
            capturedThumbnailContent
        }
        }

    var capturedThumbnailContent: some View {
        Group {
            if let image = viewModel.lastCapturedThumbnail {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let lastCapturedPhoto = viewModel.lastCapturedPhoto {
                Text(lastCapturedPhoto.format.isRawFormat ? "DNG" : lastCapturedPhoto.format.displayName)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.white.opacity(0.8))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: CameraLayout.thumbnailSize, height: CameraLayout.thumbnailSize)
        .background(.black.opacity(CameraLayout.controlBackgroundOpacity))
        .clipShape(RoundedRectangle(cornerRadius: CameraLayout.thumbnailCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: CameraLayout.thumbnailCornerRadius, style: .continuous)
                .stroke(.white.opacity(0.22), lineWidth: 1)
        }
        .contentTransition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: viewModel.lastCapturedPhoto?.id)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: viewModel.lastCapturedThumbnail == nil)
        .accessibilityLabel("Last captured photo preview")
    }

    @ViewBuilder
    var landscapeCapturedThumbnail: some View {
        if let lastCapturedPhoto = viewModel.lastCapturedPhoto {
            Button {
                previewPhoto = lastCapturedPhoto
            } label: {
                landscapeCapturedThumbnailContent
            }
            .buttonStyle(CameraPressScaleButtonStyle())
            .accessibilityLabel("Open last captured photo")
            .accessibilityHint("Opens the most recent Averon photo preview.")
        } else {
            landscapeCapturedThumbnailContent
        }
    }

    var landscapeCapturedThumbnailContent: some View {
        Group {
            if let image = viewModel.lastCapturedThumbnail {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let lastCapturedPhoto = viewModel.lastCapturedPhoto {
                Text(lastCapturedPhoto.format.isRawFormat ? "DNG" : lastCapturedPhoto.format.displayName)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundStyle(.white.opacity(0.8))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: CameraLayout.landscapeThumbnailSize, height: CameraLayout.landscapeThumbnailSize)
        .background(.black.opacity(CameraLayout.controlBackgroundOpacity))
        .clipShape(RoundedRectangle(cornerRadius: CameraLayout.landscapeThumbnailCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: CameraLayout.landscapeThumbnailCornerRadius, style: .continuous)
                .stroke(.white.opacity(0.22), lineWidth: 1)
        }
        .contentTransition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: viewModel.lastCapturedPhoto?.id)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: viewModel.lastCapturedThumbnail == nil)
        .accessibilityLabel("Last captured photo preview")
    }

    var shutterButton: some View {
        Button {
            viewModel.capturePhoto()
        } label: {
            ZStack {
                Circle()
                    .stroke(.white, lineWidth: 4)
                    .frame(width: CameraLayout.shutterOuterSize, height: CameraLayout.shutterOuterSize)

                Circle()
                    .fill(viewModel.captureState.isCapturing ? .white.opacity(0.45) : .white)
                    .frame(width: CameraLayout.shutterInnerSize, height: CameraLayout.shutterInnerSize)
            }
        }
        .buttonStyle(CameraPressScaleButtonStyle(pressedScale: 0.94))
        .disabled(!viewModel.canCapture)
        .opacity(viewModel.canCapture ? 1 : 0.55)
        .accessibilityLabel("Capture photo")
        .accessibilityHint("Takes a photo using the current Averon camera settings.")
    }

    var landscapeShutterButton: some View {
        Button {
            viewModel.capturePhoto()
        } label: {
            ZStack {
                Circle()
                    .stroke(.white, lineWidth: 4)
                    .frame(width: CameraLayout.landscapeShutterOuterSize, height: CameraLayout.landscapeShutterOuterSize)

                Circle()
                    .fill(viewModel.captureState.isCapturing ? .white.opacity(0.45) : .white)
                    .frame(width: CameraLayout.landscapeShutterInnerSize, height: CameraLayout.landscapeShutterInnerSize)
            }
        }
        .buttonStyle(CameraPressScaleButtonStyle(pressedScale: 0.94))
        .disabled(!viewModel.canCapture)
        .opacity(viewModel.canCapture ? 1 : 0.55)
        .accessibilityLabel("Capture photo")
        .accessibilityHint("Takes a photo using the current Averon camera settings.")
    }

    @ViewBuilder
    var histogramOverlay: some View {
        if viewModel.isHistogramEnabled,
           !viewModel.luminanceHistogram.isEmpty {
            VStack {
                HStack {
                    Spacer()

                    HistogramView(histogram: viewModel.luminanceHistogram)
                        .padding(.top, CameraLayout.histogramTopInset)
                        .padding(.trailing, CameraLayout.histogramSideInset)
                }

                Spacer()
            }
            .transition(.opacity)
            .accessibilityHidden(false)
        }
    }

    @ViewBuilder
    var countdownOverlay: some View {
        if let countdownSecondsRemaining = viewModel.countdownSecondsRemaining {
            Text("\(countdownSecondsRemaining)")
                .font(.system(size: 82, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.55), radius: 18, x: 0, y: 6)
                .frame(width: 132, height: 132)
                .background(.black.opacity(0.28))
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                }
                .accessibilityLabel("Timer countdown \(countdownSecondsRemaining)")
                .transition(reduceMotion ? .opacity : .scale(scale: 0.92).combined(with: .opacity))
                .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: countdownSecondsRemaining)
        }
    }

    func formattedByteCount(_ byteCount: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file)
    }

    func isLandscape(size: CGSize) -> Bool {
        size.width > size.height
    }

    func landscapePreviewSize(containedIn containerSize: CGSize) -> CGSize {
        let portraitPreviewSize = viewModel.selectedAspectRatio.portraitPreviewSize
        let targetRatio = portraitPreviewSize.height / portraitPreviewSize.width
        let containerRatio = containerSize.width / containerSize.height

        if containerRatio > targetRatio {
            let height = containerSize.height
            return CGSize(width: height * targetRatio, height: height)
        }

        let width = containerSize.width
        return CGSize(width: width, height: width / targetRatio)
    }

    func guideActionButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .accessibilityHidden(true)

                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: CameraLayout.controlHeight)
            .background(.black.opacity(CameraLayout.controlBackgroundOpacity))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title == "Flip" ? "Flip composition guide" : "Rotate composition guide")
        .accessibilityValue(title == "Flip" ? "" : title)
        .accessibilityHint(title == "Flip" ? "Flips the active guide horizontally." : "Rotates the active guide.")
        .expandedHitArea()
    }

    func landscapeGuideActionButton(
        title: String,
        systemImage: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .accessibilityHidden(true)

                Text(title)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .frame(height: CameraLayout.landscapeControlHeight)
            .background(.black.opacity(CameraLayout.controlBackgroundOpacity))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.55)
        .accessibilityLabel(title == "Flip" ? "Flip composition guide" : "Rotate composition guide")
        .accessibilityValue(title == "Flip" ? "" : title)
        .accessibilityHint(title == "Flip" ? "Flips the active guide horizontally." : "Rotates the active guide.")
        .expandedHitArea(7)
    }

    func chromeIcon(
        systemName: String,
        size: CGFloat = 14,
        frameSize: CGFloat = CameraLayout.topControlSize
    ) -> some View {
        Image(systemName: systemName)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: frameSize, height: frameSize)
            .background(.black.opacity(CameraLayout.topControlBackgroundOpacity))
            .clipShape(Circle())
    }

    func performAnimated(_ animation: Animation, changes: () -> Void) {
        if reduceMotion {
            changes()
        } else {
            withAnimation(animation, changes)
        }
    }

    func openAppSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(settingsURL)
    }
}

private struct CameraStatusCard<Accessory: View>: View {
    let systemImage: String
    let title: String
    let message: String
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(.white)
                .accessibilityHidden(true)

            VStack(spacing: 5) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }

            accessory()
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

#Preview {
    CameraView()
}
