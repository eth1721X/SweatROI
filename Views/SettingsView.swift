import SwiftUI
import CoreData

struct SettingsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var store: StoreManager
    @AppStorage(UserDefaultsKeys.monthlyBudget)           private var monthlyBudget: Double = 100
    @AppStorage(UserDefaultsKeys.workoutsPerMonth)        private var workoutsPerMonth: Int  = 12
    @AppStorage(UserDefaultsKeys.budgetAlertsEnabled)     private var budgetAlerts     = true
    @AppStorage(UserDefaultsKeys.renewalRemindersEnabled) private var renewalReminders = true
    @AppStorage(UserDefaultsKeys.currencyCode)            private var currencyCode     = "USD"

    @State private var budgetText:   String = ""
    @State private var showPaywall   = false
    @State private var showResetAlert = false
    @FocusState private var budgetFocused: Bool

    private let currencies = ["USD", "EUR", "GBP", "CAD", "AUD"]

    var body: some View {
        NavigationStack {
            List {
                // MARK: - Pro banner
                if !store.isPro {
                    Section {
                        Button { showPaywall = true } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle().fill(Color.accent.opacity(0.15)).frame(width: 40, height: 40)
                                    Image(systemName: "crown.fill")
                                        .font(.body).foregroundStyle(Color.accent)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Upgrade to Pro")
                                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.accent)
                                    Text("Unlimited expenses, goals, notifications & recap")
                                        .font(.caption).foregroundStyle(.white.opacity(0.45))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption).foregroundStyle(.white.opacity(0.3))
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .listRowBackground(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.accent.opacity(0.08))
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color.accent.opacity(0.25), lineWidth: 1))
                            .padding(.vertical, 2)
                    )
                    .listRowSeparator(.hidden)
                }

                // MARK: - Budget
                Section {
                    HStack {
                        Text("Monthly Budget").foregroundStyle(.white)
                        Spacer()
                        HStack(spacing: 2) {
                            Text(currencySymbol).foregroundStyle(.white.opacity(0.45)).font(.subheadline)
                            TextField("100", text: $budgetText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .foregroundStyle(Color.accent)
                                .font(.subheadline.bold())
                                .frame(width: 70)
                                .focused($budgetFocused)
                                .onChange(of: budgetText) { _, v in
                                    if let n = Double(v) { monthlyBudget = n }
                                }
                        }
                    }

                    HStack {
                        Text("Workouts / month").foregroundStyle(.white)
                        Spacer()
                        Stepper("\(workoutsPerMonth)", value: $workoutsPerMonth, in: 1...31)
                            .foregroundStyle(Color.accent).fixedSize()
                    }
                } header: { sectionHeader("Budget") }
                .listRowBackground(Color.surface)
                .listRowSeparatorTint(Color.white.opacity(0.08))

                // MARK: - Currency
                Section {
                    Picker(selection: $currencyCode) {
                        ForEach(currencies, id: \.self) { code in
                            Text("\(code) \(symbol(for: code))").tag(code)
                        }
                    } label: {
                        Text("Currency").foregroundStyle(.white)
                    }
                    .tint(Color.accent)
                } header: { sectionHeader("Currency") }
                .listRowBackground(Color.surface)
                .listRowSeparatorTint(Color.white.opacity(0.08))

                // MARK: - Notifications
                Section {
                    Toggle(isOn: $budgetAlerts) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Budget Alerts").foregroundStyle(.white)
                                if !store.isPro { proTag }
                            }
                            Text("Notify when 90% of budget is used")
                                .font(.caption).foregroundStyle(.white.opacity(0.4))
                        }
                    }
                    .tint(Color.accent)
                    .disabled(!store.isPro)
                    .opacity(store.isPro ? 1 : 0.5)

                    Toggle(isOn: $renewalReminders) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("Renewal Reminders").foregroundStyle(.white)
                                if !store.isPro { proTag }
                            }
                            Text("2-day heads-up for recurring expenses")
                                .font(.caption).foregroundStyle(.white.opacity(0.4))
                        }
                    }
                    .tint(Color.accent)
                    .disabled(!store.isPro)
                    .opacity(store.isPro ? 1 : 0.5)
                } header: { sectionHeader("Notifications") }
                .listRowBackground(Color.surface)
                .listRowSeparatorTint(Color.white.opacity(0.08))

                // MARK: - Year Recap
                Section {
                    if store.isPro {
                        NavigationLink {
                            YearRecapView()
                        } label: {
                            recapRowLabel
                        }
                    } else {
                        Button { showPaywall = true } label: {
                            HStack {
                                recapRowLabel
                                Spacer()
                                proTag
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } header: { sectionHeader("Year in Review") }
                .listRowBackground(Color.surface)
                .listRowSeparatorTint(Color.white.opacity(0.08))

                // MARK: - Data
                Section {
                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundStyle(.red.opacity(0.8))
                                .frame(width: 24)
                            Text("Erase All Data")
                                .foregroundStyle(.red.opacity(0.8))
                        }
                    }
                } header: { sectionHeader("Data") }
                .listRowBackground(Color.surface)
                .listRowSeparatorTint(Color.white.opacity(0.08))
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Settings")
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { budgetFocused = false }.foregroundStyle(Color.accent)
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .alert("Erase All Data?", isPresented: $showResetAlert) {
                Button("Erase", role: .destructive) { eraseAllData() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete all logged expenses and spending goals. This cannot be undone.")
            }
        }
        .onAppear {
            budgetText = monthlyBudget > 0 ? String(Int(monthlyBudget)) : ""
        }
    }

    // MARK: - Reset

    private func eraseAllData() {
        // Delete all Expense Core Data records
        let fetch = NSFetchRequest<NSFetchRequestResult>(entityName: "Expense")
        let delete = NSBatchDeleteRequest(fetchRequest: fetch)
        try? viewContext.execute(delete)
        viewContext.reset()

        // Remove all goal targets from UserDefaults
        let defaults = UserDefaults.standard
        for cat in ExpenseCategory.allCases {
            defaults.removeObject(forKey: "goal_\(cat.rawValue)")
        }

        HapticManager.notification(.warning)
    }

    // MARK: - Shared sub-views

    private var recapRowLabel: some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar.badge.clock")
                .foregroundStyle(store.isPro ? Color.accent : .white.opacity(0.35))
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(Calendar.current.component(.year, from: Date())) Year Recap")
                    .foregroundStyle(store.isPro ? .white : .white.opacity(0.5))
                Text("Annual fitness spend summary")
                    .font(.caption).foregroundStyle(.white.opacity(0.4))
            }
        }
    }

    private var proTag: some View {
        HStack(spacing: 3) {
            Image(systemName: "lock.fill").font(.system(size: 8))
            Text("Pro").font(.system(size: 9, weight: .bold))
        }
        .foregroundStyle(Color.appBackground)
        .padding(.horizontal, 6).padding(.vertical, 3)
        .background(Color.accent.opacity(0.75), in: Capsule())
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.45))
            .textCase(.uppercase)
            .kerning(0.6)
    }

    // MARK: - Currency helpers

    private var currencySymbol: String { symbol(for: currencyCode) }

    private func symbol(for code: String) -> String {
        let locale = Locale.availableIdentifiers
            .map { Locale(identifier: $0) }
            .first { $0.currency?.identifier == code }
        return locale?.currencySymbol ?? code
    }
}

#Preview {
    SettingsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .environmentObject(StoreManager.shared)
}
