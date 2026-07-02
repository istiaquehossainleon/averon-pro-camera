import Foundation

struct HorizonLevelState: Equatable, Sendable {
    static let unavailable = HorizonLevelState(
        rollAngleDegrees: 0,
        isAvailable: false
    )

    static let levelThresholdDegrees = 1.0

    let rollAngleDegrees: Double
    let isAvailable: Bool

    var isLevel: Bool {
        isAvailable && abs(rollAngleDegrees) <= Self.levelThresholdDegrees
    }
}
