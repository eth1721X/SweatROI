import Foundation
import CoreData

@MainActor
final class StatsViewModel: ObservableObject {
    @Published var expensesByCategory: [ExpenseCategory: Double] = [:]
    @Published var monthlyTotals: [Date: Double] = [:]

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func refresh() {
        // TODO: aggregate expense data for charts
    }
}
