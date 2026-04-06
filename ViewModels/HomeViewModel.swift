import Foundation
import CoreData
import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var totalSpentThisMonth: Double = 0
    @Published var costPerWorkout: Double = 0
    @Published var budgetRemaining: Double = 0

    private let context: NSManagedObjectContext
    private let defaults = UserDefaults.standard

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func refresh() {
        // TODO: fetch and compute metrics
    }
}
