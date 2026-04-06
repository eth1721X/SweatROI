import SwiftUI

struct OnboardingScreen1View: View {
    @AppStorage(UserDefaultsKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @ObservedObject var viewModel: OnboardingViewModel
    let onNext: () -> Void

    @State private var budgetDragActive = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 32) {
                header
                sportSection
                budgetSection
                spendSection
                nextButton
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                PageDots(current: 0, total: 2)
                Spacer()
                Button("Skip") {
                    viewModel.save()
                    hasCompletedOnboarding = true
                }
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.38))
            }
            Text("Let's set you up")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(.white)
            Text("Three quick questions.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    // MARK: - Q1: Sport

    private var sportSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            questionLabel("What sport do you mainly do?")

            let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(Sport.allCases) { sport in
                    SportChip(
                        sport: sport,
                        isSelected: viewModel.selectedSport == sport
                    ) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            viewModel.selectedSport = sport
                        }
                    }
                }
            }
        }
    }

    // MARK: - Q2: Budget

    private var budgetSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            questionLabel("What is your monthly fitness budget?")

            VStack(spacing: 12) {
                Text(viewModel.monthlyBudget.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(Color.accent)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3), value: viewModel.monthlyBudget)

                Slider(value: $viewModel.monthlyBudget, in: 20...500, step: 5)
                    .tint(Color.accent)

                HStack {
                    Text("$20")
                    Spacer()
                    Text("$500")
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.4))
            }
            .padding(20)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Q3: Biggest spend

    private var spendSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            questionLabel("What is your biggest spend area?")

            VStack(spacing: 8) {
                ForEach(ExpenseCategory.allCases) { cat in
                    SpendRow(
                        category: cat,
                        isSelected: viewModel.biggestSpendArea == cat
                    ) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            viewModel.biggestSpendArea = cat
                        }
                    }
                }
            }
        }
    }

    // MARK: - Next button

    private var nextButton: some View {
        Button(action: onNext) {
            Text("See My Projection")
                .font(.headline)
                .foregroundStyle(Color.appBackground)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.accent, in: RoundedRectangle(cornerRadius: 14))
        }
        .padding(.top, 8)
    }

    // MARK: - Helpers

    private func questionLabel(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(.white)
    }
}

// MARK: - Sub-components

private struct SportChip: View {
    let sport: Sport
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: sport.systemImage)
                    .font(.title3)
                Text(sport.rawValue)
                    .font(.caption.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(isSelected ? Color.accent : .white.opacity(0.6))
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accent.opacity(0.15) : Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(
                                isSelected ? Color.accent : Color.white.opacity(0.1),
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

private struct SpendRow: View {
    let category: ExpenseCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: category.systemImage)
                    .font(.body)
                    .foregroundStyle(isSelected ? Color.accent : .white.opacity(0.5))
                    .frame(width: 24)

                Text(category.rawValue)
                    .font(.body.weight(.medium))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.6))

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accent)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accent.opacity(0.12) : Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(
                                isSelected ? Color.accent.opacity(0.6) : Color.white.opacity(0.08),
                                lineWidth: 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
