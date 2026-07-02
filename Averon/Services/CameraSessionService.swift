@preconcurrency import AVFoundation
import CoreVideo
import Foundation

enum CameraSessionError: LocalizedError {
    case cameraUnavailable
    case cannotAddCameraInput
    case cannotAddPhotoOutput
    case failedToCreateInput
    case photoDataUnavailable
    case rawCaptureUnavailable
    case exposureConfigurationUnavailable
    case whiteBalanceConfigurationUnavailable
    case histogramUnavailable

    var errorDescription: String? {
        switch self {
        case .cameraUnavailable:
            return "This device does not have an available camera for live preview."
        case .cannotAddCameraInput:
            return "Averon could not connect the selected camera to the capture session."
        case .cannotAddPhotoOutput:
            return "Averon could not prepare photo capture on this device."
        case .failedToCreateInput:
            return "Averon could not prepare the camera input."
        case .photoDataUnavailable:
            return "The camera captured a photo, but iOS did not return image data."
        case .rawCaptureUnavailable:
            return "RAW capture is not available on this device."
        case .exposureConfigurationUnavailable:
            return "Averon could not adjust exposure on the selected camera."
        case .whiteBalanceConfigurationUnavailable:
            return "White balance control is not available on the selected camera."
        case .histogramUnavailable:
            return "The live histogram is not available on this camera session."
        }
    }
}

