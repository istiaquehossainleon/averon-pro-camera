struct LuminanceHistogram: Equatable, Sendable {
    static let empty = LuminanceHistogram(bins: Array(repeating: 0, count: 64))

    let bins: [Double]

    var isEmpty: Bool {
        bins.allSatisfy { $0 == 0 }
    }
}
