enum CompositionGuide: String, CaseIterable, Equatable, Identifiable {
    case ruleOfThirds
    case symmetry
    case phiGrid
    case fibonacciSpiral
    case goldenTriangles
    case leadingLines
    case fillTheFrame
    case negativeSpace
    case leftToRightFlow

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .ruleOfThirds:
            return "Rule of Thirds"
        case .symmetry:
            return "Symmetry"
        case .phiGrid:
            return "Phi Grid"
        case .fibonacciSpiral:
            return "Fibonacci Spiral"
        case .goldenTriangles:
            return "Golden Triangles"
        case .leadingLines:
            return "Leading Lines"
        case .fillTheFrame:
            return "Fill the Frame"
        case .negativeSpace:
            return "Negative Space"
        case .leftToRightFlow:
            return "Left-to-Right Flow"
        }
    }
}
