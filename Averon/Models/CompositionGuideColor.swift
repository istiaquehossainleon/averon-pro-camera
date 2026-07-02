enum CompositionGuideColor: String, CaseIterable, Equatable, Hashable, Identifiable {
    case white
    case yellow

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .white:
            return "White"
        case .yellow:
            return "Yellow"
        }
    }
}
