import AVFoundation
import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

@MainActor
final class CameraViewModel: ObservableObject {
    @Published private(set) var previewState: CameraPreviewState = .idle
    @Published private(set) var formatOptions: [PhotoCaptureFormatAvailability] = []
    @Published private(set) var supportedFlashModes: [CameraFlashMode] = []
    @Published private(set) var availableLenses: [CameraLens] = []
    @Published private(set) var supportedWhiteBalanceModes: [WhiteBalanceMode] = [.auto]
    @Published private(set) var exposureBiasRange: ClosedRange<Float> = -2.0...2.0
    @Published private(set) var captureState: PhotoCaptureState = .idle
    @Published private(set) var saveState: PhotoLibrarySaveState = .idle
    @Published private(set) var photoLibraryStatus: PhotoLibraryAuthorizationStatus
    @Published private(set) var lastCapturedPhoto: CapturedPhoto?
    @Published private(set) var formatNotice: String?
    @Published private(set) var countdownSecondsRemaining: Int?
    @Published private(set) var isSwitchingLens = false
    @Published private(set) var horizonLevelState: HorizonLevelState = .unavailable
    @Published private(set) var luminanceHistogram: LuminanceHistogram = .empty
    @Published private(set) var lastCapturedThumbnail: UIImage?
    @Published var compositionGuideSettings: CompositionGuideSettings {
        didSet {
            Self.saveGuideCustomization(compositionGuideSettings)
        }
    }
    @Published var selectedFormat: PhotoCaptureFormat = .heif {
        didSet {
            Self.saveFormat(selectedFormat)
        }
    }
    @Published var selectedFlashMode: CameraFlashMode {
        didSet {
            Self.saveFlashMode(selectedFlashMode)
        }
    }
    @Published var selectedTimerOption: CameraTimerOption {
        didSet {
            Self.saveTimerOption(selectedTimerOption)
        }
    }
    @Published var selectedLens: CameraLens {
        didSet {
            Self.saveLens(selectedLens)
        }
    }
    @Published var selectedAspectRatio: CameraAspectRatio {
        didSet {
            Self.saveAspectRatio(selectedAspectRatio)
        }
    }
    @Published var selectedExposureBias: Float {
        didSet {
            Self.saveExposureBias(selectedExposureBias)
        }
    }
    @Published var selectedWhiteBalanceMode: WhiteBalanceMode {
        didSet {
            Self.saveWhiteBalanceMode(selectedWhiteBalanceMode)
        }
    }
    @Published var isHorizonLevelEnabled: Bool {
        didSet {
            Self.saveHorizonLevelEnabled(isHorizonLevelEnabled)
            updateHorizonLevelUpdatesForCurrentState()
        }
    }
    @Published var isHistogramEnabled: Bool {
        didSet {
            Self.saveHistogramEnabled(isHistogramEnabled)
            updateHistogramUpdatesForCurrentState()
        }
    }

    private let cameraSessionService: CameraSessionService
    private let photoLibraryService: PhotoLibraryService
    private let motionService: MotionService
    private let hapticFeedbackService: HapticFeedbackService
    private var formatNoticeDismissalTask: Task<Void, Never>?
    private var countdownTask: Task<Void, Never>?
    private var exposureBiasTask: Task<Void, Never>?
    private var horizonLevelTask: Task<Void, Never>?
    private var whiteBalanceTask: Task<Void, Never>?
    private var histogramTask: Task<Void, Never>?
    private var thumbnailTask: Task<Void, Never>?
    private var wasHorizonLevel = false
    private var lastLevelHapticDate: Date?

    var session: AVCaptureSession {
        cameraSessionService.session
    }

    var selectedFormatAvailability: PhotoCaptureFormatAvailability {
        if let selectedOption = formatOptions.first(where: { $0.format == selectedFormat }) {
            return selectedOption
        }

        return PhotoCaptureFormatAvailability(
            format: selectedFormat,
            resolvedCaptureFormat: selectedFormat,
            supportState: .supported
        )
    }

    var isFlashAvailable: Bool {
        supportedFlashModes.contains(.auto) || supportedFlashModes.contains(.on)
    }

    var isLensSwitchingAvailable: Bool {
        availableLenses.count > 1
    }

