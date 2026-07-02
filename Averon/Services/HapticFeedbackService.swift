import UIKit

@MainActor
final class HapticFeedbackService {
    private let shutterGenerator = UIImpactFeedbackGenerator(style: .light)
    private let levelGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let selectionGenerator = UISelectionFeedbackGenerator()

    func prepare() {
        shutterGenerator.prepare()
        levelGenerator.prepare()
        selectionGenerator.prepare()
    }

    func playShutterPress() {
        shutterGenerator.impactOccurred(intensity: 0.65)
        shutterGenerator.prepare()
    }

    func playLevelAligned() {
        levelGenerator.impactOccurred(intensity: 0.45)
        levelGenerator.prepare()
    }

    func playSelectionChanged() {
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }
}
