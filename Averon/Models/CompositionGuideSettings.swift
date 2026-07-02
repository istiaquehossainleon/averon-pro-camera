struct CompositionGuideSettings: Equatable {
    var selectedGuide: CompositionGuide?
    var color: CompositionGuideColor
    var opacity: Double
    var rotation: CompositionGuideRotation
    var isFlippedHorizontally: Bool
    var isFlippedVertically: Bool

    init(
        selectedGuide: CompositionGuide? = .ruleOfThirds,
        color: CompositionGuideColor = .white,
        opacity: Double = 0.7,
        rotation: CompositionGuideRotation = .degrees0,
        isFlippedHorizontally: Bool = false,
        isFlippedVertically: Bool = false
    ) {
        self.selectedGuide = selectedGuide
        self.color = color
        self.opacity = min(max(opacity, 0.1), 1.0)
        self.rotation = rotation
        self.isFlippedHorizontally = isFlippedHorizontally
        self.isFlippedVertically = isFlippedVertically
    }

    var isVisible: Bool {
        selectedGuide != nil
    }
}
