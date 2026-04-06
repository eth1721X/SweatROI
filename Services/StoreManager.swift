import StoreKit
import Foundation

@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    @Published private(set) var products:      [Product] = []
    @Published private(set) var isPro:         Bool      = false
    @Published private(set) var isPurchasing:  Bool      = false
    @Published var purchaseError: String?

    static let monthlyID = "sweatroi_pro_monthly"
    static let yearlyID  = "sweatroi_pro_yearly"

    // Free-tier hard limits
    static let maxFreeExpenses = 10
    static let maxFreeGoals    = 1

    private var transactionListener: Task<Void, Error>?

    private init() {
        transactionListener = listenForTransactions()
        Task {
            await loadProducts()
            await refreshStatus()
        }
    }

    deinit { transactionListener?.cancel() }

    // MARK: - Products

    func loadProducts() async {
        guard let loaded = try? await Product.products(for: [Self.monthlyID, Self.yearlyID]) else {
            return
        }
        products = loaded.sorted { $0.price < $1.price }
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async {
        isPurchasing  = true
        purchaseError = nil
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let tx = try checkVerified(verification)
                await refreshStatus()
                await tx.finish()
            case .userCancelled, .pending: break
            @unknown default: break
            }
        } catch let skError as StoreKitError {
            switch skError {
            case .networkError:
                purchaseError = "No internet connection. Please check your network and try again."
            case .notAvailableInStorefront:
                purchaseError = "This product is not available in your region."
            default:
                purchaseError = skError.localizedDescription
            }
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    // MARK: - Restore

    func restore() async {
        isPurchasing  = true
        purchaseError = nil
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshStatus()
        } catch let skError as StoreKitError {
            if case .networkError = skError {
                purchaseError = "No internet connection. Please check your network and try again."
            } else {
                purchaseError = skError.localizedDescription
            }
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    // MARK: - Entitlement status

    func refreshStatus() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, tx.revocationDate == nil {
                active = true
            }
        }
        isPro = active
    }

    // MARK: - Convenience

    var monthlyProduct: Product? { products.first { $0.id == Self.monthlyID } }
    var yearlyProduct:  Product? { products.first { $0.id == Self.yearlyID  } }

    /// Approximate savings percentage of yearly vs 12 × monthly (fallback: 42%).
    var yearlySavingsPct: Int {
        guard let m = monthlyProduct, let y = yearlyProduct, m.price > 0 else { return 42 }
        let annual  = m.price * 12
        let savings = (annual - y.price) / annual
        return max(0, Int((savings * 100).rounded()))
    }

    // MARK: - Helpers

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let v):       return v
        case .unverified(_, let e):  throw e
        }
    }

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await self?.refreshStatus()
                    await tx.finish()
                }
            }
        }
    }
}
