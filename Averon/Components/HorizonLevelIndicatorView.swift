import SwiftUI

struct HorizonLevelIndicatorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let state: HorizonLevelState

    var body: some View {
        if state.isAvailable {
            ZStack {
                Capsule()
                    .fill(.white.opacity(0.22))
                    .frame(width: 168, height: 2)

                HStack(spacing: 9) {
                    Capsule()
                        .frame(width: 56, height: 3)

                    Circle()
                        .frame(width: 5, height: 5)

                    Capsule()
                        .frame(width: 56, height: 3)
                }
                .foregroundStyle(indicatorColor)
                .rotationEffect(.degrees(state.rollAngleDegrees))
                .shadow(color: .black.opacity(0.35), radius: 4, x: 0, y: 2)
            }
            .frame(width: 188, height: 44)
            .background(.black.opacity(0.18))
            .clipShape(Capsule())
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: state.rollAngleDegrees)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: state.isLevel)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint("Shows whether the camera is level.")
        }
    }
}

private extension HorizonLevelIndicatorView {
    var indicatorColor: Color {
        state.isLevel ? .green : .white
    }

    var accessibilityLabel: String {
        if state.isLevel {
            return "Horizon level"
        }

        return String(format: "Horizon %.1f degrees", state.rollAngleDegrees)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        VStack(spacing: 24) {
            HorizonLevelIndicatorView(
                state: HorizonLevelState(rollAngleDegrees: 0, isAvailable: true)
            )

            HorizonLevelIndicatorView(
                state: HorizonLevelState(rollAngleDegrees: 6, isAvailable: true)
            )
        }
    }
}