    var isExposureBiasAvailable: Bool {
        exposureBiasRange.lowerBound < exposureBiasRange.upperBound
    }

    var isManualWhiteBalanceAvailable: Bool {
        supportedWhiteBalanceModes.contains { $0 != .auto }
    }

    var formattedExposureBias: String {
        if abs(selectedExposureBias) < 0.05 {
            return "EV 0.0"
        }

        return String(format: "EV %+.1f", selectedExposureBias)
    }

    var formattedWhiteBalanceMode: String {
        "WB \(selectedWhiteBalanceMode.shortDisplayName)"
    }

    var canChangeCameraControls: Bool {
        !captureState.isCapturing
            && !saveState.isWorking
            && countdownSecondsRemaining == nil
            && !isSwitchingLens
    }

    init(
        cameraSessionService: CameraSessionService = CameraSessionService(),
        photoLibraryService: PhotoLibraryService = PhotoLibraryService(),
        motionService: MotionService = MotionService(),
        hapticFeedbackService: HapticFeedbackService = HapticFeedbackService()
    ) {
        self.cameraSessionService = cameraSessionService
        self.photoLibraryService = photoLibraryService
        self.motionService = motionService
        self.hapticFeedbackService = hapticFeedbackService
        self.photoLibraryStatus = photoLibraryService.currentAuthorizationStatus()
        self.compositionGuideSettings = Self.loadGuideCustomization()
        self.selectedFormat = Self.loadFormat()
        self.selectedFlashMode = Self.loadFlashMode()
        self.selectedTimerOption = Self.loadTimerOption()
        self.selectedLens = Self.loadLens()
        self.selectedAspectRatio = Self.loadAspectRatio()
        self.selectedExposureBias = Self.loadExposureBias()
        self.selectedWhiteBalanceMode = Self.loadWhiteBalanceMode()
        self.isHorizonLevelEnabled = Self.loadHorizonLevelEnabled()
        self.isHistogramEnabled = Self.loadHistogramEnabled()
        hapticFeedbackService.prepare()
    }

    func startPreview() {
        guard previewState != .configuring, previewState != .running else { return }

        previewState = .configuring

        Task {
            do {
                try await cameraSessionService.configureIfNeeded()
                await refreshCameraLenses()
                try await restoreSelectedLensIfAvailable()
                await refreshExposureBiasRange()
                await applyExposureBias(selectedExposureBias, shouldPersist: false)
                await refreshWhiteBalanceModes()
                await applyWhiteBalanceMode(selectedWhiteBalanceMode, shouldPersist: false)
                await refreshFormatOptions()
                await refreshFlashModes()
                refreshPhotoLibraryAuthorization()
                await cameraSessionService.start()
                previewState = .running
                updateHorizonLevelUpdatesForCurrentState()
                updateHistogramUpdatesForCurrentState()
            } catch {
                previewState = .failed(message: error.localizedDescription)
            }
        }
    }

    func stopPreview() {
        cancelCountdown()
        exposureBiasTask?.cancel()
        whiteBalanceTask?.cancel()
        stopHorizonLevelUpdates()
        stopHistogramUpdates()
        cameraSessionService.stop()
        previewState = .idle
    }

    func refreshPhotoLibraryAuthorization() {
        photoLibraryStatus = photoLibraryService.currentAuthorizationStatus()
    }

    func selectFormat(_ format: PhotoCaptureFormat) {
        guard formatOptions.contains(where: { $0.format == format }),
              canChangeCameraControls else {
            return
        }

        let didChangeFormat = selectedFormat != format
        selectedFormat = format
        formatNotice = nil
        if didChangeFormat {
            hapticFeedbackService.playSelectionChanged()
        }
    }

    func cycleFlashMode() {
        guard isFlashAvailable,
              canChangeCameraControls else {
            return
        }

        let flashModes = orderedSupportedFlashModes(supportedFlashModes)
        guard !flashModes.isEmpty else { return }

        guard let currentIndex = flashModes.firstIndex(of: selectedFlashMode) else {
            selectedFlashMode = flashModes[0]
            hapticFeedbackService.playSelectionChanged()
            return
        }

        let nextIndex = flashModes.index(after: currentIndex)
        selectedFlashMode = nextIndex == flashModes.endIndex ? flashModes[0] : flashModes[nextIndex]
        hapticFeedbackService.playSelectionChanged()
    }

