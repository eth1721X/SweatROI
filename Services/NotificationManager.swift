import UserNotifications
import Foundation

// MARK: - NotificationManager

final class NotificationManager: NSObject {
    static let shared = NotificationManager()

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    // MARK: - Permission

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { _, _ in }
    }

    // MARK: - Renewal reminder

    /// Schedules a repeating monthly notification 2 days before the renewal date.
    /// For renewal days ≤ 2, the reminder fires on the 1st of the month (best effort).
    func scheduleRenewalReminder(
        expenseID: UUID,
        category: String,
        amount: Double,
        renewalDay: Int
    ) {
        guard UserDefaults.standard.renewalRemindersEnabled else { return }

        let notifID = renewalNotificationID(for: expenseID)
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notifID])

        let content      = UNMutableNotificationContent()
        content.title    = "Upcoming Renewal"
        content.body     = "\(category) renews in 2 days — \(amount.formatted(.currency(code: "USD")))"
        content.sound    = .default

        var components   = DateComponents()
        components.day   = max(1, renewalDay - 2)
        components.hour  = 9
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: notifID, content: content, trigger: trigger)
        )
    }

    func cancelRenewalReminder(expenseID: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(
                withIdentifiers: [renewalNotificationID(for: expenseID)]
            )
    }

    // MARK: - Over-budget warning

    /// Fires at most once per calendar month when spend reaches 90% of budget.
    func checkOverBudget(spent: Double, budget: Double) {
        guard UserDefaults.standard.budgetAlertsEnabled else { return }
        guard budget > 0, spent / budget >= 0.9 else { return }

        let cal   = Calendar.current
        let month = cal.component(.month, from: Date())
        let year  = cal.component(.year,  from: Date())
        let key   = "overBudgetSent_\(year)_\(month)"

        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)

        let pct          = Int((spent / budget) * 100)
        let content      = UNMutableNotificationContent()
        content.title    = "Budget Alert"
        content.body     = "You've used \(pct)% of your \(budget.formatted(.currency(code: "USD"))) monthly budget."
        content.sound    = .default

        UNUserNotificationCenter.current().add(
            UNNotificationRequest(
                identifier: "overBudget_\(year)_\(month)",
                content:    content,
                trigger:    UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            )
        )
    }

    // MARK: - Helpers

    private func renewalNotificationID(for id: UUID) -> String {
        "renewal_\(id.uuidString)"
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationManager: UNUserNotificationCenterDelegate {
    /// Show notifications as banners even when the app is in the foreground.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler handler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        handler([.banner, .sound])
    }
}
