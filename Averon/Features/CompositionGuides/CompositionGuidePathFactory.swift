import CoreGraphics
import Foundation

struct CompositionGuidePathFactory {
    func strokes(for guide: CompositionGuide, in size: CGSize) -> [CompositionGuideStroke] {
        switch guide {
        case .ruleOfThirds:
            return ruleOfThirdsStrokes(in: size)
        case .symmetry:
            return symmetryStrokes(in: size)
        case .phiGrid:
            return phiGridStrokes(in: size)
        case .fibonacciSpiral:
            return fibonacciSpiralStrokes(in: size)
        case .goldenTriangles:
            return goldenTrianglesStrokes(in: size)
        case .leadingLines:
            return leadingLinesStrokes(in: size)
        case .fillTheFrame:
            return fillTheFrameStrokes(in: size)
        case .negativeSpace:
            return negativeSpaceStrokes(in: size)
        case .leftToRightFlow:
            return leftToRightFlowStrokes(in: size)
        }
    }
}

private extension CompositionGuidePathFactory {
    var goldenRatio: CGFloat {
        1.61803398875
    }

    var goldenRatioInverse: CGFloat {
        0.61803398875
    }

    var goldenRatioRemainder: CGFloat {
        1 - goldenRatioInverse
    }

    func ruleOfThirdsStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let firstVerticalX = size.width / 3
        let secondVerticalX = size.width * 2 / 3
        let firstHorizontalY = size.height / 3
        let secondHorizontalY = size.height * 2 / 3

