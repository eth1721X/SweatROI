import SwiftUI

struct SplashView: View {
    @AppStorage(UserDefaultsKeys.hasSeenSplash) private var hasSeenSplash = false

    @State private var logoScale:   Double = 0.6
    @State private var logoOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var glowOpacity: Double = 0

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            // Soft radial glow behind the crown
            RadialGradient(
                colors: [Color.accent.opacity(0.18 * glowOpacity), .clear],
                center: .center,
                startRadius: 10,
                endRadius: 180
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.accent.opacity(0.12))
                        .frame(width: 90, height: 90)

                    Image(systemName: "crown.fill")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundStyle(Color.accent)
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                VStack(spacing: 4) {
                    Text("SweatROI")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Know your sweat's worth.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.38))
                }
                .opacity(textOpacity)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) {
                logoScale   = 1.0
                logoOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.4).delay(0.3)) {
                glowOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.35).delay(0.45)) {
                textOpacity = 1.0
            }
            // Dismiss after 2 s
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.3)) {
                    hasSeenSplash = true
                }
            }
        }
    }
}

#Preview { SplashView() }
