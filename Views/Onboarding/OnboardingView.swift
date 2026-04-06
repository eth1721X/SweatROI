import SwiftUI

struct OnboardingView: View {
    @StateObject private var viewModel = OnboardingViewModel()
    @State private var page: Int = 0

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            if page == 0 {
                OnboardingScreen1View(viewModel: viewModel) {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) {
                        page = 1
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal:   .move(edge: .leading).combined(with: .opacity)
                ))
            } else {
                OnboardingScreen2View(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal:   .move(edge: .leading).combined(with: .opacity)
                    ))
            }
        }
    }
}

// MARK: - Shared page-dot indicator (used by both screens)

struct PageDots: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index == current ? Color.accent : Color.white.opacity(0.2))
                    .frame(width: index == current ? 20 : 6, height: 6)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: current)
            }
        }
        .padding(.bottom, 4)
    }
}

#Preview {
    OnboardingView()
}
