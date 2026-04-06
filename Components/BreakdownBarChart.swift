import SwiftUI

struct BreakdownBarChart: View {
    let breakdown: [(category: ExpenseCategory, annualAmount: Double)]

    @State private var animationProgress: [Double]

    init(breakdown: [(category: ExpenseCategory, annualAmount: Double)]) {
        self.breakdown = breakdown
        self._animationProgress = State(initialValue: Array(repeating: 0, count: breakdown.count))
    }

    private var maxAmount: Double {
        breakdown.map(\.annualAmount).max() ?? 1
    }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(breakdown.indices, id: \.self) { index in
                let item = breakdown[index]
                HStack(spacing: 10) {
                    Text(item.category.rawValue)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 96, alignment: .leading)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 5)
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 22)

                            RoundedRectangle(cornerRadius: 5)
                                .fill(barColor(for: item.category))
                                .frame(
                                    width: max(4, geo.size.width * animationProgress[index]),
                                    height: 22
                                )
                        }
                    }
                    .frame(height: 22)

                    Text(item.annualAmount.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: 54, alignment: .trailing)
                }
            }
        }
        .onAppear {
            for index in breakdown.indices {
                let ratio = breakdown[index].annualAmount / maxAmount
                withAnimation(.easeOut(duration: 0.55).delay(Double(index) * 0.08)) {
                    animationProgress[index] = ratio
                }
            }
        }
    }

    private func barColor(for category: ExpenseCategory) -> Color {
        switch category {
        case .gym:         return Color.accent
        case .supplements: return Color.moneyGreen
        case .gear:        return Color(hex: "#4A9EFF")
        case .coaching:    return Color(hex: "#C77DFF")
        case .raceEntry:   return Color(hex: "#FF6B6B")
        }
    }
}
