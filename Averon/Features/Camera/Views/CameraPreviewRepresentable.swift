import AVFoundation
import SwiftUI
import UIKit

struct CameraPreviewRepresentable: UIViewControllerRepresentable {
    let session: AVCaptureSession

    func makeUIViewController(context: Context) -> CameraPreviewViewController {
        let viewController = CameraPreviewViewController()
        viewController.configure(session: session)
        return viewController
    }

    func updateUIViewController(_ uiViewController: CameraPreviewViewController, context: Context) {
        uiViewController.configure(session: session)
    }
}

final class CameraPreviewViewController: UIViewController {
    private var cameraPreviewView: CameraPreviewUIKitView {
        view as! CameraPreviewUIKitView
    }

    private var previewLayer: AVCaptureVideoPreviewLayer {
        cameraPreviewView.previewLayer
    }

    override func loadView() {
        view = CameraPreviewUIKitView()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        updatePreviewRotation()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updatePreviewRotation()
    }

    override func viewWillTransition(
        to size: CGSize,
        with coordinator: any UIViewControllerTransitionCoordinator
    ) {
        super.viewWillTransition(to: size, with: coordinator)

        let transitionOrientation = UIDevice.current.orientation.interfaceOrientation
        updatePreviewRotation(for: transitionOrientation)

        coordinator.animate { [weak self] _ in
            self?.updatePreviewRotation(for: transitionOrientation)
        } completion: { [weak self] _ in
            self?.updatePreviewRotation()
        }
    }

    func configure(session: AVCaptureSession) {
        if previewLayer.session !== session {
            previewLayer.session = session
        }

        previewLayer.videoGravity = .resizeAspectFill
        refreshPreviewRotation()
    }

    private func updatePreviewRotation(for orientation: UIInterfaceOrientation? = nil) {
        guard let videoRotationAngle = (orientation ?? currentInterfaceOrientation)?.previewVideoRotationAngle,
              let connection = previewLayer.connection,
              connection.isVideoRotationAngleSupported(videoRotationAngle) else {
            return
        }

        connection.videoRotationAngle = videoRotationAngle
    }

    private func refreshPreviewRotation() {
        updatePreviewRotation()

        DispatchQueue.main.async { [weak self] in
            self?.updatePreviewRotation()
        }
    }

    private var currentInterfaceOrientation: UIInterfaceOrientation? {
        guard let windowScene = view.window?.windowScene else { return nil }

        if #available(iOS 26.0, *) {
            return windowScene.effectiveGeometry.interfaceOrientation
        } else {
            return windowScene.interfaceOrientation
        }
    }
}

final class CameraPreviewUIKitView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

private extension UIDeviceOrientation {
    var interfaceOrientation: UIInterfaceOrientation? {
        switch self {
        case .portrait:
            return .portrait
        case .portraitUpsideDown:
            return .portraitUpsideDown
        case .landscapeLeft, .landscapeRight:
            return .landscapeRight
        case .unknown, .faceUp, .faceDown:
            return nil
        @unknown default:
            return nil
        }
    }
}

private extension UIInterfaceOrientation {
    var previewVideoRotationAngle: CGFloat? {
        switch self {
        case .portrait:
            return 90
        case .portraitUpsideDown:
            return 270
        case .landscapeRight, .landscapeLeft:
            return 0
        case .unknown:
            return nil
        @unknown default:
            return nil
        }
    }
}