    func selectFlashMode(_ flashMode: CameraFlashMode) {
        guard supportedFlashModes.contains(flashMode),
              selectedFlashMode != flashMode,
              canChangeCameraControls else {
            return
        }

        selectedFlashMode = flashMode
        hapticFeedbackService.playSelectionChanged()
    }

    func selectTimerOption(_ timerOption: CameraTimerOption) {
        guard selectedTimerOption != timerOption,
              canChangeCameraControls else { return }

        selectedTimerOption = timerOption
        hapticFeedbackService.playSelectionChanged()
    }

    func selectLens(_ lens: CameraLens) {
        guard availableLenses.contains(lens),
              selectedLens != lens,
              canChangeCameraControls else {
            return
        }

        isSwitchingLens = true

        Task {
            do {
                try await cameraSessionService.selectCameraLens(
                    lens,
                    exposureBias: selectedExposureBias
                )
                selectedLens = lens
                hapticFeedbackService.playSelectionChanged()
                await refreshExposureBiasRange()
                await refreshWhiteBalanceModes()
                await applyWhiteBalanceMode(selectedWhiteBalanceMode, shouldPersist: false)
                await refreshFormatOptions()
                await refreshFlashModes()
            } catch {
                showFormatNotice(error.localizedDescription)
            }

            isSwitchingLens = false
        }
    }

    func selectAspectRatio(_ aspectRatio: CameraAspectRatio) {
        guard selectedAspectRatio != aspectRatio,
              canChangeCameraControls else {
            return
        }

        selectedAspectRatio = aspectRatio
        hapticFeedbackService.playSelectionChanged()

        Task {
            await refreshFormatOptions()
        }
    }

    func selectExposureBias(_ exposureBias: Float) {
        guard canChangeCameraControls else {
            return
        }

        let roundedExposureBias = Self.roundedExposureBias(
            exposureBias,
            in: exposureBiasRange
        )

        guard abs(selectedExposureBias - roundedExposureBias) >= 0.01 else {
            return
        }

        selectedExposureBias = roundedExposureBias

        exposureBiasTask?.cancel()
        exposureBiasTask = Task { [weak self] in
            await self?.applyExposureBias(roundedExposureBias, shouldPersist: false)
        }
    }

    func resetExposureBias() {
        selectExposureBias(0)
    }

    func selectWhiteBalanceMode(_ mode: WhiteBalanceMode) {
        guard canChangeCameraControls else { return }

        guard supportedWhiteBalanceModes.contains(mode) else {
            selectedWhiteBalanceMode = .auto
            showFormatNotice("Manual white balance is not available on the selected camera. Averon is using Auto white balance.")
            return
        }

        let didChangeMode = selectedWhiteBalanceMode != mode
        selectedWhiteBalanceMode = mode
        if didChangeMode {
            hapticFeedbackService.playSelectionChanged()
        }

        whiteBalanceTask?.cancel()
        whiteBalanceTask = Task { [weak self] in
            await self?.applyWhiteBalanceMode(mode, shouldPersist: false)
        }
    }

    func toggleHistogram() {
        isHistogramEnabled.toggle()
        hapticFeedbackService.playSelectionChanged()
    }

    func selectCompositionGuide(_ guide: CompositionGuide) {
        guard compositionGuideSettings.selectedGuide != guide else { return }
        compositionGuideSettings.selectedGuide = guide
        hapticFeedbackService.playSelectionChanged()
    }

    func toggleCompositionGuides() {
        if compositionGuideSettings.isVisible {
            compositionGuideSettings.selectedGuide = nil
        } else {
            compositionGuideSettings.selectedGuide = Self.loadLastCompositionGuide()
        }
        hapticFeedbackService.playSelectionChanged()
    }

    func toggleHorizonLevel() {
        isHorizonLevelEnabled.toggle()
        hapticFeedbackService.playSelectionChanged()
    }

