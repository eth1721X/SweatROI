import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "SweatROI")

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        // Enable automatic lightweight migration so new optional attributes
        // (isRecurring, renewalDay) are added to existing stores without data loss.
        if let description = container.persistentStoreDescriptions.first {
            description.shouldInferMappingModelAutomatically = true
            description.shouldMigrateStoreAutomatically      = true
        }

        container.loadPersistentStores { _, error in
            if let error {
                fatalError("Core Data store failed to load: \(error.localizedDescription)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    // MARK: - Preview helper
    static let preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let context    = controller.container.viewContext

        let sample          = Expense(context: context)
        sample.id           = UUID()
        sample.amount       = 49.99
        sample.category     = ExpenseCategory.gym.rawValue
        sample.date         = Date()
        sample.note         = "Monthly membership"
        sample.isRecurring  = true
        sample.renewalDay   = 1

        try? context.save()
        return controller
    }()
}