final class CameraSessionService: @unchecked Sendable {
    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "com.averon.camera.session")
    private let photoOutput = AVCapturePhotoOutput()
    private let histogramVideoOutput = AVCaptureVideoDataOutput()
    private let aspectRatioCropper = PhotoAspectRatioCropper()
    private let whiteBalanceService = WhiteBalanceService()
    private let histogramService = HistogramService()
    private var isConfigured = false
    private var currentCameraInput: AVCaptureDeviceInput?
    private var isHistogramOutputConfigured = false
    private var activePhotoCaptureProcessors: [UUID: PhotoCaptureProcessor] = [:]

    func configureIfNeeded() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sessionQueue.async {
                do {
                    try self.configureIfNeededOnSessionQueue()
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func start() async {
        await withCheckedContinuation { continuation in
            sessionQueue.async {
                if !self.session.isRunning {
                    self.session.startRunning()
                }

                continuation.resume()
            }
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func availableCameraLenses() async throws -> [CameraLens] {
        try await configureIfNeeded()

        return await withCheckedContinuation { continuation in
            sessionQueue.async {
                continuation.resume(returning: self.availableCameraLensesOnSessionQueue())
            }
        }
    }

    func selectCameraLens(
        _ lens: CameraLens,
        exposureBias: Float
    ) async throws {
        try await configureIfNeeded()

        try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async {
                do {
                    try self.selectCameraLensOnSessionQueue(lens)
                    try self.applyExposureBiasOnSessionQueue(exposureBias)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func exposureBiasRange() async throws -> ClosedRange<Float> {
        try await configureIfNeeded()

        return await withCheckedContinuation { continuation in
            sessionQueue.async {
                continuation.resume(returning: self.currentExposureBiasRangeOnSessionQueue())
            }
        }
    }

    func setExposureBias(_ exposureBias: Float) async throws {
        try await configureIfNeeded()

        try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async {
                do {
                    try self.applyExposureBiasOnSessionQueue(exposureBias)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func supportedWhiteBalanceModes() async throws -> [WhiteBalanceMode] {
        try await configureIfNeeded()

        return await withCheckedContinuation { continuation in
            sessionQueue.async {
                guard let device = self.currentCameraInput?.device else {
                    continuation.resume(returning: [.auto])
                    return
                }

                continuation.resume(returning: self.whiteBalanceService.supportedModes(for: device))
            }
        }
    }

    func setWhiteBalanceMode(_ mode: WhiteBalanceMode) async throws -> WhiteBalanceMode {
        try await configureIfNeeded()

        return try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async {
                guard let device = self.currentCameraInput?.device else {
                    continuation.resume(throwing: CameraSessionError.whiteBalanceConfigurationUnavailable)
                    return
                }

                do {
                    let resolvedMode = try self.whiteBalanceService.apply(mode, to: device)
                    continuation.resume(returning: resolvedMode)
                } catch {
                    continuation.resume(throwing: CameraSessionError.whiteBalanceConfigurationUnavailable)
                }
            }
        }
    }

    func histogramUpdates() -> AsyncStream<LuminanceHistogram> {
        histogramService.histogramUpdates()
    }

    func setHistogramEnabled(_ isEnabled: Bool) async throws {
        try await configureIfNeeded()

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sessionQueue.async {
                if isEnabled {
                    guard self.isHistogramOutputConfigured else {
                        continuation.resume(throwing: CameraSessionError.histogramUnavailable)
                        return
                    }

                    self.histogramVideoOutput.setSampleBufferDelegate(
                        self.histogramService,
                        queue: self.histogramService.outputQueue
                    )
                } else {
                    self.histogramVideoOutput.setSampleBufferDelegate(nil, queue: nil)
                    self.histogramService.reset()
                }

                continuation.resume()
            }
        }
    }

    func photoFormatAvailabilities(aspectRatio: CameraAspectRatio) async throws -> [PhotoCaptureFormatAvailability] {
        try await configureIfNeeded()

        return await withCheckedContinuation { continuation in
            sessionQueue.async {
                continuation.resume(returning: self.currentPhotoFormatAvailabilities(aspectRatio: aspectRatio))
            }
        }
    }

    func supportedPhotoFormats(aspectRatio: CameraAspectRatio) async throws -> [PhotoCaptureFormat] {
        let availabilities = try await photoFormatAvailabilities(aspectRatio: aspectRatio)
        return availabilities
            .filter(\.isNativelySupported)
            .map(\.format)
    }

    func supportedFlashModes() async throws -> [CameraFlashMode] {
        try await configureIfNeeded()

        return await withCheckedContinuation { continuation in
            sessionQueue.async {
                let supportedModes = self.photoOutput.supportedFlashModes.compactMap(CameraFlashMode.init(avFlashMode:))
                continuation.resume(returning: supportedModes)
            }
        }
    }

    func capturePhoto(
        format requestedFormat: PhotoCaptureFormat,
        flashMode requestedFlashMode: CameraFlashMode,
        aspectRatio: CameraAspectRatio,
        captureOrientation: CapturedPhotoPreviewOrientation
    ) async throws -> PhotoCaptureResult {
        try await configureIfNeeded()

        return try await withCheckedThrowingContinuation { continuation in
            sessionQueue.async {
                do {
                    if !self.session.isRunning {
                        self.session.startRunning()
                    }

                    let resolvedFormat = self.resolvedCaptureFormat(
                        for: requestedFormat,
                        aspectRatio: aspectRatio
                    )
                    self.updateProRAWState(for: resolvedFormat)

                    let settings = try self.photoSettings(for: resolvedFormat)
                    self.configureQualityPrioritization(for: settings, format: resolvedFormat)
                    self.configureFlashMode(for: settings, requestedFlashMode: requestedFlashMode)
                    self.configurePhotoOutputRotation(for: captureOrientation)
                    let fallbackMessage = self.fallbackMessage(
                        requestedFormat: requestedFormat,
                        resolvedFormat: resolvedFormat,
                        aspectRatio: aspectRatio
                    )

                    let processor = PhotoCaptureProcessor(
                        requestedFormat: requestedFormat,
                        resolvedFormat: resolvedFormat,
                        aspectRatio: aspectRatio,
                        aspectRatioCropper: self.aspectRatioCropper,
                        fallbackMessage: fallbackMessage,
                        previewOrientation: captureOrientation,
                        continuation: continuation
                    ) { [weak self] processorID in
                        guard let cameraSessionService = self else {
                            return
                        }

                        cameraSessionService.sessionQueue.async {
                            cameraSessionService.activePhotoCaptureProcessors[processorID] = nil
                        }
                    }

                    self.activePhotoCaptureProcessors[processor.id] = processor
                    self.photoOutput.capturePhoto(with: settings, delegate: processor)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

private extension CameraSessionService {
    func configureIfNeededOnSessionQueue() throws {
        guard !isConfigured else { return }

        session.beginConfiguration()
        session.sessionPreset = .photo

        do {
            try addDefaultCameraInput()
            try addPhotoOutput()
            addHistogramOutputIfAvailable()
            session.commitConfiguration()
            isConfigured = true
        } catch {
            session.commitConfiguration()
            throw error
        }
    }

    func addDefaultCameraInput() throws {
        guard let camera = cameraDevice(for: .wide) else {
            throw CameraSessionError.cameraUnavailable
        }

        let cameraInput: AVCaptureDeviceInput

        do {
            cameraInput = try AVCaptureDeviceInput(device: camera)
        } catch {
            throw CameraSessionError.failedToCreateInput
        }

        guard session.canAddInput(cameraInput) else {
            throw CameraSessionError.cannotAddCameraInput
        }

        session.addInput(cameraInput)
        currentCameraInput = cameraInput
        restoreAutomaticFocusAndExposureIfSupported(on: camera)
    }

    func addPhotoOutput() throws {
        guard session.canAddOutput(photoOutput) else {
            throw CameraSessionError.cannotAddPhotoOutput
        }

        session.addOutput(photoOutput)
        photoOutput.maxPhotoQualityPrioritization = .balanced
    }

    func addHistogramOutputIfAvailable() {
        histogramVideoOutput.alwaysDiscardsLateVideoFrames = true
        histogramVideoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]

        guard session.canAddOutput(histogramVideoOutput) else {
            isHistogramOutputConfigured = false
            return
        }

        session.addOutput(histogramVideoOutput)
        histogramVideoOutput.setSampleBufferDelegate(nil, queue: nil)
        isHistogramOutputConfigured = true
    }

    func availableCameraLensesOnSessionQueue() -> [CameraLens] {
        CameraLens.allCases.filter { cameraDevice(for: $0) != nil }
    }

    func cameraDevice(for lens: CameraLens) -> AVCaptureDevice? {
        AVCaptureDevice.default(lens.deviceType, for: .video, position: .back)
    }

    func selectCameraLensOnSessionQueue(_ lens: CameraLens) throws {
        guard currentCameraInput?.device.deviceType != lens.deviceType else {
            return
        }

        guard let camera = cameraDevice(for: lens) else {
            throw CameraSessionError.cameraUnavailable
        }

        let previousInput = currentCameraInput
        let newInput: AVCaptureDeviceInput

        do {
            newInput = try AVCaptureDeviceInput(device: camera)
        } catch {
            throw CameraSessionError.failedToCreateInput
        }

        session.beginConfiguration()

        if let previousInput {
            session.removeInput(previousInput)
        }

        if session.canAddInput(newInput) {
            session.addInput(newInput)
            currentCameraInput = newInput
            restoreAutomaticFocusAndExposureIfSupported(on: camera)
            session.commitConfiguration()
            return
        }

        if let previousInput, session.canAddInput(previousInput) {
            session.addInput(previousInput)
            currentCameraInput = previousInput
        }

        session.commitConfiguration()
        throw CameraSessionError.cannotAddCameraInput
    }

    func currentExposureBiasRangeOnSessionQueue() -> ClosedRange<Float> {
        guard let device = currentCameraInput?.device else {
            return 0...0
        }

        let lowerBound = max(-2.0, device.minExposureTargetBias)
        let upperBound = min(2.0, device.maxExposureTargetBias)

        guard lowerBound <= upperBound else {
            return 0...0
        }

        return lowerBound...upperBound
    }

    func applyExposureBiasOnSessionQueue(_ exposureBias: Float) throws {
        guard let device = currentCameraInput?.device else {
            throw CameraSessionError.exposureConfigurationUnavailable
        }

        let range = currentExposureBiasRangeOnSessionQueue()
        let clampedExposureBias = min(max(exposureBias, range.lowerBound), range.upperBound)

        do {
            try device.lockForConfiguration()
            defer {
                device.unlockForConfiguration()
            }

            device.setExposureTargetBias(clampedExposureBias, completionHandler: nil)
        } catch {
            throw CameraSessionError.exposureConfigurationUnavailable
        }
    }

    func restoreAutomaticFocusAndExposureIfSupported(on device: AVCaptureDevice) {
        do {
            try device.lockForConfiguration()
            defer {
                device.unlockForConfiguration()
            }

            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            } else if device.isFocusModeSupported(.autoFocus) {
                device.focusMode = .autoFocus
            }

            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            } else if device.isExposureModeSupported(.autoExpose) {
                device.exposureMode = .autoExpose
            }
        } catch {
            return
        }
    }

    func currentPhotoFormatAvailabilities(aspectRatio: CameraAspectRatio) -> [PhotoCaptureFormatAvailability] {
        let availableCodecTypes = photoOutput.availablePhotoCodecTypes
        let isHEIFSupported = PhotoCaptureFormat.heif.codecType.map { availableCodecTypes.contains($0) } ?? false
        let isRAWSupported = isRAWCaptureSupported
        let isProRAWSupported = isProRAWCaptureSupported

        var availabilities: [PhotoCaptureFormatAvailability] = []

        availabilities.append(
            PhotoCaptureFormatAvailability(
                format: .heif,
                resolvedCaptureFormat: isHEIFSupported ? .heif : .jpeg,
                supportState: isHEIFSupported ? .supported : .fallsBack(
                    to: .jpeg,
                    message: "HEIF capture is not supported on this device. Averon will capture this photo as JPEG instead."
                )
            )
        )

        availabilities.append(
            PhotoCaptureFormatAvailability(
                format: .jpeg,
                resolvedCaptureFormat: .jpeg,
                supportState: .supported
            )
        )

        availabilities.append(
            PhotoCaptureFormatAvailability(
                format: .raw,
                resolvedCaptureFormat: rawResolvedFormat(
                    isSupported: isRAWSupported,
                    aspectRatio: aspectRatio
                ),
                supportState: rawSupportState(
                    format: .raw,
                    isSupported: isRAWSupported,
                    aspectRatio: aspectRatio
                )
            )
        )

        if isProRAWSupported {
            availabilities.append(
                PhotoCaptureFormatAvailability(
                    format: .proRAW,
                    resolvedCaptureFormat: rawResolvedFormat(
                        isSupported: isProRAWSupported,
                        aspectRatio: aspectRatio,
                        supportedFormat: .proRAW
                    ),
                    supportState: rawSupportState(
                        format: .proRAW,
                        isSupported: isProRAWSupported,
                        aspectRatio: aspectRatio
                    )
                )
            )
        }

        return availabilities
    }

    func rawResolvedFormat(
        isSupported: Bool,
        aspectRatio: CameraAspectRatio,
        supportedFormat: PhotoCaptureFormat = .raw
    ) -> PhotoCaptureFormat {
        if !isSupported || aspectRatio.requiresProcessedCrop {
            return .jpeg
        }

        return supportedFormat
    }

    func rawSupportState(
        format: PhotoCaptureFormat,
        isSupported: Bool,
        aspectRatio: CameraAspectRatio
    ) -> PhotoCaptureFormatSupportState {
        if !isSupported {
            return .fallsBack(
                to: .jpeg,
                message: "\(format.displayName) capture is not supported on this device. Averon will capture this photo as JPEG instead."
            )
        }

        if aspectRatio.requiresProcessedCrop {
            return .fallsBack(
                to: .jpeg,
                message: "\(format.displayName) cannot be cropped safely to \(aspectRatio.displayName). Averon will capture this photo as JPEG \(aspectRatio.displayName) instead."
            )
        }

        return .supported
    }

    func resolvedCaptureFormat(
        for requestedFormat: PhotoCaptureFormat,
        aspectRatio: CameraAspectRatio
    ) -> PhotoCaptureFormat {
        let availableCodecTypes = photoOutput.availablePhotoCodecTypes

        if requestedFormat == .proRAW,
           isProRAWCaptureSupported {
            return aspectRatio.requiresProcessedCrop ? .jpeg : .proRAW
        }

        if requestedFormat == .proRAW,
           isRAWCaptureSupported {
            return aspectRatio.requiresProcessedCrop ? .jpeg : .raw
        }

        if requestedFormat == .raw,
           isRAWCaptureSupported {
            return aspectRatio.requiresProcessedCrop ? .jpeg : .raw
        }

        if requestedFormat.isRawFormat {
            return .jpeg
        }

        if let codecType = requestedFormat.codecType,
           availableCodecTypes.contains(codecType) {
            return requestedFormat
        }

        if requestedFormat == .heif {
            return .jpeg
        }

        return .jpeg
    }

    func photoSettings(for format: PhotoCaptureFormat) throws -> AVCapturePhotoSettings {
        switch format {
        case .heif, .jpeg:
            guard let codecType = format.codecType else {
                throw CameraSessionError.photoDataUnavailable
            }

            return AVCapturePhotoSettings(format: [
                AVVideoCodecKey: codecType
            ])
        case .raw, .proRAW:
            guard let rawPixelFormatType = photoOutput.availableRawPhotoPixelFormatTypes.first else {
                throw CameraSessionError.rawCaptureUnavailable
            }

            return AVCapturePhotoSettings(
                rawPixelFormatType: rawPixelFormatType,
                rawFileType: .dng,
                processedFormat: nil,
                processedFileType: nil
            )
        }
    }

    func configureQualityPrioritization(
        for settings: AVCapturePhotoSettings,
        format: PhotoCaptureFormat
    ) {
        guard !format.isRawFormat else { return }
        settings.photoQualityPrioritization = .balanced
    }

    func configureFlashMode(
        for settings: AVCapturePhotoSettings,
        requestedFlashMode: CameraFlashMode
    ) {
        let supportedAVFlashModes = photoOutput.supportedFlashModes
        let requestedAVFlashMode = requestedFlashMode.avFlashMode

        if supportedAVFlashModes.contains(requestedAVFlashMode) {
            settings.flashMode = requestedAVFlashMode
        } else if supportedAVFlashModes.contains(.off) {
            settings.flashMode = .off
        }
    }

    func configurePhotoOutputRotation(for orientation: CapturedPhotoPreviewOrientation) {
        guard let connection = photoOutput.connection(with: .video) else {
            return
        }

        let rotationAngle = orientation.photoOutputVideoRotationAngle

        guard connection.isVideoRotationAngleSupported(rotationAngle) else {
            return
        }

        connection.videoRotationAngle = rotationAngle
    }

    func updateProRAWState(for format: PhotoCaptureFormat) {
        guard photoOutput.isAppleProRAWSupported else { return }
        photoOutput.isAppleProRAWEnabled = format == .proRAW
    }

    var isRAWCaptureSupported: Bool {
        !photoOutput.availableRawPhotoPixelFormatTypes.isEmpty
    }

    var isProRAWCaptureSupported: Bool {
        photoOutput.isAppleProRAWSupported && isRAWCaptureSupported
    }

    func fallbackMessage(
        requestedFormat: PhotoCaptureFormat,
        resolvedFormat: PhotoCaptureFormat,
        aspectRatio: CameraAspectRatio
    ) -> String? {
        guard requestedFormat != resolvedFormat else {
            return nil
        }

        if requestedFormat.isRawFormat,
           resolvedFormat == .jpeg,
           aspectRatio.requiresProcessedCrop,
           isRawLikeFormatSupported(requestedFormat) {
            return "\(requestedFormat.displayName) cannot be cropped safely to \(aspectRatio.displayName). Averon will capture this photo as JPEG \(aspectRatio.displayName) instead."
        }

        return "\(requestedFormat.displayName) capture is not supported on this device. Averon will capture this photo as \(resolvedFormat.displayName) instead."
    }

    func isRawLikeFormatSupported(_ format: PhotoCaptureFormat) -> Bool {
        switch format {
        case .raw:
            return isRAWCaptureSupported
        case .proRAW:
            return isProRAWCaptureSupported || isRAWCaptureSupported
        case .heif, .jpeg:
            return false
        }
    }
}

private final class PhotoCaptureProcessor: NSObject, AVCapturePhotoCaptureDelegate {
    let id = UUID()

    private let requestedFormat: PhotoCaptureFormat
    private let resolvedFormat: PhotoCaptureFormat
    private let aspectRatio: CameraAspectRatio
    private let aspectRatioCropper: PhotoAspectRatioCropper
    private let fallbackMessage: String?
    private let previewOrientation: CapturedPhotoPreviewOrientation
    private let continuation: CheckedContinuation<PhotoCaptureResult, Error>
    private let completion: (UUID) -> Void
    private var didFinish = false

    init(
        requestedFormat: PhotoCaptureFormat,
        resolvedFormat: PhotoCaptureFormat,
        aspectRatio: CameraAspectRatio,
        aspectRatioCropper: PhotoAspectRatioCropper,
        fallbackMessage: String?,
        previewOrientation: CapturedPhotoPreviewOrientation,
        continuation: CheckedContinuation<PhotoCaptureResult, Error>,
        completion: @escaping (UUID) -> Void
    ) {
        self.requestedFormat = requestedFormat
        self.resolvedFormat = resolvedFormat
        self.aspectRatio = aspectRatio
        self.aspectRatioCropper = aspectRatioCropper
        self.fallbackMessage = fallbackMessage
        self.previewOrientation = previewOrientation
        self.continuation = continuation
        self.completion = completion
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard !didFinish else { return }
        didFinish = true

        defer {
            completion(id)
        }

        if let error {
            continuation.resume(throwing: error)
            return
        }

        guard let photoData = photo.fileDataRepresentation() else {
            continuation.resume(throwing: CameraSessionError.photoDataUnavailable)
            return
        }

        let processedPhotoData = aspectRatioCropper.croppedPhotoData(
            photoData,
            format: resolvedFormat,
            aspectRatio: aspectRatio
        )
        let capturedPhoto = CapturedPhoto(
            data: processedPhotoData,
            format: resolvedFormat,
            previewOrientation: previewOrientation
        )
        let result = PhotoCaptureResult(
            requestedFormat: requestedFormat,
            photo: capturedPhoto,
            fallbackMessage: fallbackMessage
        )
        continuation.resume(returning: result)
    }
}

private extension CapturedPhotoPreviewOrientation {
    var photoOutputVideoRotationAngle: CGFloat {
        switch self {
        case .portrait:
            return 90
        case .landscapeRight:
            return 0
        }
    }
}