    func rotateCompositionGuide() {
        guard compositionGuideSettings.selectedGuide != nil else { return }

        let rotations = CompositionGuideRotation.allCases
        guard let currentIndex = rotations.firstIndex(of: compositionGuideSettings.rotation) else {
            compositionGuideSettings.rotation = .degrees0
            return
        }

        let nextIndex = rotations.index(after: currentIndex)
        compositionGuideSettings.rotation = nextIndex == rotations.endIndex ? rotations[0] : rotations[nextIndex]
        hapticFeedbackService.playSelectionChanged()
    }

    func flipCompositionGuideHorizontally() {
        guard compositionGuideSettings.selectedGuide != nil else { return }
        compositionGuideSettings.isFlippedHorizontally.toggle()
        hapticFeedbackService.playSelectionChanged()
    }

    func resetGuideCustomization() {
        compositionGuideSettings.color = .white
        compositionGuideSettings.opacity = 0.7
    }

    func capturePhoto() {
        guard canCapture else { return }
        hapticFeedbackService.playShutterPress()

        if let countdownSeconds = selectedTimerOption.countdownSeconds {
            startCountdown(seconds: countdownSeconds)
            return
        }

        performCapture()
    }

    var canCapture: Bool {
        previewState == .running
            && !captureState.isCapturing
            && !saveState.isWorking
            && countdownSecondsRemaining == nil
            && !isSwitchingLens
    }
}

private extension CameraViewModel {
    enum GuideCustomizationStorageKey {
        static let color = "averon.guide.color"
        static let opacity = "averon.guide.opacity"
        static let isVisible = "averon.guide.isVisible"
        static let selectedGuide = "averon.guide.selectedGuide"
    }

    enum CapturePreferenceStorageKey {
        static let format = "averon.capture.format"
        static let flashMode = "averon.capture.flashMode"
        static let timerOption = "averon.capture.timerOption"
        static let lens = "averon.capture.lens"
        static let aspectRatio = "averon.capture.aspectRatio"
        static let exposureBias = "averon.capture.exposureBias"
        static let whiteBalanceMode = "averon.capture.whiteBalanceMode"
        static let horizonLevelEnabled = "averon.capture.horizonLevelEnabled"
        static let histogramEnabled = "averon.capture.histogramEnabled"
    }

    static func loadGuideCustomization() -> CompositionGuideSettings {
        let defaults = UserDefaults.standard
        let storedColor = defaults.string(forKey: GuideCustomizationStorageKey.color)
        let color = storedColor.flatMap(CompositionGuideColor.init(rawValue:)) ?? .white
        let storedOpacity = defaults.object(forKey: GuideCustomizationStorageKey.opacity) as? Double
        let isVisible = defaults.object(forKey: GuideCustomizationStorageKey.isVisible) as? Bool ?? true

        return CompositionGuideSettings(
            selectedGuide: isVisible ? loadLastCompositionGuide() : nil,
            color: color,
            opacity: storedOpacity ?? 0.7
        )
    }

    static func saveGuideCustomization(_ settings: CompositionGuideSettings) {
        let defaults = UserDefaults.standard
        defaults.set(settings.color.rawValue, forKey: GuideCustomizationStorageKey.color)
        defaults.set(settings.opacity, forKey: GuideCustomizationStorageKey.opacity)
        defaults.set(settings.isVisible, forKey: GuideCustomizationStorageKey.isVisible)

        if let selectedGuide = settings.selectedGuide {
            defaults.set(selectedGuide.rawValue, forKey: GuideCustomizationStorageKey.selectedGuide)
        }
    }

    static func loadLastCompositionGuide() -> CompositionGuide {
        let rawValue = UserDefaults.standard.string(forKey: GuideCustomizationStorageKey.selectedGuide)
        return rawValue.flatMap(CompositionGuide.init(rawValue:)) ?? .ruleOfThirds
    }

    static func loadFormat() -> PhotoCaptureFormat {
        let rawValue = UserDefaults.standard.string(forKey: CapturePreferenceStorageKey.format)
        return rawValue.flatMap(PhotoCaptureFormat.init(rawValue:)) ?? .heif
    }

    static func saveFormat(_ format: PhotoCaptureFormat) {
        UserDefaults.standard.set(format.rawValue, forKey: CapturePreferenceStorageKey.format)
    }

