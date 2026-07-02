import CoreGraphics

enum CameraAspectRatio: String, CaseIterable, Equatable, Hashable, Identifiable {
    case fourThree
    case sixteenNine

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .fourThree:
            return "4:3"
        case .sixteenNine:
            return "16:9"
        }
    }

    var portraitPreviewSize: CGSize {
        switch self {
        case .fourThree:
            return CGSize(width: 3, height: 4)
        case .sixteenNine:
            return CGSize(width: 9, height: 16)
        }
    }

    var requiresProcessedCrop: Bool {
        self == .sixteenNine
    }

    func previewSize(containedIn containerSize: CGSize) -> CGSize {
        let targetRatio = portraitPreviewSize.width / portraitPreviewSize.height
        let containerRatio = containerSize.width / containerSize.height

        if containerRatio > targetRatio {
            let height = containerSize.height
            return CGSize(width: height * targetRatio, height: height)
        }

        let width = containerSize.width
        return CGSize(width: width, height: width / targetRatio)
    }

    func targetRatio(for imageSize: CGSize) -> CGFloat {
        switch self {
        case .fourThree:
            return imageSize.width >= imageSize.height ? 4.0 / 3.0 : 3.0 / 4.0
        case .sixteenNine:
            return imageSize.width >= imageSize.height ? 16.0 / 9.0 : 9.0 / 16.0
        }
    }
}