        return [
            verticalLine(at: firstVerticalX, height: size.height),
            verticalLine(at: secondVerticalX, height: size.height),
            horizontalLine(at: firstHorizontalY, width: size.width),
            horizontalLine(at: secondHorizontalY, width: size.width)
        ]
    }

    func symmetryStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        [
            verticalLine(at: size.width / 2, height: size.height, lineWidth: 1.2),
            horizontalLine(at: size.height / 2, width: size.width, lineWidth: 1.2)
        ]
    }

    func phiGridStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let firstVerticalX = size.width * goldenRatioRemainder
        let secondVerticalX = size.width * goldenRatioInverse
        let firstHorizontalY = size.height * goldenRatioRemainder
        let secondHorizontalY = size.height * goldenRatioInverse

        return [
            verticalLine(at: firstVerticalX, height: size.height),
            verticalLine(at: secondVerticalX, height: size.height),
            horizontalLine(at: firstHorizontalY, width: size.width),
            horizontalLine(at: secondHorizontalY, width: size.width)
        ]
    }

    func fibonacciSpiralStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        guard size.width > 2, size.height > 2 else { return [] }

        let drawingRect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
        let configuration = goldenSpiralConfiguration(for: drawingRect.size)
        let points = goldenSpiralPoints(in: drawingRect, configuration: configuration)
        guard points.count > 1 else { return [] }

        return [
            polylineStroke(points: points, lineWidth: 1.45)
        ]
    }

    func goldenTrianglesStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let topLeft = CGPoint(x: 0, y: 0)
        let topRight = CGPoint(x: size.width, y: 0)
        let bottomLeft = CGPoint(x: 0, y: size.height)
        let bottomRight = CGPoint(x: size.width, y: size.height)
        let diagonalLengthSquared = size.width * size.width + size.height * size.height

        guard diagonalLengthSquared > 0 else { return [] }

        let topRightProjection = size.width * size.width / diagonalLengthSquared
        let bottomLeftProjection = size.height * size.height / diagonalLengthSquared
        let topRightFoot = CGPoint(
            x: topRightProjection * size.width,
            y: topRightProjection * size.height
        )
        let bottomLeftFoot = CGPoint(
            x: bottomLeftProjection * size.width,
            y: bottomLeftProjection * size.height
        )

        return [
            line(from: topLeft, to: bottomRight),
            line(from: topRight, to: topRightFoot),
            line(from: bottomLeft, to: bottomLeftFoot)
        ]
    }

    func leadingLinesStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let vanishingPoint = CGPoint(x: size.width / 2, y: size.height * 0.36)

        return [
            line(from: CGPoint(x: 0, y: size.height), to: vanishingPoint),
            line(from: CGPoint(x: size.width, y: size.height), to: vanishingPoint),
            line(from: CGPoint(x: 0, y: size.height * 0.74), to: vanishingPoint),
            line(from: CGPoint(x: size.width, y: size.height * 0.74), to: vanishingPoint),
            line(from: CGPoint(x: size.width / 2, y: size.height), to: vanishingPoint, lineWidth: 0.8)
        ]
    }

    func fillTheFrameStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let inset = min(size.width, size.height) * 0.07
        let frameRect = CGRect(
            x: inset,
            y: inset,
            width: max(size.width - inset * 2, 1),
            height: max(size.height - inset * 2, 1)
        )
        let cornerLength = min(size.width, size.height) * 0.12

        return [
            cornerStroke(from: CGPoint(x: frameRect.minX, y: frameRect.minY), horizontal: cornerLength, vertical: cornerLength),
            cornerStroke(from: CGPoint(x: frameRect.maxX, y: frameRect.minY), horizontal: -cornerLength, vertical: cornerLength),
            cornerStroke(from: CGPoint(x: frameRect.minX, y: frameRect.maxY), horizontal: cornerLength, vertical: -cornerLength),
            cornerStroke(from: CGPoint(x: frameRect.maxX, y: frameRect.maxY), horizontal: -cornerLength, vertical: -cornerLength),
            rectangleStroke(frameRect, lineWidth: 0.7)
        ]
    }

    func negativeSpaceStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let dividerX = size.width * goldenRatioRemainder
        let focusRect = CGRect(
            x: size.width * 0.08,
            y: size.height * 0.36,
            width: size.width * 0.2,
            height: size.height * 0.28
        )

        return [
            verticalLine(at: dividerX, height: size.height, lineWidth: 1.2),
            rectangleStroke(focusRect, lineWidth: 1),
            line(
                from: CGPoint(x: dividerX, y: size.height * 0.5),
                to: CGPoint(x: size.width * 0.88, y: size.height * 0.5),
                lineWidth: 0.7
            )
        ]
    }

    func leftToRightFlowStrokes(in size: CGSize) -> [CompositionGuideStroke] {
        let start = CGPoint(x: size.width * 0.08, y: size.height * 0.64)
        let end = CGPoint(x: size.width * 0.9, y: size.height * 0.38)
        let control1 = CGPoint(x: size.width * 0.32, y: size.height * 0.78)
        let control2 = CGPoint(x: size.width * 0.62, y: size.height * 0.28)
        let arrowSize = min(size.width, size.height) * 0.045

        return [
            CompositionGuideStroke(elements: [
                .move(to: start),
                .curve(to: end, control1: control1, control2: control2)
            ], lineWidth: 1.4),
            line(
                from: end,
                to: CGPoint(x: end.x - arrowSize, y: end.y - arrowSize * 0.7),
                lineWidth: 1.4
            ),
            line(
                from: end,
                to: CGPoint(x: end.x - arrowSize * 0.2, y: end.y + arrowSize),
                lineWidth: 1.4
            )
        ]
    }

    func verticalLine(at xPosition: CGFloat, height: CGFloat, lineWidth: CGFloat = 1) -> CompositionGuideStroke {
        CompositionGuideStroke(elements: [
            .move(to: CGPoint(x: xPosition, y: 0)),
            .line(to: CGPoint(x: xPosition, y: height))
        ], lineWidth: lineWidth)
    }

    func horizontalLine(at yPosition: CGFloat, width: CGFloat, lineWidth: CGFloat = 1) -> CompositionGuideStroke {
        CompositionGuideStroke(elements: [
            .move(to: CGPoint(x: 0, y: yPosition)),
            .line(to: CGPoint(x: width, y: yPosition))
        ], lineWidth: lineWidth)
    }

    func line(from startPoint: CGPoint, to endPoint: CGPoint, lineWidth: CGFloat = 1) -> CompositionGuideStroke {
        CompositionGuideStroke(elements: [
            .move(to: startPoint),
            .line(to: endPoint)
        ], lineWidth: lineWidth)
    }

    func rectangleStroke(_ rect: CGRect, lineWidth: CGFloat = 1) -> CompositionGuideStroke {
        CompositionGuideStroke(elements: [
            .move(to: CGPoint(x: rect.minX, y: rect.minY)),
            .line(to: CGPoint(x: rect.maxX, y: rect.minY)),
            .line(to: CGPoint(x: rect.maxX, y: rect.maxY)),
            .line(to: CGPoint(x: rect.minX, y: rect.maxY)),
            .closeSubpath
        ], lineWidth: lineWidth)
    }

    func cornerStroke(from corner: CGPoint, horizontal: CGFloat, vertical: CGFloat) -> CompositionGuideStroke {
        CompositionGuideStroke(elements: [
            .move(to: CGPoint(x: corner.x + horizontal, y: corner.y)),
            .line(to: corner),
            .line(to: CGPoint(x: corner.x, y: corner.y + vertical))
        ], lineWidth: 1.6)
    }

    func polylineStroke(points: [CGPoint], lineWidth: CGFloat = 1) -> CompositionGuideStroke {
        guard let firstPoint = points.first else {
            return CompositionGuideStroke(elements: [])
        }

        let lineElements = points.dropFirst().map { point in
            CompositionGuidePathElement.line(to: point)
        }

        return CompositionGuideStroke(
            elements: [.move(to: firstPoint)] + lineElements,
            lineWidth: lineWidth
        )
    }

    func goldenSpiralConfiguration(for size: CGSize) -> GoldenSpiralConfiguration {
        let aspectRatio = size.width / size.height

        if aspectRatio >= 1 {
            return aspectRatio.isCloser(to: 4.0 / 3.0, than: 16.0 / 9.0)
                ? .fourThreeLandscapeGoldenSpiral
                : .sixteenNineLandscapeGoldenSpiral
        }

        return aspectRatio.isCloser(to: 3.0 / 4.0, than: 9.0 / 16.0)
            ? .fourThreePortraitGoldenSpiral
            : .sixteenNinePortraitGoldenSpiral
    }

    func goldenSpiralPoints(
        in rect: CGRect,
        configuration: GoldenSpiralConfiguration
    ) -> [CGPoint] {
        let center = CGPoint(
            x: rect.minX + rect.width * configuration.normalizedCenter.x,
            y: rect.minY + rect.height * configuration.normalizedCenter.y
        )
        let growthRate = 2 * log(goldenRatio) / CGFloat.pi
        let vectors = (0...configuration.sampleCount).map { sampleIndex in
            let progress = CGFloat(sampleIndex) / CGFloat(configuration.sampleCount)
            let theta = configuration.thetaSpan * progress
            let radius = exp(growthRate * theta)
            let angle = configuration.startAngle + theta

            return CGPoint(
                x: cos(angle) * radius,
                y: sin(angle) * radius
            )
        }
        let drawableBounds = rect.insetBy(
            dx: rect.width * configuration.horizontalPaddingRatio,
            dy: rect.height * configuration.verticalPaddingRatio
        )
        let scale = goldenSpiralScale(
            for: vectors,
            centeredAt: center,
            inside: drawableBounds
        )

        guard scale.isFinite, scale > 0 else {
            return []
        }

        return vectors.map { vector in
            CGPoint(
                x: center.x + vector.x * scale,
                y: center.y + vector.y * scale
            )
        }
    }

    func goldenSpiralScale(
        for vectors: [CGPoint],
        centeredAt center: CGPoint,
        inside bounds: CGRect
    ) -> CGFloat {
        var maximumScale = CGFloat.greatestFiniteMagnitude

        for vector in vectors {
            if vector.x > 0 {
                maximumScale = min(maximumScale, (bounds.maxX - center.x) / vector.x)
            } else if vector.x < 0 {
                maximumScale = min(maximumScale, (bounds.minX - center.x) / vector.x)
            }

            if vector.y > 0 {
                maximumScale = min(maximumScale, (bounds.maxY - center.y) / vector.y)
            } else if vector.y < 0 {
                maximumScale = min(maximumScale, (bounds.minY - center.y) / vector.y)
            }
        }

        return maximumScale
    }
}

