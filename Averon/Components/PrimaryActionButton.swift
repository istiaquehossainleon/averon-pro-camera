import SwiftUI

struct PrimaryActionButton: View {
    let title: String
    let isLoading: Bool
    let isEnabled: Bool
    let accessibilityHint: String?
    let action: () -> Void

    init(
        title: String,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        accessibilityHint: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isLoading = isLoading
        self.isEnabled = isEnabled
        self.accessibilityHint = accessibilityHint
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.black)
                }

                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .foregroundStyle(.black)
            .background(.white)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isLoading || !isEnabled)
        .opacity(isLoading || !isEnabled ? 0.65 : 1.0)
        .accessibilityLabel(title)
        .accessibilityValue(isLoading ? "Loading" : "")
        .accessibilityHint(accessibilityHint ?? "Activates this action.")
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        PrimaryActionButton(title: "Allow Camera Access") {}
            .padding(24)
    }
}
