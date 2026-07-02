import ImageIO
import SwiftUI
import UIKit

struct PhotoPreviewView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let photo: CapturedPhoto
    let onClose: () -> Void

    @State private var scale = 1.0
    @State private var lastScale = 1.0
    @State private var offset = CGSize.zero
    @State private var lastOffset = CGSize.zero

    private let viewModel: PhotoPreviewViewModel

    init(
        photo: CapturedPhoto,
        onClose: @escaping () -> Void
    ) {
        self.photo = photo
        self.onClose = onClose
        self.viewModel = PhotoPreviewViewModel(photo: photo)
    }

    var body: some View {
        Group {
            if viewModel.previewOrientation == .landscapeRight {
                landscapeRightPreviewSurface
            } else {
                previewSurface
            }
        }
        .background {
            PhotoPreviewOrientationRequester(previewOrientation: viewModel.previewOrientation)
                .frame(width: 0, height: 0)
        }
        .preferredColorScheme(.dark)
    }
}

private extension PhotoPreviewView {
    var previewSurface: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            previewContent

            VStack {
                topBar

                Spacer()
            }
        }
    }

    var landscapeRightPreviewSurface: some View {
        GeometryReader { geometry in
            if geometry.size.width >= geometry.size.height {
                previewSurface
            } else {
                previewSurface
                    .frame(width: geometry.size.height, height: geometry.size.width)
                    .rotationEffect(.degrees(-90))
                    .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .background(Color.black.ignoresSafeArea())
    }

    var topBar: some View {
        ZStack {
            HStack {
                closeButton

                Spacer()

                shareButton
            }

            Text(viewModel.photoInformation)
                .font(.footnote)
                .fontWeight(.semibold)
                .foregroundStyle(.white.opacity(0.86))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .frame(maxWidth: 220)
                .background(.black.opacity(0.34))
                .clipShape(Capsule())
                .accessibilityLabel("Photo information \(viewModel.photoInformation)")
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background {
            LinearGradient(
                colors: [.black.opacity(0.62), .black.opacity(0.0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    var closeButton: some View {
        Button {
            onClose()
        } label: {
            previewIcon(systemName: "xmark", size: 15, weight: .bold)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close photo preview")
        .accessibilityHint("Returns to the camera.")
    }

    @ViewBuilder
    var shareButton: some View {
        if let shareURL = viewModel.shareURL {
            ShareLink(item: shareURL) {
                previewIcon(systemName: "square.and.arrow.up", size: 16, weight: .semibold)
            }
            .accessibilityLabel("Share photo")
            .accessibilityHint("Opens the iOS share sheet for this photo.")
        } else {
            previewIcon(systemName: "square.and.arrow.up", size: 16, weight: .semibold, opacity: 0.32)
                .accessibilityHidden(true)
        }
    }

    func previewIcon(
        systemName: String,
        size: CGFloat,
        weight: Font.Weight,
        opacity: Double = 1
    ) -> some View {
        Image(systemName: systemName)
            .font(.system(size: size, weight: weight))
            .foregroundStyle(.white.opacity(opacity))
            .frame(width: 44, height: 44)
            .background(.black.opacity(0.34))
            .clipShape(Circle())
    }

    var previewContent: some View {
        GeometryReader { geometry in
            ZStack {
                if let previewImage = viewModel.previewImage {
                    OrientationAwarePhotoImageView(previewImage: previewImage)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .scaleEffect(scale)
                        .offset(offset)
                        .contentShape(Rectangle())
                        .gesture(
                            zoomGesture(in: geometry.size)
                                .simultaneously(with: panGesture(in: geometry.size))
                        )
                        .onTapGesture(count: 2) {
                            toggleZoom(in: geometry.size)
                        }
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: scale)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: offset)
                        .accessibilityLabel("Captured photo preview")
                        .accessibilityHint("Pinch to zoom, drag to pan, or double-tap to zoom in and out.")
                } else {
                    rawPreviewPlaceholder
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
    }

    var rawPreviewPlaceholder: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.badge.gearshape")
                .font(.system(size: 46, weight: .medium))
                .foregroundStyle(.yellow)
                .accessibilityHidden(true)

            Text("RAW/DNG Preview")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(.white)

            Text("The file is ready to share and edit. Some devices may not render a full RAW preview in-app.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.62))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 290)
        }
        .padding(24)
        .background(.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("RAW DNG preview. The file is ready to share and edit. Some devices may not render a full RAW preview in app.")
    }

    func zoomGesture(in containerSize: CGSize) -> some Gesture {
        MagnificationGesture()
            .onChanged { value in
                scale = clampedScale(lastScale * value)
                offset = clampedOffset(offset, in: containerSize, at: scale)
            }
            .onEnded { _ in
                scale = clampedScale(scale)
                offset = clampedOffset(offset, in: containerSize, at: scale)
                lastScale = scale
                lastOffset = offset

                if scale <= 1.01 {
                    resetZoom()
                }
            }
    }

    func panGesture(in containerSize: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1 else {
                    offset = .zero
                    return
                }

                let proposedOffset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
                offset = clampedOffset(proposedOffset, in: containerSize, at: scale)
            }
            .onEnded { _ in
                offset = clampedOffset(offset, in: containerSize, at: scale)
                lastOffset = offset
            }
    }

    func clampedScale(_ value: Double) -> Double {
        min(max(value, 1.0), 6.0)
    }

    func clampedOffset(_ proposedOffset: CGSize, in containerSize: CGSize, at scale: Double) -> CGSize {
        guard scale > 1 else { return .zero }

        let horizontalLimit = containerSize.width * (scale - 1) / 2
        let verticalLimit = containerSize.height * (scale - 1) / 2

        return CGSize(
            width: min(max(proposedOffset.width, -horizontalLimit), horizontalLimit),
            height: min(max(proposedOffset.height, -verticalLimit), verticalLimit)
        )
    }

    func toggleZoom(in containerSize: CGSize) {
        performAnimated(.easeInOut(duration: 0.18)) {
            if scale > 1.01 {
                scale = 1
                lastScale = 1
                offset = .zero
                lastOffset = .zero
            } else {
                scale = 2.5
                lastScale = scale
                offset = clampedOffset(.zero, in: containerSize, at: scale)
                lastOffset = offset
            }
        }
    }

    func resetZoom() {
        performAnimated(.easeInOut(duration: 0.18)) {
            scale = 1
            lastScale = 1
            offset = .zero
            lastOffset = .zero
        }
    }

    func performAnimated(_ animation: Animation, changes: () -> Void) {
        if reduceMotion {
            changes()
        } else {
            withAnimation(animation, changes)
        }
    }
}

private struct PhotoPreviewViewModel {
    let previewImage: OrientedPreviewImage?
    let shareURL: URL?
    let photoInformation: String
    let previewOrientation: CapturedPhotoPreviewOrientation

    init(photo: CapturedPhoto) {
        self.previewImage = Self.previewImage(from: photo.data)
        self.shareURL = Self.writeShareFile(for: photo)
        self.previewOrientation = photo.previewOrientation

        let displaySize = previewImage?.displaySize ?? Self.metadataDisplaySize(from: photo.data)
        self.photoInformation = Self.photoInformation(for: photo, displaySize: displaySize)
    }
}

private struct PhotoPreviewOrientationRequester: UIViewControllerRepresentable {
    let previewOrientation: CapturedPhotoPreviewOrientation

    func makeUIViewController(context: Context) -> PhotoPreviewOrientationViewController {
        let viewController = PhotoPreviewOrientationViewController()
        viewController.previewOrientation = previewOrientation
        return viewController
    }

    func updateUIViewController(
        _ uiViewController: PhotoPreviewOrientationViewController,
        context: Context
    ) {
        uiViewController.previewOrientation = previewOrientation
        uiViewController.applyPreferredOrientation()
    }
}

private final class PhotoPreviewOrientationViewController: UIViewController {
    var previewOrientation: CapturedPhotoPreviewOrientation = .portrait

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        previewOrientation.interfaceOrientationMask
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        applyPreferredOrientation()
    }

    func applyPreferredOrientation() {
        setNeedsUpdateOfSupportedInterfaceOrientations()

        guard let windowScene = view.window?.windowScene else {
            return
        }

        let preferences = UIWindowScene.GeometryPreferences.iOS(
            interfaceOrientations: previewOrientation.interfaceOrientationMask
        )
        windowScene.requestGeometryUpdate(preferences)
    }
}

private extension PhotoPreviewViewModel {
    static func photoInformation(for photo: CapturedPhoto, displaySize: CGSize?) -> String {
        if photo.format.isRawFormat,
           let megapixelLabel = megapixelLabel(for: displaySize) {
            return "\(photo.format.displayName) • \(megapixelLabel)"
        }

        if let aspectRatioLabel = aspectRatioLabel(for: displaySize) {
            return "\(photo.format.displayName) • \(aspectRatioLabel)"
        }

        if let megapixelLabel = megapixelLabel(for: displaySize) {
            return "\(photo.format.displayName) • \(megapixelLabel)"
        }

        return "\(photo.format.displayName) • \(formattedByteCount(photo.byteCount))"
    }

    static func aspectRatioLabel(for displaySize: CGSize?) -> String? {
        guard let displaySize,
              displaySize.width > 0,
              displaySize.height > 0 else {
            return nil
        }

        let longSide = max(displaySize.width, displaySize.height)
        let shortSide = min(displaySize.width, displaySize.height)
        let ratio = longSide / shortSide

        if abs(ratio - (4.0 / 3.0)) < 0.04 {
            return "4:3"
        }

        if abs(ratio - (16.0 / 9.0)) < 0.04 {
            return "16:9"
        }

        if abs(ratio - 1.0) < 0.03 {
            return "1:1"
        }

        return nil
    }

    static func megapixelLabel(for displaySize: CGSize?) -> String? {
        guard let displaySize,
              displaySize.width > 0,
              displaySize.height > 0 else {
            return nil
        }

        let megapixels = displaySize.width * displaySize.height / 1_000_000

        if megapixels >= 10 {
            return "\(Int(megapixels.rounded())) MP"
        }

        return String(format: "%.1f MP", megapixels)
    }

    static func formattedByteCount(_ byteCount: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file)
    }

    static func writeShareFile(for photo: CapturedPhoto) -> URL? {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AveronPreview", isDirectory: true)
        let fileURL = directory.appendingPathComponent(photo.filename)

        do {
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
            try photo.data.write(to: fileURL, options: [.atomic])
            return fileURL
        } catch {
            return nil
        }
    }

    static func previewImage(from data: Data) -> OrientedPreviewImage? {
        guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
            return UIImage(data: data).map(OrientedPreviewImage.init(image:))
        }

        let orientation = imageOrientation(from: imageSource)
        let image = UIImage(
            cgImage: cgImage,
            scale: 1,
            orientation: orientation.uiImageOrientation
        )
        let displaySize = orientation.usesTransposedDimensions
            ? CGSize(width: cgImage.height, height: cgImage.width)
            : CGSize(width: cgImage.width, height: cgImage.height)

        return OrientedPreviewImage(image: image, displaySize: displaySize)
    }

    static func metadataDisplaySize(from data: Data) -> CGSize? {
        guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any],
              let pixelWidth = CGFloat.value(from: properties[kCGImagePropertyPixelWidth]),
              let pixelHeight = CGFloat.value(from: properties[kCGImagePropertyPixelHeight]) else {
            return nil
        }

        let orientation = imageOrientation(from: imageSource)

        if orientation.usesTransposedDimensions {
            return CGSize(width: pixelHeight, height: pixelWidth)
        }

        return CGSize(width: pixelWidth, height: pixelHeight)
    }

    static func imageOrientation(from imageSource: CGImageSource) -> CGImagePropertyOrientation {
        guard
            let properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any],
            let rawOrientation = properties[kCGImagePropertyOrientation] as? UInt32,
            let orientation = CGImagePropertyOrientation(rawValue: rawOrientation)
        else {
            return .up
        }

        return orientation
    }
}

private struct OrientedPreviewImage {
    let image: UIImage
    let displaySize: CGSize

    init(image: UIImage) {
        self.image = image
        self.displaySize = Self.displaySize(for: image)
    }

    init(image: UIImage, displaySize: CGSize) {
        self.image = image
        self.displaySize = displaySize
    }

    private static func displaySize(for image: UIImage) -> CGSize {
        let pixelSize = image.cgImage.map {
            CGSize(width: $0.width, height: $0.height)
        } ?? image.size

        if image.imageOrientation.usesTransposedDimensions {
            return CGSize(width: pixelSize.height, height: pixelSize.width)
        }

        return pixelSize
    }
}

private struct OrientationAwarePhotoImageView: UIViewRepresentable {
    let previewImage: OrientedPreviewImage

    func makeUIView(context: Context) -> OrientationAwarePhotoUIView {
        let view = OrientationAwarePhotoUIView()
        view.backgroundColor = .clear
        view.contentMode = .redraw
        view.isOpaque = false
        view.isAccessibilityElement = true
        view.accessibilityLabel = "Captured photo preview"
        return view
    }

    func updateUIView(_ uiView: OrientationAwarePhotoUIView, context: Context) {
        uiView.previewImage = previewImage
    }
}

private final class OrientationAwarePhotoUIView: UIView {
    var previewImage: OrientedPreviewImage? {
        didSet {
            setNeedsDisplay()
        }
    }

    override func draw(_ rect: CGRect) {
        guard let previewImage else { return }

        UIGraphicsGetCurrentContext()?.interpolationQuality = .high
        previewImage.image.draw(in: previewImage.displayRect(in: bounds))
    }
}

private extension OrientedPreviewImage {
    func displayRect(in bounds: CGRect) -> CGRect {
        let widthRatio = bounds.width / displaySize.width
        let heightRatio = bounds.height / displaySize.height
        let scale = min(widthRatio, heightRatio)
        let fittedSize = CGSize(
            width: displaySize.width * scale,
            height: displaySize.height * scale
        )

        return CGRect(
            x: bounds.midX - fittedSize.width / 2,
            y: bounds.midY - fittedSize.height / 2,
            width: fittedSize.width,
            height: fittedSize.height
        )
    }
}

private extension CGFloat {
    static func value(from rawValue: Any?) -> CGFloat? {
        if let value = rawValue as? CGFloat {
            return value
        }

        if let number = rawValue as? NSNumber {
            return CGFloat(truncating: number)
        }

        return nil
    }
}

private extension CapturedPhotoPreviewOrientation {
    var interfaceOrientationMask: UIInterfaceOrientationMask {
        switch self {
        case .portrait:
            return .portrait
        case .landscapeRight:
            return .landscapeRight
        }
    }
}

private extension CGImagePropertyOrientation {
    var uiImageOrientation: UIImage.Orientation {
        switch self {
        case .up:
            return .up
        case .upMirrored:
            return .upMirrored
        case .down:
            return .down
        case .downMirrored:
            return .downMirrored
        case .left:
            return .left
        case .leftMirrored:
            return .leftMirrored
        case .right:
            return .right
        case .rightMirrored:
            return .rightMirrored
        }
    }

    var usesTransposedDimensions: Bool {
        switch self {
        case .left, .leftMirrored, .right, .rightMirrored:
            return true
        case .up, .upMirrored, .down, .downMirrored:
            return false
        }
    }
}

private extension UIImage.Orientation {
    var usesTransposedDimensions: Bool {
        switch self {
        case .left, .leftMirrored, .rightMirrored, .right:
            return true
        case .up, .upMirrored, .down, .downMirrored:
            return false
        @unknown default:
            return false
        }
    }
}

#Preview {
    PhotoPreviewView(
        photo: CapturedPhoto(data: Data(), format: .jpeg),
        onClose: {}
    )
}
