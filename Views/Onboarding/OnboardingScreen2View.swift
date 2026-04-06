import SwiftUI

struct OnboardingScreen2View: View {
    @ObservedObject var viewModel: OnboardingViewModel
    @AppStorage(UserDefaultsKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false

    @State private var cardVisible = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                header
                annualCard
                comparisonCard
                chartCard
                ctaButton
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)
            .padding(.bottom, 40)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                cardVisible = true
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            PageDots(current: 1, total: 2)
            Text("Your Sweat ROI")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(.white)
            Text("Here's what your \(viewModel.selectedSport.rawValue) habit really costs.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.5))
        }
        .opacity(cardVisible ? 1 : 0)
        .offset(y: cardVisible ? 0 : 16)
    }

    // MARK: - Annual projection card

    private var annualCard: some View {
        VStack(spacing: 6) {
            Text("Projected Annual Spend")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
                .textCase(.uppercase)
                .kerning(0.8)

            Text(viewModel.annualProjection.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(Color.accent)

            Text("\(viewModel.monthlyBudget.formatted(.currency(code: "USD").precision(.fractionLength(0))))/month × 12")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(Color.accent.opacity(0.25), lineWidth: 1)
                )
        )
        .opacity(cardVisible ? 1 : 0)
        .offset(y: cardVisible ? 0 : 20)
        .animation(.easeOut(duration: 0.4).delay(0.1), value: cardVisible)
    }

    // MARK: - Sport comparison card

    private var comparisonCard: some View {
        let pct = viewModel.vsAveragePercent
        let isOver = pct >= 0
        let color: Color = isOver ? Color.accent : Color.moneyGreen
        let arrow = isOver ? "arrow.up" : "arrow.down"
        let label = isOver ? "above" : "below"

        return VStack(spacing: 12) {
            HStack {
                Text("vs. Average \(viewModel.selectedSport.rawValue) Athlete")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.5))
                    .textCase(.uppercase)
                    .kerning(0.6)
                Spacer()
            }

            HStack(alignment: .bottom, spacing: 8) {
                Image(systemName: arrow)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(color)

                Text("\(abs(pct), specifier: "%.0f")% \(label) average")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)

                Spacer()
            }

            HStack(spacing: 0) {
                Text("Average: ")
                    .foregroundStyle(.white.opacity(0.5))
                Text(viewModel.sportAverageAnnual.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                    .foregroundStyle(.white)
                Text(" / year")
                    .foregroundStyle(.white.opacity(0.5))
            }
            .font(.caption)
        }
        .padding(20)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        .opacity(cardVisible ? 1 : 0)
        .offset(y: cardVisible ? 0 : 20)
        .animation(.easeOut(duration: 0.4).delay(0.2), value: cardVisible)
    }

    // MARK: - Breakdown chart card

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Projected Breakdown")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.5))
                .textCase(.uppercase)
                .kerning(0.6)

            BreakdownBarChart(breakdown: viewModel.projectedBreakdown)
        }
        .padding(20)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        .opacity(cardVisible ? 1 : 0)
        .offset(y: cardVisible ? 0 : 20)
        .animation(.easeOut(duration: 0.4).delay(0.3), value: cardVisible)
    }

    // MARK: - CTA

    private var ctaButton: some View {
        Button {
            viewModel.save()
            hasCompletedOnboarding = true
        } label: {
            HStack(spacing: 8) {
                Text("Let's track it")
                    .font(.headline)
                Image(systemName: "arrow.right")
                    .font(.headline)
            }
            .foregroundStyle(Color.appBackground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.accent, in: RoundedRectangle(cornerRadius: 14))
        }
        .opacity(cardVisible ? 1 : 0)
        .animation(.easeOut(duration: 0.4).delay(0.4), value: cardVisible)
    }
}