private struct GoldenSpiralConfiguration {
    let normalizedCenter: CGPoint
    let startAngle: CGFloat
    let thetaSpan: CGFloat
    let horizontalPaddingRatio: CGFloat
    let verticalPaddingRatio: CGFloat
    let sampleCount: Int

    static let fourThreeLandscapeGoldenSpiral = GoldenSpiralConfiguration(
        normalizedCenter: CGPoint(x: 0.35, y: 0.64),
        startAngle: CGFloat.pi / 4,
        thetaSpan: CGFloat.pi * 5.85,
        horizontalPaddingRatio: 0.03,
        verticalPaddingRatio: 0.04,
        sampleCount: 300
    )

    static let fourThreePortraitGoldenSpiral = GoldenSpiralConfiguration(
        normalizedCenter: CGPoint(x: 0.62, y: 0.62),
        startAngle: -CGFloat.pi / 4,
        thetaSpan: CGFloat.pi * 5.85,
        horizontalPaddingRatio: 0.04,
        verticalPaddingRatio: 0.03,
        sampleCount: 300
    )

    static let sixteenNineLandscapeGoldenSpiral = GoldenSpiralConfiguration(
        normalizedCenter: CGPoint(x: 0.35, y: 0.64),
        startAngle: CGFloat.pi / 4,
        thetaSpan: CGFloat.pi * 5.85,
        horizontalPaddingRatio: 0.03,
        verticalPaddingRatio: 0.04,
        sampleCount: 300
    )

    static let sixteenNinePortraitGoldenSpiral = GoldenSpiralConfiguration(
        normalizedCenter: CGPoint(x: 0.62, y: 0.66),
        startAngle: -CGFloat.pi / 4,
        thetaSpan: CGFloat.pi * 5.85,
        horizontalPaddingRatio: 0.04,
        verticalPaddingRatio: 0.03,
        sampleCount: 300
    )
}

private extension CGFloat {
    func isCloser(to firstTarget: CGFloat, than secondTarget: CGFloat) -> Bool {
        abs(self - firstTarget) <= abs(self - secondTarget)
    }
}
