import SwiftUI
import CoreData

struct HomeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @AppStorage(UserDefaultsKeys.monthlyBudget)  private var monthlyBudget: Double = 100
    @AppStorage(UserDefaultsKeys.selectedSport)   private var selectedSport: String = "Gym"
    @AppStorage(UserDefaultsKeys.currencyCode)    private var currencyCode: String  = "USD"

    @FetchRequest private var monthExpenses: FetchedResults<Expense>

    init() {
        let (start, end) = Self.currentMonthBounds()
        _monthExpenses = FetchRequest<Expense>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Expense.date, ascending: false)],
            predicate: NSPredicate(format: "date >= %@ AND date < %@", start as CVarArg, end as CVarArg),
            animation: .default
        )
    }

    // MARK: - Computed metrics

    private var totalSpent: Double    { monthExpenses.reduce(0) { $0 + $1.amount } }
    private var remaining: Double     { monthlyBudget - totalSpent }
    private var costPerWorkout: Double {
        monthExpenses.isEmpty ? 0 : totalSpent / Double(monthExpenses.count)
    }
    private var progress: Double {
        monthlyBudget > 0 ? min(totalSpent / monthlyBudget, 1.0) : 0
    }
    private var progressColor: Color {
        if progress < 0.75 { return Color.accent }
        if progress < 1.0  { return .orange }
        return .red
    }
    private func fmt(_ amount: Double) -> String {
        amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "Good morning" }
        if h < 17 { return "Good afternoon" }
        return "Good evening"
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    greetingSection
                    metricsRow
                    budgetCard
                    expensesSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Sections

    private var greetingSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.45))
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(selectedSport)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                Text("Athlete")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .padding(.top, 12)
    }

    private var metricsRow: some View {
        HStack(spacing: 10) {
            MetricCard(
                title: "Spent",
                value: totalSpent.formatted(.currency(code: currencyCode).precision(.fractionLength(0))),
                valueColor: Color.accent
            )
            MetricCard(
                title: "Remaining",
                value: remaining.formatted(.currency(code: currencyCode).precision(.fractionLength(0))),
                valueColor: remaining >= 0 ? Color.moneyGreen : .red
            )
            MetricCard(
                title: "Per Workout",
                value: monthExpenses.isEmpty
                    ? "--"
                    : costPerWorkout.formatted(.currency(code: currencyCode).precision(.fractionLength(0))),
                valueColor: .white
            )
        }
    }

    private var budgetCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Monthly Budget")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text(
                    "\(totalSpent.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))) of " +
                    "\(monthlyBudget.formatted(.currency(code: currencyCode).precision(.fractionLength(0))))"
                )
                .font(.caption)
                .foregroundStyle(.white.opacity(0.4))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(progressColor)
                        .frame(width: geo.size.width * progress)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: progress)
                }
                .frame(height: 10)
            }
            .frame(height: 10)

            Group {
                if remaining < 0 {
                    Text("Over budget by \(abs(remaining).formatted(.currency(code: currencyCode).precision(.fractionLength(0))))")
                        .foregroundStyle(.red.opacity(0.9))
                } else {
                    Text("\(Int((1 - progress) * 100))% of budget remaining")
                        .foregroundStyle(.white.opacity(0.38))
                }
            }
            .font(.caption)
        }
        .padding(16)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private var expensesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This Month")
                .font(.headline)
                .foregroundStyle(.white)

            if monthExpenses.isEmpty {
                emptyState
            } else {
                VStack(spacing: 8) {
                    ForEach(monthExpenses) { expense in
                        ExpenseRow(expense: expense, currencyCode: currencyCode)
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray.fill")
                .font(.system(size: 36))
                .foregroundStyle(.white.opacity(0.1))
            Text("No expenses yet")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.28))
            Text("Tap Log to record your first expense")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.18))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 52)
    }

    private static func currentMonthBounds() -> (Date, Date) {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let end   = cal.date(byAdding: .month, value: 1, to: start)!
        return (start, end)
    }
}

// MARK: - MetricCard

private struct MetricCard: View {
    let title: String
    let value: String
    let valueColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.4))
                .textCase(.uppercase)
                .kerning(0.4)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(valueColor)
                .minimumScaleFactor(0.55)
                .lineLimit(1)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3), value: value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - ExpenseRow

private struct ExpenseRow: View {
    let expense: Expense
    var currencyCode: String = "USD"

    private var category: ExpenseCategory? {
        ExpenseCategory(rawValue: expense.category ?? "")
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.surfaceElevated)
                    .frame(width: 44, height: 44)
                Image(systemName: category?.systemImage ?? "dollarsign")
                    .font(.body)
                    .foregroundStyle(Color.accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.category ?? "Expense")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                if let note = expense.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.38))
                        .lineLimit(1)
                } else {
                    Text((expense.date ?? Date()).relativeDisplay)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.38))
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(expense.amount.formatted(.currency(code: currencyCode)))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if expense.note != nil && !(expense.note!.isEmpty) {
                    Text((expense.date ?? Date()).relativeDisplay)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.3))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Date display helper

extension Date {
    var relativeDisplay: String {
        if Calendar.current.isDateInToday(self)     { return "Today" }
        if Calendar.current.isDateInYesterday(self) { return "Yesterday" }
        return formatted(.dateTime.month(.abbreviated).day())
    }
}
