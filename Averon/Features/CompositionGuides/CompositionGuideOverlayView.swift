import SwiftUI

struct CompositionGuideOverlayView: View {
    let settings: CompositionGuideSettings

    private let pathFactory = CompositionGuidePathFactory()

    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                guard let selectedGuide = settings.selectedGuide else { return }

                let strokes = pathFactory.strokes(for: selectedGuide, in: size)
                guard !strokes.isEmpty else { return }

                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.rotate(by: settings.rotation.angle)
                context.scaleBy(
                    x: settings.isFlippedHorizontally ? -1 : 1,
                    y: settings.isFlippedVertically ? -1 : 1
                )
                context.translateBy(x: -size.width / 2, y: -size.height / 2)
                context.opacity = settings.opacity

                for stroke in strokes {
                    context.stroke(
                        stroke.path,
                        with: .color(settings.color.swiftUIColor),
                        lineWidth: stroke.lineWidth
                    )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private extension CompositionGuideStroke {
    var path: Path {
        var path = Path()

        for element in elements {
            switch element {
            case .move(let point):
                path.move(to: point)
            case .line(let point):
                path.addLine(to: point)
            case .quadCurve(let point, let control):
                path.addQuadCurve(to: point, control: control)
            case .curve(let point, let control1, let control2):
                path.addCurve(to: point, control1: control1, control2: control2)
            case .closeSubpath:
                path.closeSubpath()
            }
        }

        return path
    }
}

private extension CompositionGuideColor {
    var swiftUIColor: Color {
        switch self {
        case .white:
            return .white
        case .yellow:
            return .yellow
        }
    }
}

private extension CompositionGuideRotation {
    var angle: Angle {
        .degrees(Double(rawValue))
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        CompositionGuideOverlayView(settings: CompositionGuideSettings())
    }
}