    static func loadFlashMode() -> CameraFlashMode {
        let rawValue = UserDefaults.standard.string(forKey: CapturePreferenceStorageKey.flashMode)
        return rawValue.flatMap(CameraFlashMode.init(rawValue:)) ?? .off
    }

    static func saveFlashMode(_ flashMode: CameraFlashMode) {
        UserDefaults.standard.set(flashMode.rawValue, forKey: CapturePreferenceStorageKey.flashMode)
    }

    static func loadTimerOption() -> CameraTimerOption {
        let rawValue = UserDefaults.standard.string(forKey: CapturePreferenceStorageKey.timerOption)
        return rawValue.flatMap(CameraTimerOption.init(rawValue:)) ?? .off
    }

    static func saveTimerOption(_ timerOption: CameraTimerOption) {
        UserDefaults.standard.set(timerOption.rawValue, forKey: CapturePreferenceStorageKey.timerOption)
    }

    static func loadLens() -> CameraLens {
        let rawValue = UserDefaults.standard.string(forKey: CapturePreferenceStorageKey.lens)
        return rawValue.flatMap(CameraLens.init(rawValue:)) ?? .wide
    }

    static func saveLens(_ lens: CameraLens) {
        UserDefaults.standard.set(lens.rawValue, forKey: CapturePreferenceStorageKey.lens)
    }

    static func loadAspectRatio() -> CameraAspectRatio {
        let rawValue = UserDefaults.standard.string(forKey: CapturePreferenceStorageKey.aspectRatio)
        return rawValue.flatMap(CameraAspectRatio.init(rawValue:)) ?? .fourThree
    }

    static func saveAspectRatio(_ aspectRatio: CameraAspectRatio) {
        UserDefaults.standard.set(aspectRatio.rawValue, forKey: CapturePreferenceStorageKey.aspectRatio)
    }

    static func loadExposureBias() -> Float {
        let defaults = UserDefaults.standard

        guard defaults.object(forKey: CapturePreferenceStorageKey.exposureBias) != nil else {
            return 0
        }

        return roundedExposureBias(defaults.float(forKey: CapturePreferenceStorageKey.exposureBias))
    }

    static func saveExposureBias(_ exposureBias: Float) {
        UserDefaults.standard.set(exposureBias, forKey: CapturePreferenceStorageKey.exposureBias)
    }

    static func loadWhiteBalanceMode() -> WhiteBalanceMode {
        let rawValue = UserDefaults.standard.string(forKey: CapturePreferenceStorageKey.whiteBalanceMode)
        return rawValue.flatMap(WhiteBalanceMode.init(rawValue:)) ?? .auto
    }

    static func saveWhiteBalanceMode(_ mode: WhiteBalanceMode) {
        UserDefaults.standard.set(mode.rawValue, forKey: CapturePreferenceStorageKey.whiteBalanceMode)
    }

    static func loadHorizonLevelEnabled() -> Bool {
        let defaults = UserDefaults.standard

        guard defaults.object(forKey: CapturePreferenceStorageKey.horizonLevelEnabled) != nil else {
            return true
        }

        return defaults.bool(forKey: CapturePreferenceStorageKey.horizonLevelEnabled)
    }

    static func saveHorizonLevelEnabled(_ isEnabled: Bool) {
        UserDefaults.standard.set(isEnabled, forKey: CapturePreferenceStorageKey.horizonLevelEnabled)
    }

    static func loadHistogramEnabled() -> Bool {
        let defaults = UserDefaults.standard

        guard defaults.object(forKey: CapturePreferenceStorageKey.histogramEnabled) != nil else {
            return false
        }

        return defaults.bool(forKey: CapturePreferenceStorageKey.histogramEnabled)
    }

    static func saveHistogramEnabled(_ isEnabled: Bool) {
        UserDefaults.standard.set(isEnabled, forKey: CapturePreferenceStorageKey.histogramEnabled)
    }

    static func roundedExposureBias(
        _ exposureBias: Float,
        in range: ClosedRange<Float> = -2.0...2.0
    ) -> Float {
        let clampedExposureBias = min(max(exposureBias, range.lowerBound), range.upperBound)

        if abs(clampedExposureBias) < 0.05 {
            return 0
        }

        if abs(clampedExposureBias - range.lowerBound) < 0.15 {
            return range.lowerBound
        }

        if abs(clampedExposureBias - range.upperBound) < 0.15 {
            return range.upperBound
        }

        let step: Float = 0.3
        return (clampedExposureBias / step).rounded() * step
    }

