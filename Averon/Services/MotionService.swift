import CoreMotion
import Foundation

final class MotionService: @unchecked Sendable {
    private let motionManager = CMMotionManager()
    private let motionQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "com.averon.motion.level"
        queue.qualityOfService = .utility
        queue.maxConcurrentOperationCount = 1
        return queue
    }()

    private var continuation: AsyncStream<HorizonLevelState>.Continuation?
    private var smoothedRollAngleDegrees = 0.0
    private var hasSmoothedValue = false

    func horizonLevelUpdates() -> AsyncStream<HorizonLevelState> {
        AsyncStream { continuation in
            self.continuation = continuation
            continuation.onTermination = { [weak self] _ in
                self?.stop()
            }

            self.start()
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
        hasSmoothedValue = false
        smoothedRollAngleDegrees = 0
    }
}

private extension MotionService {
    func start() {
        guard motionManager.isDeviceMotionAvailable else {
            continuation?.yield(.unavailable)
            return
        }

        guard !motionManager.isDeviceMotionActive else {
            return
        }

        motionManager.deviceMotionUpdateInterval = 1.0 / 20.0
        motionManager.startDeviceMotionUpdates(
            using: .xArbitraryZVertical,
            to: motionQueue
        ) { [weak self] motion, _ in
            guard let self else { return }
            guard let gravity = motion?.gravity else {
                self.continuation?.yield(.unavailable)
                return
            }

            self.continuation?.yield(self.horizonLevelState(from: gravity))
        }
    }

    func horizonLevelState(from gravity: CMAcceleration) -> HorizonLevelState {
        let horizontalGravity = hypot(gravity.x, gravity.y)

        guard horizontalGravity > 0.18 else {
            return .unavailable
        }

        let rawRollAngleDegrees = Self.rollAngleDegrees(from: gravity)
        let smoothedRollAngleDegrees = smoothedAngle(rawRollAngleDegrees)

        return HorizonLevelState(
            rollAngleDegrees: abs(smoothedRollAngleDegrees) < 0.05 ? 0 : smoothedRollAngleDegrees,
            isAvailable: true
        )
    }

    func smoothedAngle(_ angle: Double) -> Double {
        guard hasSmoothedValue else {
            hasSmoothedValue = true
            smoothedRollAngleDegrees = angle
            return angle
        }

        let smoothingFactor = 0.18
        smoothedRollAngleDegrees += (angle - smoothedRollAngleDegrees) * smoothingFactor
        return smoothedRollAngleDegrees
    }

    static func rollAngleDegrees(from gravity: CMAcceleration) -> Double {
        let rawAngleDegrees = atan2(gravity.x, -gravity.y) * 180.0 / .pi
        let nearestRightAngle = (rawAngleDegrees / 90.0).rounded() * 90.0
        return normalizedDegrees(rawAngleDegrees - nearestRightAngle)
    }

    static func normalizedDegrees(_ degrees: Double) -> Double {
        var normalizedDegrees = degrees

        while normalizedDegrees > 45 {
            normalizedDegrees -= 90
        }

        while normalizedDegrees < -45 {
            normalizedDegrees += 90
        }

        return normalizedDegrees
    }
}
