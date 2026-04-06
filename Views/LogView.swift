import SwiftUI

struct LogView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var store: StoreManager
    @StateObject private var viewModel = LogViewModel()

    // Used only for free-tier limit check (count all expenses)
    @FetchRequest(sortDescriptors: []) private var allExpenses: FetchedResults<Expense>

    @FocusState private var amountFocused: Bool
    @State private var showSuccess  = false
    @State private var showPaywall  = false
    @State private var showConfetti = false
    @State private var isSaving     = false

    private var isAtFreeLimit: Bool {
        !store.isPro && allExpenses.count >= StoreManager.maxFreeExpenses
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        freeUsageBar
                        amountSection
                        categorySection
                        detailsSection
                        recurringSection
                        saveButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                }

                if showSuccess  { successOverlay.zIndex(10) }
                if showConfetti { ConfettiView().zIndex(11) }
            }
            .navigationTitle("Log Expense")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { amountFocused = false }
                        .foregroundStyle(Color.accent)
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
        .contentShape(Rectangle())
        .onTapGesture { amountFocused = false }
    }

    // MARK: - Free usage bar

    @ViewBuilder
    private var freeUsageBar: some View {
        if !store.isPro {
            let used  = allExpenses.count
            let max   = StoreManager.maxFreeExpenses
            let ratio = min(Double(used) / Double(max), 1.0)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(used) / \(max) free expenses used")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                    Spacer()
                    Button("Upgrade") { showPaywall = true }
                        .font(.caption.bold())
                        .foregroundStyle(Color.accent)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.07))
                        Capsule()
                            .fill(ratio >= 1 ? Color.red : Color.accent)
                            .frame(width: geo.size.width * ratio)
                    }
                    .frame(height: 5)
                }
                .frame(height: 5)
            }
            .padding(14)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Amount

    private var amountSection: some View {
        VStack(spacing: 8) {
            Text("Amount")
                .font(.caption).textCase(.uppercase).kerning(0.8)
                .foregroundStyle(.white.opacity(0.38))

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("$")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(viewModel.amountText.isEmpty
                                     ? Color.accent.opacity(0.3) : Color.accent)

                TextField("0.00", text: $viewModel.amountText)
                    .font(.system(size: 52, weight: .bold))
                    .keyboardType(.decimalPad)
                    .tint(Color.accent)
                    .foregroundStyle(Color.accent)
                    .focused($amountFocused)
                    .fixedSize()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(amountFocused ? Color.accent.opacity(0.4) : .clear, lineWidth: 1.5)
                .animation(.easeInOut(duration: 0.2), value: amountFocused)
        )
        .contentShape(Rectangle())
        .onTapGesture { amountFocused = true }
    }

    // MARK: - Category

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Category").font(.headline).foregroundStyle(.white)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                ForEach(ExpenseCategory.allCases) { cat in
                    CategoryChip(category: cat, isSelected: viewModel.selectedCategory == cat) {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            viewModel.selectedCategory = cat
                        }
                    }
                }
            }
        }
    }

    // MARK: - Details (date + note)

    private var detailsSection: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "calendar").foregroundStyle(.white.opacity(0.45)).frame(width: 22)
                Text("Date").foregroundStyle(.white.opacity(0.7))
                Spacer()
                DatePicker("", selection: $viewModel.date, displayedComponents: .date)
                    .labelsHidden().tint(Color.accent).colorScheme(.dark)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)

            divider

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "note.text").foregroundStyle(.white.opacity(0.45))
                    .frame(width: 22).padding(.top, 2)
                TextField("Add a note (optional)", text: $viewModel.note, axis: .vertical)
                    .foregroundStyle(.white).tint(Color.accent).lineLimit(1...4)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Recurring (Pro-gated)

    private var recurringSection: some View {
        Group {
            if store.isPro {
                proRecurringSection
            } else {
                lockedRecurringSection
            }
        }
    }

    private var proRecurringSection: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "arrow.clockwise").foregroundStyle(.white.opacity(0.45)).frame(width: 22)
                Text("Recurring Expense").foregroundStyle(.white.opacity(0.7))
                Spacer()
                Toggle("", isOn: $viewModel.isRecurring.animation(.spring(response: 0.3)))
                    .tint(Color.accent)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)

            if viewModel.isRecurring {
                divider
                HStack {
                    Image(systemName: "calendar.badge.clock")
                        .foregroundStyle(Color.accent).frame(width: 22)
                    Text("Renews on the").foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Picker("Day", selection: $viewModel.renewalDay) {
                        ForEach(1...28, id: \.self) { day in
                            Text(ordinalString(day)).tag(day)
                        }
                    }
                    .pickerStyle(.menu).tint(Color.accent)
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        .clipped()
    }

    private var lockedRecurringSection: some View {
        Button { showPaywall = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "arrow.clockwise").foregroundStyle(.white.opacity(0.3)).frame(width: 22)
                Text("Recurring Expense").foregroundStyle(.white.opacity(0.3))
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "lock.fill").font(.caption2)
                    Text("Pro").font(.caption.bold())
                }
                .foregroundStyle(Color.appBackground)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Color.accent.opacity(0.7), in: Capsule())
            }
            .padding(.horizontal, 16).padding(.vertical, 16)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Save

    private var saveButton: some View {
        Button {
            if isAtFreeLimit {
                showPaywall = true
                return
            }
            guard !isSaving else { return }
            isSaving = true

            let isFirst = allExpenses.isEmpty
            amountFocused = false
            viewModel.save(in: viewContext)
            HapticManager.notification(.success)

            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { showSuccess = true }

            if isFirst {
                showConfetti = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                    withAnimation(.easeOut(duration: 0.4)) { showConfetti = false }
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                withAnimation(.easeOut(duration: 0.25)) { showSuccess = false }
                isSaving = false
            }
        } label: {
            HStack(spacing: 8) {
                if isAtFreeLimit {
                    Image(systemName: "lock.fill").font(.subheadline)
                }
                Text(isAtFreeLimit ? "Upgrade to Log More" : "Save Expense")
                    .font(.headline)
            }
            .foregroundStyle(viewModel.isValid ? Color.appBackground : .white.opacity(0.22))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(viewModel.isValid
                          ? (isAtFreeLimit ? Color.accent.opacity(0.6) : Color.accent)
                          : Color.surface)
            )
            .animation(.spring(response: 0.25), value: viewModel.isValid)
        }
        .disabled(!viewModel.isValid || isSaving)
    }

    // MARK: - Success overlay

    private var successOverlay: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 52)).foregroundStyle(Color.moneyGreen)
            Text("Expense Saved").font(.headline).foregroundStyle(.white)
        }
        .padding(36)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color.surfaceElevated.opacity(0.97)))
        .shadow(color: .black.opacity(0.5), radius: 30)
        .transition(.scale(scale: 0.8).combined(with: .opacity))
    }

    // MARK: - Helpers

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1).padding(.horizontal, 16)
    }

    private func ordinalString(_ n: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .ordinal
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }
}

// MARK: - CategoryChip

private struct CategoryChip: View {
    let category: ExpenseCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: category.systemImage).font(.title3)
                Text(category.rawValue)
                    .font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(isSelected ? Color.accent : .white.opacity(0.55))
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accent.opacity(0.15) : Color.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(
                                isSelected ? Color.accent : Color.white.opacity(0.1),
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    LogView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .environmentObject(StoreManager.shared)
}
