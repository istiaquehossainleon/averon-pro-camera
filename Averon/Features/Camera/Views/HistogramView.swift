import SwiftUI

struct HistogramView: View {
    let histogram: LuminanceHistogram

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("LUMA")
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(.white.opacity(0.72))

            Canvas { context, size in
                guard !histogram.bins.isEmpty else { return }

                let barWidth = size.width / CGFloat(histogram.bins.count)

                for (index, value) in histogram.bins.enumerated() {
                    let normalizedValue = min(max(value, 0), 1)
                    let barHeight = max(1, size.height * normalizedValue)
                    let xPosition = CGFloat(index) * barWidth
                    let rect = CGRect(
                        x: xPosition,
                        y: size.height - barHeight,
                        width: max(1, barWidth - 1),
                        height: barHeight
                    )

                    context.fill(
                        Path(rect),
                        with: .color(.white.opacity(0.82))
                    )
                }

                let baseline = Path { path in
                    path.move(to: CGPoint(x: 0, y: size.height - 0.5))
                    path.addLine(to: CGPoint(x: size.width, y: size.height - 0.5))
                }

                context.stroke(
                    baseline,
                    with: .color(.white.opacity(0.26)),
                    lineWidth: 1
                )
            }
            .frame(height: 54)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 154)
        .background(.black.opacity(0.48))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        }
        .accessibilityLabel("Luminance histogram")
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        HistogramView(
            histogram: LuminanceHistogram(
                bins: (0..<64).map { index in
                    Double((index % 16) + 1) / 16.0
                }
            )
        )
    }
}