    func performCapture() {
        captureState = .capturing
        saveState = .idle
        let previewOrientation = Self.currentCapturedPhotoPreviewOrientation()

        Task {
            do {
                let result = try await cameraSessionService.capturePhoto(
                    format: selectedFormat,
                    flashMode: selectedFlashMode,
                    aspectRatio: selectedAspectRatio,
                    captureOrientation: previewOrientation
                )
                let photo = result.photo

                lastCapturedPhoto = photo
                prepareThumbnail(for: photo)
                captureState = .captured(format: photo.format, byteCount: photo.byteCount)

                if let fallbackMessage = result.fallbackMessage {
                    showFormatNotice(fallbackMessage)
                }

                await savePhotoToLibrary(photo)
            } catch {
                saveState = .idle
                captureState = .failed(message: error.localizedDescription)
            }
        }
    }

    func startCountdown(seconds: Int) {
        countdownTask?.cancel()
        countdownSecondsRemaining = seconds

        countdownTask = Task { [weak self] in
            for remainingSecond in stride(from: seconds - 1, through: 0, by: -1) {
                try? await Task.sleep(nanoseconds: 1_000_000_000)

                guard !Task.isCancelled else {
                    return
                }

                await MainActor.run {
                    if remainingSecond > 0 {
                        self?.countdownSecondsRemaining = remainingSecond
                    } else {
                        self?.countdownSecondsRemaining = nil
                        self?.performCapture()
                    }
                }
            }
        }
    }

    func cancelCountdown() {
        countdownTask?.cancel()
        countdownTask = nil
        countdownSecondsRemaining = nil
    }

    func startHorizonLevelUpdates() {
        guard isHorizonLevelEnabled,
              horizonLevelTask == nil else {
            horizonLevelState = .unavailable
            wasHorizonLevel = false
            return
        }

        horizonLevelTask = Task { [weak self] in
            guard let self else { return }

            for await state in motionService.horizonLevelUpdates() {
                guard !Task.isCancelled else { return }
                handleHorizonLevelUpdate(state)
            }
        }
    }

    func stopHorizonLevelUpdates() {
        horizonLevelTask?.cancel()
        horizonLevelTask = nil
        motionService.stop()
        horizonLevelState = .unavailable
        wasHorizonLevel = false
    }

    func updateHorizonLevelUpdatesForCurrentState() {
        guard previewState == .running,
              isHorizonLevelEnabled else {
            stopHorizonLevelUpdates()
            return
        }

        startHorizonLevelUpdates()
    }

    func startHistogramUpdates() {
        guard isHistogramEnabled,
              histogramTask == nil else {
            luminanceHistogram = .empty
            return
        }

        let histogramUpdates = cameraSessionService.histogramUpdates()

        histogramTask = Task { [weak self] in
            guard let self else { return }

            do {
                try await cameraSessionService.setHistogramEnabled(true)
            } catch {
                isHistogramEnabled = false
                showFormatNotice(error.localizedDescription)
                return
            }

            for await histogram in histogramUpdates {
                guard !Task.isCancelled else { return }
                luminanceHistogram = histogram
            }
        }
    }

    func stopHistogramUpdates() {
        histogramTask?.cancel()
        histogramTask = nil
        luminanceHistogram = .empty

        Task { [weak self] in
            try? await self?.cameraSessionService.setHistogramEnabled(false)
        }
    }

    func updateHistogramUpdatesForCurrentState() {
        guard previewState == .running,
              isHistogramEnabled else {
            stopHistogramUpdates()
            return
        }

        startHistogramUpdates()
    }

    func handleHorizonLevelUpdate(_ state: HorizonLevelState) {
        horizonLevelState = state

        guard state.isAvailable else {
            wasHorizonLevel = false
            return
        }

        if state.isLevel {
            playLevelHapticIfNeeded()
            wasHorizonLevel = true
        } else {
            wasHorizonLevel = false
        }
    }

