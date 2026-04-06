import Foundation

@MainActor
final class GoalsViewModel: ObservableObject {
    static let keyPrefix = "goal_"

    @Published private(set) var targets: [String: Double] = [:]

    init() {
        for cat in ExpenseCategory.allCases {
            targets[cat.rawValue] = UserDefaults.standard.double(
                forKey: Self.keyPrefix + cat.rawValue
            )
        }
    }

    func target(for category: ExpenseCategory) -> Double {
        targets[category.rawValue] ?? 0
    }

    func setTarget(_ value: Double, for category: ExpenseCategory) {
        targets[category.rawValue] = value
        UserDefaults.standard.set(value, forKey: Self.keyPrefix + category.rawValue)
    }
}
