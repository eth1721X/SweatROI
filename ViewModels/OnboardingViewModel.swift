import Foundation
import SwiftUI

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var selectedSport: Sport = .gym
    @Published var monthlyBudget: Double = 100
    @Published var biggestSpendArea: ExpenseCategory = .gym

    // MARK: - Computed projections

    var annualProjection: Double { monthlyBudget * 12 }

    var sportAverageAnnual: Double { selectedSport.averageAnnualSpend }

    /// % difference vs sport average (positive = spending more)
    var vsAveragePercent: Double {
        guard sportAverageAnnual > 0 else { return 0 }
        return ((annualProjection - sportAverageAnnual) / sportAverageAnnual) * 100
    }

    /// Projected annual spend per category.
    /// Biggest spend area gets 40%, remaining four split 60% evenly (15% each).
    var projectedBreakdown: [(category: ExpenseCategory, annualAmount: Double)] {
        ExpenseCategory.allCases.map { cat in
            let share: Double = (cat == biggestSpendArea) ? 0.40 : 0.15
            return (cat, annualProjection * share)
        }
    }

    // MARK: - Persist

    func save() {
        let d = UserDefaults.standard
        d.set(selectedSport.rawValue,      forKey: UserDefaultsKeys.selectedSport)
        d.monthlyBudget   = monthlyBudget
        d.set(biggestSpendArea.rawValue,   forKey: UserDefaultsKeys.biggestSpendArea)
    }
}