    func playLevelHapticIfNeeded() {
        guard !wasHorizonLevel else { return }

        let now = Date()
        if let lastLevelHapticDate,
           now.timeIntervalSince(lastLevelHapticDate) < 1.25 {
            return
        }

        lastLevelHapticDate = now
        hapticFeedbackService.playLevelAligned()
    }

    func refreshCameraLenses() async {
        do {
            let lenses = try await cameraSessionService.availableCameraLenses()
            availableLenses = lenses

            if !lenses.contains(selectedLens) {
                selectedLens = lenses.contains(.wide) ? .wide : lenses.first ?? .wide
            }
        } catch {
            availableLenses = [.wide]
            selectedLens = .wide
        }
    }

    func restoreSelectedLensIfAvailable() async throws {
        guard availableLenses.contains(selectedLens) else {
            return
        }

        try await cameraSessionService.selectCameraLens(
            selectedLens,
            exposureBias: selectedExposureBias
        )
    }

    func refreshExposureBiasRange() async {
        do {
            exposureBiasRange = try await cameraSessionService.exposureBiasRange()
            selectedExposureBias = Self.roundedExposureBias(
                selectedExposureBias,
                in: exposureBiasRange
            )
        } catch {
            exposureBiasRange = 0...0
            selectedExposureBias = 0
        }
    }

    func refreshWhiteBalanceModes() async {
        do {
            supportedWhiteBalanceModes = try await cameraSessionService.supportedWhiteBalanceModes()

            if !supportedWhiteBalanceModes.contains(selectedWhiteBalanceMode) {
                selectedWhiteBalanceMode = .auto
            }
        } catch {
            supportedWhiteBalanceModes = [.auto]
            selectedWhiteBalanceMode = .auto
        }
    }

    func applyWhiteBalanceMode(
        _ mode: WhiteBalanceMode,
        shouldPersist: Bool
    ) async {
        do {
            let resolvedMode = try await cameraSessionService.setWhiteBalanceMode(mode)

            if resolvedMode != mode {
                showFormatNotice("Manual white balance is not available on the selected camera. Averon is using Auto white balance.")
            }

            if shouldPersist || selectedWhiteBalanceMode != resolvedMode {
                selectedWhiteBalanceMode = resolvedMode
            }
        } catch {
            selectedWhiteBalanceMode = .auto
            showFormatNotice(error.localizedDescription)
        }
    }

    func applyExposureBias(
        _ exposureBias: Float,
        shouldPersist: Bool
    ) async {
        do {
            try await cameraSessionService.setExposureBias(exposureBias)

            if shouldPersist {
                selectedExposureBias = Self.roundedExposureBias(
                    exposureBias,
                    in: exposureBiasRange
                )
            }
        } catch {
            showFormatNotice(error.localizedDescription)
        }
    }

    func refreshFormatOptions() async {
        do {
            let options = try await cameraSessionService.photoFormatAvailabilities(
                aspectRatio: selectedAspectRatio
            )
            formatOptions = options

            if !options.contains(where: { $0.format == selectedFormat }),
               let firstOption = options.first {
                selectedFormat = firstOption.format
            }
        } catch {
            formatOptions = [
                PhotoCaptureFormatAvailability(
                    format: .jpeg,
                    resolvedCaptureFormat: .jpeg,
                    supportState: .supported
                ),
                PhotoCaptureFormatAvailability(
                    format: .raw,
                    resolvedCaptureFormat: .jpeg,
                    supportState: .fallsBack(
                        to: .jpeg,
                        message: selectedAspectRatio.requiresProcessedCrop
                            ? "RAW cannot be cropped safely to \(selectedAspectRatio.displayName). Averon will capture this photo as JPEG \(selectedAspectRatio.displayName) instead."
                            : "RAW capture is not supported on this device. Averon will capture this photo as JPEG instead."
                    )
                )
            ]
            selectedFormat = .jpeg
        }
    }

    func refreshFlashModes() async {
        do {
            let modes = try await cameraSessionService.supportedFlashModes()
            supportedFlashModes = orderedSupportedFlashModes(modes)

            guard isFlashAvailable else {
                selectedFlashMode = .off
                return
            }

            if !supportedFlashModes.contains(selectedFlashMode) {
                selectedFlashMode = supportedFlashModes.contains(.off) ? .off : supportedFlashModes[0]
            }
        } catch {
            supportedFlashModes = []
            selectedFlashMode = .off
        }
    }

