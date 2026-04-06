import SwiftUI

// MARK: - ConfettiParticle (immutable seed, position computed from elapsed time)

private struct ConfettiParticle: Identifiable {
    let id:            Int
    let startX:        Double   // 0…1 normalised
    let startY:        Double   // starts above the top
    let vx:            Double
    let vy:            Double
    let rotationSeed:  Double
    let rotationSpeed: Double
    let color:         Color
    let size:          Double
    let isCircle:      Bool
}

private let kConfettiColors: [Color] = [
    Color.accent, Color.moneyGreen, .white,
    Color(hex: "#FF6B6B"), Color(hex: "#4ECDC4"), Color(hex: "#FFE66D")
]

// MARK: - ConfettiView

struct ConfettiView: View {
    private let particles: [ConfettiParticle]
    private let startDate = Date()
    private let duration:  Double = 3.5

    init() {
        var rng = SystemRandomNumberGenerator()
        particles = (0..<85).map { i in
            ConfettiParticle(
                id:            i,
                startX:        Double.random(in: 0.05...0.95, using: &rng),
                startY:        Double.random(in: -0.20 ... -0.02, using: &rng),
                vx:            Double.random(in: -0.04...0.04,  using: &rng),
                vy:            Double.random(in:  0.15...0.40,  using: &rng),
                rotationSeed:  Double.random(in: 0...(.pi * 2), using: &rng),
                rotationSpeed: Double.random(in: -2.5...2.5,    using: &rng),
                color:         kConfettiColors.randomElement() ?? .white,
                size:          Double.random(in: 7...14, using: &rng),
                isCircle:      Bool.random(using: &rng)
            )
        }
    }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let elapsed = tl.date.timeIntervalSince(startDate)
                guard elapsed < duration else { return }

                let fade = max(0, 1.0 - (elapsed / duration))

                for p in particles {
                    let t  = elapsed
                    let px = (p.startX + p.vx * t) * size.width
                    let py = (p.startY + p.vy * t + 0.5 * 0.3 * t * t) * size.height
                    let angle = p.rotationSeed + p.rotationSpeed * t

                    let rect = CGRect(x: px - p.size / 2,
                                      y: py - p.size * 0.3,
                                      width: p.size,
                                      height: p.size * 0.55)

                    ctx.opacity = fade

                    var transform = CGAffineTransform(translationX: px, y: py)
                        .rotated(by: angle)
                        .translatedBy(x: -px, y: -py)
                    ctx.concatenate(transform)

                    if p.isCircle {
                        ctx.fill(Circle().path(in: rect), with: .color(p.color))
                    } else {
                        ctx.fill(Rectangle().path(in: rect), with: .color(p.color))
                    }

                    ctx.concatenate(transform.inverted())
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

#Preview {
    ZStack {
        Color.appBackground.ignoresSafeArea()
        ConfettiView()
    }
}
