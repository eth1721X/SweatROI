import SwiftUI

struct GoalsView: View {
    @EnvironmentObject private var store: StoreManager
    @StateObject private var goalsVM = GoalsViewModel()

    @FetchRequest private var monthExpenses: FetchedResults<Expense>

    @State private var showPaywall = false

    init() {
        let cal   = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let end   = cal.date(byAdding: .month, value: 1, to: start)!
        _monthExpenses = FetchRequest<Expense>(
            sortDescriptors: [],
            predicate: NSPredicate(format: "date >= %@ AND date < %@",
                                   start as CVarArg, end as CVarArg),
            animation: .default
        )
    }

    // Number of categories the user has already set a target for
    private var goalsSet: Int {
        goalsVM.targets.values.filter { $0 > 0 }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    headerNote
                    ForEach(ExpenseCategory.allCases) { cat in
                        goalRow(for: cat)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Goals")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .foregroundStyle(Color.accent)
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    // MARK: - Header

    private var headerNote: some View {
        HStack {
            Label("Monthly spending targets", systemImage: "target")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.38))
            Spacer()
            if !store.isPro {
                Button { showPaywall = true } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill").font(.caption2)
                        Text("1 goal free · Upgrade")
                    }
                    .font(.caption.bold())
                    .foregroundStyle(Color.accent)
                }
            }
        }
        .padding(.bottom, 4)
    }

    // MARK: - Row builder

    @ViewBuilder
    private func goalRow(for cat: ExpenseCategory) -> some View {
        // A row is "locked" for free users when:
        //  • they don't have Pro
        //  • this category has no target yet (a new slot)
        //  • they've already used their 1 free goal
        let isLocked = !store.isPro
                     && goalsVM.target(for: cat) == 0
                     && goalsSet >= StoreManager.maxFreeGoals

        ZStack(alignment: .topTrailing) {
            GoalRow(
                category:       cat,
                spent:          spent(for: cat),
                target:         goalsVM.target(for: cat),
                onTargetChange: { newValue in
                    if newValue > 0, goalsVM.target(for: cat) == 0,
                       goalsSet >= StoreManager.maxFreeGoals, !store.isPro {
                        showPaywall = true
                        return
                    }
                    let wasZero = goalsVM.target(for: cat) == 0
                    goalsVM.setTarget(newValue, for: cat)
                    if newValue > 0, wasZero { HapticManager.notification(.success) }
                }
            )
            .allowsHitTesting(!isLocked)
            .opacity(isLocked ? 0.45 : 1)

            if isLocked {
                Button { showPaywall = true } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill").font(.caption2)
                        Text("Pro").font(.caption.bold())
                    }
                    .foregroundStyle(Color.appBackground)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.accent, in: Capsule())
                }
                .padding(.top, 14)
                .padding(.trailing, 14)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if isLocked { showPaywall = true } }
    }

    // MARK: - Helpers

    private func spent(for category: ExpenseCategory) -> Double {
        monthExpenses.filter { $0.category == category.rawValue }
                     .reduce(0) { $0 + $1.amount }
    }
}

// MARK: - GoalRow

private struct GoalRow: View {
    let category:       ExpenseCategory
    let spent:          Double
    let target:         Double
    let onTargetChange: (Double) -> Void

    @State private var targetText: String = ""
    @State private var barProgress: Double = 0

    private var ratio:    Double { target > 0 ? min(spent / target, 1.0) : 0 }
    private var rawRatio: Double { target > 0 ? spent / target : 0 }

    private var barColor: Color {
        if rawRatio >= 1.0 { return .red }
        if rawRatio >= 0.8 { return .orange }
        return Color.moneyGreen
    }

    var body: some View {
        VStack(spacing: 12) {
            headerRow
            progressSection
        }
        .padding(16)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        .onAppear {
            if targetText.isEmpty, target > 0 { targetText = "\(Int(target))" }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.75).delay(0.1)) {
                barProgress = 1.0
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.surfaceElevated).frame(width: 42, height: 42)
                Image(systemName: category.systemImage).font(.body).foregroundStyle(Color.accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(category.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(spent > 0
                     ? spent.formatted(.currency(code: "USD")) + " spent this month"
                     : "Nothing logged yet")
                    .font(.caption).foregroundStyle(.white.opacity(0.38))
            }

            Spacer()

            HStack(spacing: 2) {
                Text("$").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.4))
                TextField("—", text: $targetText)
                    .font(.subheadline.bold()).foregroundStyle(.white).tint(Color.accent)
                    .keyboardType(.numberPad).multilineTextAlignment(.center).frame(width: 52)
                    .onChange(of: targetText) { _, v in onTargetChange(Double(v) ?? 0) }
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(Color.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.accent.opacity(0.25), lineWidth: 1))
        }
    }

    private var progressSection: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.07))
                    Capsule()
                        .fill(target > 0 ? barColor : Color.white.opacity(0.1))
                        .frame(width: geo.size.width * ratio * barProgress)
                        .animation(.spring(response: 0.45), value: ratio)
                }
                .frame(height: 8)
            }
            .frame(height: 8)

            HStack {
                statusLabel
                Spacer()
                if target > 0 {
                    Text(spent.formatted(.currency(code: "USD").precision(.fractionLength(0)))
                         + " / "
                         + target.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.caption2).foregroundStyle(.white.opacity(0.35))
                }
            }
        }
    }

    @ViewBuilder
    private var statusLabel: some View {
        if target <= 0 {
            Text("Tap \(Image(systemName: "pencil")) to set a monthly target")
                .font(.caption2).foregroundStyle(.white.opacity(0.22))
        } else if rawRatio > 1.0 {
            Text("Over by \(abs(spent - target).formatted(.currency(code: "USD").precision(.fractionLength(0))))")
                .font(.caption2).foregroundStyle(Color.red.opacity(0.9))
        } else {
            Text("\(Int(rawRatio * 100))% of target used")
                .font(.caption2).foregroundStyle(barColor.opacity(0.9))
        }
    }
}

#Preview {
    GoalsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .environmentObject(StoreManager.shared)
}
