import Foundation
import CoreData

@MainActor
final class LogViewModel: ObservableObject {
    @Published var amountText: String       = ""
    @Published var selectedCategory: ExpenseCategory = .gym
    @Published var date: Date               = Date()
    @Published var note: String             = ""
    @Published var isRecurring: Bool        = false
    @Published var renewalDay: Int          = 1

    var amount: Double { Double(amountText) ?? 0 }
    var isValid: Bool  { amount > 0 }

    func save(in context: NSManagedObjectContext) {
        guard isValid else { return }

        let expense          = Expense(context: context)
        expense.id           = UUID()
        expense.amount       = amount
        expense.category     = selectedCategory.rawValue
        expense.date         = date
        expense.note         = note.isEmpty ? nil : note
        expense.isRecurring  = isRecurring
        expense.renewalDay   = isRecurring ? Int16(renewalDay) : 0

        try? context.save()

        // Schedule renewal notification
        if isRecurring, let id = expense.id {
            NotificationManager.shared.scheduleRenewalReminder(
                expenseID:  id,
                category:   selectedCategory.rawValue,
                amount:     amount,
                renewalDay: renewalDay
            )
        }

        // Check whether monthly spend crossed 90% of budget
        checkOverBudget(context: context)

        reset()
    }

    func reset() {
        amountText       = ""
        selectedCategory = .gym
        date             = Date()
        note             = ""
        isRecurring      = false
        renewalDay       = 1
    }

    // MARK: - Private

    private func checkOverBudget(context: NSManagedObjectContext) {
        let budget = UserDefaults.standard.monthlyBudget
        guard budget > 0 else { return }

        let cal   = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let end   = cal.date(byAdding: .month, value: 1, to: start)!

        let req       = NSFetchRequest<Expense>(entityName: "Expense")
        req.predicate = NSPredicate(
            format: "date >= %@ AND date < %@",
            start as CVarArg, end as CVarArg
        )

        let total = ((try? context.fetch(req)) ?? []).reduce(0) { $0 + $1.amount }
        NotificationManager.shared.checkOverBudget(spent: total, budget: budget)
    }
}
