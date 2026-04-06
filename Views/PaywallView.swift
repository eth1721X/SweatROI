import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss

    @State private var selectedID  = StoreManager.yearlyID
    @State private var showError   = false

    private let features: [(icon: String, text: String)] = [
        ("infinity",                    "Unlimited expense logging"),
        ("target",                      "Unlimited spending goals"),
        ("bell.badge.fill",             "Budget & renewal notifications"),
        ("calendar.badge.clock",        "Year Recap + shareable card"),
        ("sparkles",                    "All future Pro features"),
    ]

    private var selectedProduct: StoreKit.Product? {
        store.products.first { $0.id == selectedID }
    }

    private var ctaLabel: String {
        guard let p = selectedProduct else { return "Start Pro" }
        let period = selectedID == StoreManager.monthlyID ? "month" : "year"
        return "Start Pro — \(p.displayPrice)/\(period)"
    }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    dismissButton
                    heroSection
                    featuresSection
                    planSelector
                    ctaSection
                    footerSection
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .onChange(of: store.purchaseError) { _, error in
            showError = error != nil
        }
        .alert("Purchase Failed", isPresented: $showError) {
            Button("OK") { store.purchaseError = nil }
        } message: {
            Text(store.purchaseError ?? "")
        }
    }

    // MARK: - Dismiss

    private var dismissButton: some View {
        HStack {
            Spacer()
            Button {
                HapticManager.impact(.light)
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(10)
                    .background(Color.surface, in: Circle())
            }
        }
        .padding(.top, 16)
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.accent.opacity(0.12))
                    .frame(width: 72, height: 72)
                Image(systemName: "crown.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(Color.accent)
            }

            Text("SweatROI Pro")
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(Color.accent)

            Text("Know exactly what your fitness costs.\nUnlock the full picture.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.top, 8)
        .padding(.bottom, 32)
    }

    // MARK: - Features

    private var featuresSection: some View {
        VStack(spacing: 0) {
            ForEach(features.indices, id: \.self) { i in
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.accent.opacity(0.15))
                            .frame(width: 32, height: 32)
                        Image(systemName: features[i].icon)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.accent)
                    }

                    Text(features[i].text)
                        .font(.subheadline)
                        .foregroundStyle(.white)

                    Spacer()

                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.moneyGreen)
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 16)

                if i < features.count - 1 {
                    Divider()
                        .background(Color.white.opacity(0.07))
                        .padding(.horizontal, 16)
                }
            }
        }
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        .padding(.bottom, 28)
    }

    // MARK: - Plan selector

    private var planSelector: some View {
        HStack(spacing: 12) {
            planCard(
                id:       StoreManager.monthlyID,
                title:    "Monthly",
                price:    store.monthlyProduct?.displayPrice ?? "$4.99",
                period:   "per month",
                badge:    nil
            )
            planCard(
                id:       StoreManager.yearlyID,
                title:    "Yearly",
                price:    store.yearlyProduct?.displayPrice ?? "$34.99",
                period:   "per year",
                badge:    "Save \(store.yearlySavingsPct)%"
            )
        }
        .padding(.bottom, 20)
    }

    private func planCard(
        id: String, title: String, price: String, period: String, badge: String?
    ) -> some View {
        let selected = selectedID == id

        return Button {
            withAnimation(.spring(response: 0.25)) { selectedID = id }
        } label: {
            VStack(spacing: 6) {
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.appBackground)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.accent, in: Capsule())
                } else {
                    Spacer().frame(height: 20)
                }

                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(selected ? Color.accent : .white.opacity(0.7))

                Text(price)
                    .font(.title3.bold())
                    .foregroundStyle(selected ? .white : .white.opacity(0.5))

                Text(period)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.35))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(selected ? Color.accent.opacity(0.12) : Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(
                                selected ? Color.accent : Color.white.opacity(0.1),
                                lineWidth: selected ? 1.5 : 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - CTA

    private var ctaSection: some View {
        VStack(spacing: 14) {
            if store.products.isEmpty && !store.isPurchasing {
                // Offline / loading state
                VStack(spacing: 8) {
                    ProgressView()
                        .tint(Color.accent)
                    Text("Loading pricing…")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.35))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))

                Button {
                    Task { await store.loadProducts() }
                } label: {
                    Text("Retry")
                        .font(.caption.bold())
                        .foregroundStyle(Color.accent)
                }
            } else {
                Button {
                    Task {
                        if let product = selectedProduct {
                            await store.purchase(product)
                            if store.isPro { dismiss() }
                        }
                    }
                } label: {
                    ZStack {
                        if store.isPurchasing {
                            ProgressView().tint(Color.appBackground)
                        } else {
                            Text(ctaLabel)
                                .font(.headline)
                                .foregroundStyle(Color.appBackground)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(Color.accent, in: RoundedRectangle(cornerRadius: 14))
                }
                .disabled(store.isPurchasing)
            }

            Text(selectedID == StoreManager.yearlyID
                 ? "Billed annually. Cancel anytime."
                 : "Billed monthly. Cancel anytime.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.bottom, 20)
    }

    // MARK: - Footer

    private var footerSection: some View {
        VStack(spacing: 16) {
            Button {
                Task { await store.restore() }
            } label: {
                Text("Restore Purchases")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.45))
                    .underline()
            }
            .disabled(store.isPurchasing)

            Button {
                HapticManager.impact(.light)
                dismiss()
            } label: {
                Text("Continue with free plan")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.22))
            }
        }
    }
}

#Preview {
    PaywallView()
        .environmentObject(StoreManager.shared)
}
