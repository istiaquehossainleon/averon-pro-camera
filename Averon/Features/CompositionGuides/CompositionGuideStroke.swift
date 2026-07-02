import CoreGraphics

struct CompositionGuideStroke: Equatable {
    let elements: [CompositionGuidePathElement]
    let lineWidth: CGFloat

    init(elements: [CompositionGuidePathElement], lineWidth: CGFloat = 1) {
        self.elements = elements
        self.lineWidth = lineWidth
    }
}
