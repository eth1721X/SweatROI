import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var monthlyBudget: Double {
        didSet { UserDefaults.standard.monthlyBudget = monthlyBudget }
    }

    @Published var workoutsPerMonth: Int {
        didSet { UserDefaults.standard.workoutsPerMonth = workoutsPerMonth }
    }

    init() {
        monthlyBudget    = UserDefaults.standard.monthlyBudget
        workoutsPerMonth = UserDefaults.standard.workoutsPerMonth
    }
}
