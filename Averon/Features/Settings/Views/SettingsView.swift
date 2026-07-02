import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: CameraViewModel

    private var opacityPercentage: Int {
        Int((viewModel.compositionGuideSettings.opacity * 100).rounded())
    }

    private var selectedGuideName: String {
        viewModel.compositionGuideSettings.selectedGuide?.displayName ?? "Guides Off"
    }

    private var appVersionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    private var previewGuideSettings: CompositionGuideSettings {
        var settings = viewModel.compositionGuideSettings

        if settings.selectedGuide == nil {
            settings.selectedGuide = .ruleOfThirds
        }

        return settings
    }

    private var exposureBiasBinding: Binding<Double> {
        Binding(
            get: {
                Double(viewModel.selectedExposureBias)
            },
            set: { newValue in
                viewModel.selectExposureBias(Float(newValue))
            }
        )
    }

    private var compositionGuidesEnabledBinding: Binding<Bool> {
        Binding(
            get: {
                viewModel.compositionGuideSettings.isVisible
            },
            set: { isEnabled in
                if isEnabled != viewModel.compositionGuideSettings.isVisible {
                    viewModel.toggleCompositionGuides()
                }
            }
        )
    }

    private var horizonLevelEnabledBinding: Binding<Bool> {
        Binding(
            get: {
                viewModel.isHorizonLevelEnabled
            },
            set: { isEnabled in
                viewModel.isHorizonLevelEnabled = isEnabled
            }
        )
    }

    private var histogramEnabledBinding: Binding<Bool> {
        Binding(
            get: {
                viewModel.isHistogramEnabled
            },
            set: { isEnabled in
                viewModel.isHistogramEnabled = isEnabled
            }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    missionCard
                    captureCard
                    compositionCard
                    displayCard
                    formatSupportCard
                    aboutCard
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .accessibilityLabel("Close settings")
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private extension SettingsView {
    var missionCard: some View {
        SettingsCard {
            HStack(alignment: .center, spacing: 14) {
                brandLogo(size: 64)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Averon - Pro Camera")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)

                    Text("Shoot clean. Compose better. Edit later.")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.white.opacity(0.78))

                    Text("A free, offline-first camera for photographers who care about composition.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.64))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Averon - Pro Camera. Shoot clean. Compose better. Edit later. A free, offline-first camera for photographers who care about composition.")
        }
    }

    var captureCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 16) {
                SettingsSectionHeader(
                    title: "Capture",
                    subtitle: "Set the defaults Averon uses when the camera opens."
                )

                settingGroup(
                    title: "Default Format",
                    message: "HEIF is recommended. RAW and ProRAW fall back safely when unsupported."
                ) {
                    horizontalPreferenceRow {
                        ForEach(viewModel.formatOptions) { option in
                            preferenceButton(
                                title: option.displayName,
                                isSelected: viewModel.selectedFormat == option.format,
                                accessibilityLabel: "Default format \(option.accessibilityLabel)"
                            ) {
                                viewModel.selectFormat(option.format)
                            }
                        }
                    }
                }

                settingGroup(title: "Default Aspect Ratio") {
                    horizontalPreferenceRow {
                        ForEach(CameraAspectRatio.allCases) { aspectRatio in
                            preferenceButton(
                                title: aspectRatio.displayName,
                                isSelected: viewModel.selectedAspectRatio == aspectRatio,
                                accessibilityLabel: "Default aspect ratio \(aspectRatio.displayName)"
                            ) {
                                viewModel.selectAspectRatio(aspectRatio)
                            }
                        }
                    }
                }

                if viewModel.isLensSwitchingAvailable {
                    settingGroup(title: "Default Camera") {
                        horizontalPreferenceRow {
                            ForEach(viewModel.availableLenses) { lens in
                                preferenceButton(
                                    title: lens.displayName,
                                    isSelected: viewModel.selectedLens == lens,
                                    accessibilityLabel: "Default camera \(lens.accessibilityLabel)"
                                ) {
                                    viewModel.selectLens(lens)
                                }
                            }
                        }
                    }
                }

                settingGroup(title: "Default Timer") {
                    horizontalPreferenceRow {
                        ForEach(CameraTimerOption.allCases) { timerOption in
                            preferenceButton(
                                title: timerOption.displayName,
                                isSelected: viewModel.selectedTimerOption == timerOption,
                                accessibilityLabel: "Default timer \(timerOption.displayName)"
                            ) {
                                viewModel.selectTimerOption(timerOption)
                            }
                        }
                    }
                }

                settingGroup(title: "Default Flash") {
                    if viewModel.isFlashAvailable {
                        horizontalPreferenceRow {
                            ForEach(viewModel.supportedFlashModes) { flashMode in
                                preferenceButton(
                                    title: flashMode.displayName,
                                    isSelected: viewModel.selectedFlashMode == flashMode,
                                    accessibilityLabel: "Default flash \(flashMode.displayName)"
                                ) {
                                    viewModel.selectFlashMode(flashMode)
                                }
                            }
                        }
                    } else {
                        SettingsInfoRow(
                            systemImage: "bolt.slash",
                            title: "Flash Unavailable",
                            message: "This camera output does not report flash support, so Averon keeps flash off."
                        )
                    }
                }

                settingGroup(title: "Default White Balance") {
                    horizontalPreferenceRow {
                        ForEach(viewModel.supportedWhiteBalanceModes) { whiteBalanceMode in
                            preferenceButton(
                                title: whiteBalanceMode.displayName,
                                isSelected: viewModel.selectedWhiteBalanceMode == whiteBalanceMode,
                                accessibilityLabel: "Default white balance \(whiteBalanceMode.displayName)"
                            ) {
                                viewModel.selectWhiteBalanceMode(whiteBalanceMode)
                            }
                        }
                    }

                    if !viewModel.isManualWhiteBalanceAvailable {
                        SettingsInfoRow(
                            systemImage: "sun.max.trianglebadge.exclamationmark",
                            title: "Auto Only",
                            message: "The selected camera supports Auto white balance only."
                        )
                    }
                }

                settingGroup(title: "Exposure Compensation") {
                    HStack {
                        Text(viewModel.formattedExposureBias)
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(.yellow)

                        Spacer()

                        Button {
                            viewModel.resetExposureBias()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white)
                        .disabled(!viewModel.canChangeCameraControls)
                        .accessibilityLabel("Reset exposure compensation")
                    }

                    if viewModel.isExposureBiasAvailable {
                        Slider(
                            value: exposureBiasBinding,
                            in: Double(viewModel.exposureBiasRange.lowerBound)...Double(viewModel.exposureBiasRange.upperBound),
                            step: 0.3
                        )
                        .tint(.yellow)
                        .disabled(!viewModel.canChangeCameraControls)
                        .accessibilityLabel("Exposure compensation")
                        .accessibilityValue(viewModel.formattedExposureBias)
                    } else {
                        SettingsInfoRow(
                            systemImage: "plusminus.circle",
                            title: "Exposure Unavailable",
                            message: "The selected camera does not report an adjustable exposure bias range."
                        )
                    }
                }
            }
        }
    }

    var compositionCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 16) {
                SettingsSectionHeader(
                    title: "Composition",
                    subtitle: "Control the guides that help you frame cleaner photos."
                )

                Toggle(isOn: compositionGuidesEnabledBinding) {
                    SettingsInfoRow(
                        systemImage: "square.grid.3x3",
                        title: "Show Composition Guides",
                        message: "Turn overlays on or off without losing your selected guide."
                    )
                }
                .tint(.yellow)
                .accessibilityLabel("Show composition guides")

                settingGroup(
                    title: "Default Composition Guide",
                    message: "Choose the guide Averon restores when guides are visible."
                ) {
                    horizontalPreferenceRow {
                        ForEach(CompositionGuide.allCases) { guide in
                            preferenceButton(
                                title: guide.displayName,
                                isSelected: viewModel.compositionGuideSettings.selectedGuide == guide,
                                accessibilityLabel: "Default composition guide \(guide.displayName)"
                            ) {
                                viewModel.selectCompositionGuide(guide)
                            }
                        }
                    }
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.white.opacity(0.08))

                    CompositionGuideOverlayView(settings: previewGuideSettings)
                        .padding(10)
                }
                .frame(height: 110)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.12), lineWidth: 1)
                }
                .accessibilityHidden(true)

                settingGroup(title: "Guide Color") {
                    HStack(spacing: 10) {
                        ForEach(CompositionGuideColor.allCases) { color in
                            guideColorButton(color)
                        }
                    }
                }

                settingGroup(title: "Guide Opacity") {
                    HStack {
                        Text("\(opacityPercentage)%")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)

                        Spacer()

                        Button {
                            viewModel.resetGuideCustomization()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white)
                        .accessibilityLabel("Reset guide appearance")
                    }

                    Slider(
                        value: $viewModel.compositionGuideSettings.opacity,
                        in: 0.1...1.0,
                        step: 0.05
                    )
                    .tint(viewModel.compositionGuideSettings.color.previewColor)
                    .accessibilityLabel("Guide opacity")
                    .accessibilityValue("\(opacityPercentage) percent")
                }

                SettingsInfoRow(
                    systemImage: "clock.arrow.circlepath",
                    title: "Remember Last Guide",
                    message: "On automatically. Averon restores \(selectedGuideName) after restart."
                )
            }
        }
    }

    var displayCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 14) {
                SettingsSectionHeader(
                    title: "Display",
                    subtitle: "Keep the viewfinder readable without saving overlays into photos."
                )

                Toggle(isOn: histogramEnabledBinding) {
                    SettingsInfoRow(
                        systemImage: "chart.bar.xaxis",
                        title: "Show Histogram",
                        message: "Display a real-time luminance histogram over the preview. It is never saved into photos."
                    )
                }
                .tint(.yellow)
                .accessibilityLabel("Show histogram")

                Toggle(isOn: horizonLevelEnabledBinding) {
                    SettingsInfoRow(
                        systemImage: "gyroscope",
                        title: "Show Horizon Level",
                        message: "Use CoreMotion to show a minimal real-time level indicator."
                    )
                }
                .tint(.yellow)
                .accessibilityLabel("Show horizon level")
            }
        }
    }

    var formatSupportCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 14) {
                SettingsSectionHeader(
                    title: "Format Support",
                    subtitle: "Averon uses runtime feature detection and falls back safely when needed."
                )

                VStack(spacing: 10) {
                    ForEach(viewModel.formatOptions) { option in
                        formatSupportRow(option)
                    }
                }
            }
        }
    }

    var aboutCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    brandLogo(size: 44)

                    SettingsSectionHeader(
                        title: "About",
                        subtitle: "Averon stays simple, private, and photographer-focused."
                    )
                }

                SettingsDetailRow(label: "App Version", value: appVersionText)
                SettingsDetailRow(label: "Developer", value: "MD. ISTIAQUE HOSSAIN")
                SettingsDetailRow(label: "Organization", value: "Averon")
                SettingsDetailRow(label: "Privacy Policy", value: "No tracking. Add-only Photos access. Offline camera capture.")
                SettingsDetailRow(label: "Contact", value: "Available through the App Store support link.")
                SettingsDetailRow(label: "Acknowledgements", value: "Built with SwiftUI, AVFoundation, Photos, and CoreMotion.")

                HStack(spacing: 8) {
                    promiseChip("Free forever.")
                    promiseChip("No ads.")
                    promiseChip("No subscriptions.")
                }
                .padding(.top, 2)
                .accessibilityElement(children: .combine)
            }
        }
    }

    func settingGroup<Content: View>(
        title: String,
        message: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.72))

                if let message {
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.54))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            content()
        }
    }

    func horizontalPreferenceRow<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                content()
            }
            .padding(.horizontal, 1)
        }
        .accessibilityElement(children: .contain)
    }

    func guideColorButton(_ color: CompositionGuideColor) -> some View {
        let isSelected = viewModel.compositionGuideSettings.color == color

        return Button {
            viewModel.compositionGuideSettings.color = color
        } label: {
            HStack(spacing: 8) {
                Circle()
                    .fill(color.previewColor)
                    .frame(width: 14, height: 14)
                    .overlay {
                        Circle()
                            .stroke(.black.opacity(0.2), lineWidth: 1)
                    }

                Text(color.displayName)
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(isSelected ? .black : .white)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .background(isSelected ? color.previewColor : .white.opacity(0.1))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(color.displayName) guide color")
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    func promiseChip(_ title: String) -> some View {
        Text(title)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundStyle(.black)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.yellow)
            .clipShape(Capsule())
    }

    func brandLogo(size: CGFloat) -> some View {
        Image("AveronLogo")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.32), radius: 10, x: 0, y: 5)
            .accessibilityHidden(true)
    }

    func preferenceButton(
        title: String,
        isSelected: Bool,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(isSelected ? .black : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .padding(.horizontal, 14)
                .frame(minWidth: 74)
                .frame(minHeight: 44)
                .background(isSelected ? .white : .white.opacity(0.1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.canChangeCameraControls)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    func formatSupportRow(_ option: PhotoCaptureFormatAvailability) -> some View {
        let isSelected = option.format == viewModel.selectedFormat
        let statusText = option.statusLabel ?? "Available"

        return HStack(spacing: 12) {
            Image(systemName: formatSupportIcon(for: option, isSelected: isSelected))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(formatSupportColor(for: option, isSelected: isSelected))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(option.displayName)
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Text(isSelected ? "Selected • \(statusText)" : statusText)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
            }

            Spacer()
        }
        .padding(12)
        .background(isSelected ? .white.opacity(0.13) : .white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(option.accessibilityLabel)
        .accessibilityValue(isSelected ? "Selected, \(statusText)" : statusText)
    }

    func formatSupportIcon(
        for option: PhotoCaptureFormatAvailability,
        isSelected: Bool
    ) -> String {
        if isSelected {
            return "checkmark.circle.fill"
        }

        return option.isNativelySupported ? "checkmark.circle" : "arrow.right.circle"
    }

    func formatSupportColor(
        for option: PhotoCaptureFormatAvailability,
        isSelected: Bool
    ) -> Color {
        if isSelected {
            return .yellow
        }

        return option.isNativelySupported ? .green : .orange
    }
}

private struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(.white.opacity(0.1), lineWidth: 1)
            }
            .accessibilityElement(children: .contain)
    }
}

private struct SettingsSectionHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(.white)

            Text(subtitle)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.64))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct SettingsDetailRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.58))

            Text(value)
                .font(.footnote)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct SettingsInfoRow: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.yellow)
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Text(message)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private extension CompositionGuideColor {
    var previewColor: Color {
        switch self {
        case .white:
            return .white
        case .yellow:
            return .yellow
        }
    }
}

#Preview {
    SettingsView(viewModel: CameraViewModel())
}