    func orderedSupportedFlashModes(_ modes: [CameraFlashMode]) -> [CameraFlashMode] {
        CameraFlashMode.allCases.filter { modes.contains($0) }
    }

    func savePhotoToLibrary(_ photo: CapturedPhoto) async {
        saveState = photoLibraryStatus == .notDetermined ? .requestingPermission : .saving

        do {
            let updatedAuthorizationStatus = try await photoLibraryService.savePhoto(photo)
            photoLibraryStatus = updatedAuthorizationStatus
            saveState = .saved(format: photo.format, byteCount: photo.byteCount)
        } catch {
            refreshPhotoLibraryAuthorization()
            saveState = .failed(message: error.localizedDescription)
        }
    }

    func showFormatNotice(_ message: String) {
        formatNoticeDismissalTask?.cancel()
        formatNotice = message

        formatNoticeDismissalTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)

            guard !Task.isCancelled else {
                return
            }

            await MainActor.run {
                self?.formatNotice = nil
            }
        }
    }

    func prepareThumbnail(for photo: CapturedPhoto) {
        thumbnailTask?.cancel()
        lastCapturedThumbnail = nil

        let photoID = photo.id
        let photoData = photo.data

        thumbnailTask = Task { [weak self] in
            let thumbnailData = await Task.detached(priority: .utility) {
                Self.thumbnailData(from: photoData)
            }.value

            guard !Task.isCancelled else {
                return
            }

            guard self?.lastCapturedPhoto?.id == photoID else {
                return
            }

            self?.lastCapturedThumbnail = thumbnailData.flatMap(UIImage.init(data:))
        }
    }

    nonisolated static func thumbnailData(from photoData: Data) -> Data? {
        guard let imageSource = CGImageSourceCreateWithData(photoData as CFData, nil),
              let thumbnailImage = CGImageSourceCreateThumbnailAtIndex(
                imageSource,
                0,
                [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 180,
                    kCGImageSourceShouldCache: false,
                    kCGImageSourceShouldCacheImmediately: true
                ] as CFDictionary
        ) else {
            return nil
        }

        let exportImage = thumbnailImage.removingAlphaForOpaqueThumbnailExport() ?? thumbnailImage
        let data = NSMutableData()

        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }

        CGImageDestinationAddImage(
            destination,
            exportImage,
            [
                kCGImageDestinationLossyCompressionQuality: 0.82
            ] as CFDictionary
        )

        guard CGImageDestinationFinalize(destination) else {
            return nil
        }

        return data as Data
    }

    static func currentCapturedPhotoPreviewOrientation() -> CapturedPhotoPreviewOrientation {
        guard let interfaceOrientation = currentInterfaceOrientation else {
            return .portrait
        }

        switch interfaceOrientation {
        case .landscapeRight:
            return .landscapeRight
        case .portrait, .portraitUpsideDown, .landscapeLeft, .unknown:
            return .portrait
        @unknown default:
            return .portrait
        }
    }

    static var currentInterfaceOrientation: UIInterfaceOrientation? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first

        guard let scene else {
            return nil
        }

        if #available(iOS 26.0, *) {
            return scene.effectiveGeometry.interfaceOrientation
        }

        return scene.interfaceOrientation
    }
}

private extension CGImage {
    var containsAlphaForOpaqueThumbnailExport: Bool {
        switch alphaInfo {
        case .first, .last, .premultipliedFirst, .premultipliedLast:
            return true
        case .none, .noneSkipFirst, .noneSkipLast, .alphaOnly:
            return false
        @unknown default:
            return true
        }
    }

    func removingAlphaForOpaqueThumbnailExport() -> CGImage? {
        guard containsAlphaForOpaqueThumbnailExport else {
            return self
        }

        let destinationColorSpace = colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.union(
            CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)
        )

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: destinationColorSpace,
            bitmapInfo: bitmapInfo.rawValue
        ) else {
            return nil
        }

        context.interpolationQuality = .high
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }
}
