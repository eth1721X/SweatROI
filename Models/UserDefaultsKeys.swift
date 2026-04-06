import Foundation

enum UserDefaultsKeys {
    static let hasCompletedOnboarding  = "hasCompletedOnboarding"
    static let hasSeenSplash           = "hasSeenSplash"
    static let monthlyBudget           = "monthlyBudget"
    static let workoutsPerMonth        = "workoutsPerMonth"
    static let selectedSport           = "selectedSport"
    static let biggestSpendArea        = "biggestSpendArea"
    static let budgetAlertsEnabled     = "budgetAlertsEnabled"
    static let renewalRemindersEnabled = "renewalRemindersEnabled"
    static let currencyCode            = "currencyCode"
}

extension UserDefaults {
    var hasCompletedOnboarding: Bool {
        get { bool(forKey: UserDefaultsKeys.hasCompletedOnboarding) }
        set { set(newValue, forKey: UserDefaultsKeys.hasCompletedOnboarding) }
    }

    var monthlyBudget: Double {
        get { double(forKey: UserDefaultsKeys.monthlyBudget) }
        set { set(newValue, forKey: UserDefaultsKeys.monthlyBudget) }
    }

    var workoutsPerMonth: Int {
        get {
            let v = integer(forKey: UserDefaultsKeys.workoutsPerMonth)
            return v == 0 ? 12 : v
        }
        set { set(newValue, forKey: UserDefaultsKeys.workoutsPerMonth) }
    }

    // Defaults to true — only false after user explicitly disables
    var budgetAlertsEnabled: Bool {
        get { object(forKey: UserDefaultsKeys.budgetAlertsEnabled) == nil
                ? true : bool(forKey: UserDefaultsKeys.budgetAlertsEnabled) }
        set { set(newValue, forKey: UserDefaultsKeys.budgetAlertsEnabled) }
    }

    var renewalRemindersEnabled: Bool {
        get { object(forKey: UserDefaultsKeys.renewalRemindersEnabled) == nil
                ? true : bool(forKey: UserDefaultsKeys.renewalRemindersEnabled) }
        set { set(newValue, forKey: UserDefaultsKeys.renewalRemindersEnabled) }
    }
}
