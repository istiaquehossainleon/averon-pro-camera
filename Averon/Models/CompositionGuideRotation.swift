enum CompositionGuideRotation: Int, CaseIterable, Equatable, Identifiable {
    case degrees0 = 0
    case degrees90 = 90
    case degrees180 = 180
    case degrees270 = 270

    var id: Int {
        rawValue
    }

    var displayName: String {
        "\(rawValue)°"
    }
}
