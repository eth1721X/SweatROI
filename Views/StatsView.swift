import SwiftUI
import Charts

struct StatsView: View {
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Expense.date, ascending: true)],
        animation: .default
    ) private var allExpenses: FetchedResults<Expense>

    @AppStorage(UserDefaultsKeys.currencyCode) private var currencyCode: String = "USD"
    @State private var chartProgress: Double = 0

    private func fmt(_ amount: Double) -> String {
        amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
    }

    // MARK: - Computed data

    private var last6Months: [MonthData] {
        let cal = Calendar.current
        let now = Date()
        return (0..<6).map { offset in
            let date = cal.date(byAdding: .month, value: -(5 - offset), to: now)!
            let comps = cal.dateComponents([.year, .month], from: date)
            let start = cal.date(from: comps)!
            let end   = cal.date(byAdding: .month, value: 1, to: start)!
            let total = allExpenses
                .filter { ($0.date ?? .distantPast) >= start && ($0.date ?? .distantPast) < end }
                .reduce(0) { $0 + $1.amount }
            return MonthData(date: start,
                             label: date.formatted(.dateTime.month(.abbreviated)),
                             total: total)
        }
    }

    private var currentMonthExpenses: [Expense] {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
        let end   = cal.date(byAdding: .month, value: 1, to: start)!
        return allExpenses.filter {
            ($0.date ?? .distantPast) >= start && ($0.date ?? .distantPast) < end
        }
    }

    private var categoryBreakdown: [(category: ExpenseCategory, amount: Double, percent: Double)] {
        let expenses = currentMonthExpenses
        let total = expenses.reduce(0) { $0 + $1.amount }
        guard total > 0 else { return [] }
        return ExpenseCategory.allCases.compactMap { cat in
            let amount = expenses.filter { $0.category == cat.rawValue }.reduce(0) { $0 + $1.amount }
            guard amount > 0 else { return nil }
            return (cat, amount, amount / total)
        }.sorted { $0.amount > $1.amount }
    }

    private var bestMonth: MonthData? {
        let nonZero = last6Months.filter { $0.total > 0 }
        return nonZero.count >= 2 ? nonZero.min(by: { $0.total < $1.total }) : nil
    }

    private var worstMonth: MonthData? {
        last6Months.filter { $0.total > 0 }.max(by: { $0.total < $1.total })
    }

    private var totalAllTime: Double { allExpenses.reduce(0) { $0 + $1.amount } }

    private var avgCostPerWorkout: Double {
        allExpenses.isEmpty ? 0 : totalAllTime / Double(allExpenses.count)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    monthlyChartSection
                    if !categoryBreakdown.isEmpty {
                        categoryBreakdownSection
                    }
                    if worstMonth != nil {
                        recordsSection
                    }
                    allTimeSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Stats")
        }
        .onAppear {
            chartProgress = 0
            withAnimation(.easeOut(duration: 0.75).delay(0.15)) {
                chartProgress = 1.0
            }
        }
    }

    // MARK: - Monthly bar chart

    private var monthlyChartSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("Monthly Spend", icon: "chart.bar.fill")

            if last6Months.allSatisfy({ $0.total == 0 }) {
                emptyChartState
            } else {
                Chart(last6Months) { month in
                    BarMark(
                        x: .value("Month", month.label),
                        y: .value("Spent",  month.total * chartProgress)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accent, Color.accent.opacity(0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(6)
                    .annotation(position: .top, alignment: .center) {
                        if month.total > 0 {
                            Text(month.total.formatted(
                                .currency(code: currencyCode).precision(.fractionLength(0))
                            ))
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5 * chartProgress))
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(Color.white.opacity(0.45))
                            .font(.caption)
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine(stroke: StrokeStyle(dash: [3]))
                            .foregroundStyle(Color.white.opacity(0.07))
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text(v.formatted(.currency(code: currencyCode).precision(.fractionLength(0))))
                                    .font(.system(size: 9))
                                    .foregroundStyle(Color.white.opacity(0.38))
                            }
                        }
                    }
                }
                .chartPlotStyle { $0.background(Color.clear) }
                .frame(height: 200)
                .padding(16)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var emptyChartState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.bar")
                .font(.system(size: 32))
                .foregroundStyle(.white.opacity(0.1))
            Text("No spending data yet")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.28))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 160)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Category breakdown

    private var categoryBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("This Month by Category", icon: "square.grid.2x2")

            VStack(spacing: 10) {
                ForEach(Array(categoryBreakdown.enumerated()), id: \.offset) { index, item in
                    CategoryBreakdownRow(
                        category: item.category,
                        amount:   item.amount,
                        percent:  item.percent,
                        delay:    Double(index) * 0.07
                    )
                }
            }
            .padding(16)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Records

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("6-Month Records", icon: "trophy.fill")

            HStack(spacing: 12) {
                if let best = bestMonth {
                    RecordCard(title: "Lightest Month", month: best.label,
                               amount: best.total, icon: "arrow.down.circle.fill",
                               color: Color.moneyGreen)
                }
                if let worst = worstMonth {
                    RecordCard(title: "Heaviest Month", month: worst.label,
                               amount: worst.total, icon: "arrow.up.circle.fill",
                               color: Color.accent)
                }
            }
        }
    }

    // MARK: - All time

    private var allTimeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("All Time", icon: "infinity.circle.fill")

            HStack(spacing: 12) {
                AllTimeTile(
                    label: "Total Logged",
                    value: allExpenses.isEmpty
                        ? "--"
                        : totalAllTime.formatted(.currency(code: currencyCode).precision(.fractionLength(0))),
                    icon:  "dollarsign.circle.fill",
                    color: Color.accent
                )
                AllTimeTile(
                    label: "Avg Cost / Workout",
                    value: avgCostPerWorkout > 0
                        ? avgCostPerWorkout.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
                        : "--",
                    icon:  "figure.run.circle.fill",
                    color: Color.moneyGreen
                )
            }
        }
    }

    // MARK: - Helper

    private func sectionLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.headline)
            .foregroundStyle(.white)
    }
}

// MARK: - Supporting types

private struct MonthData: Identifiable {
    let id:    Date
    let label: String
    let total: Double
    init(date: Date, label: String, total: Double) {
        id = date; self.label = label; self.total = total
    }
}

// MARK: - CategoryBreakdownRow

private struct CategoryBreakdownRow: View {
    let category: ExpenseCategory
    let amount:   Double
    let percent:  Double
    let delay:    Double

    @AppStorage(UserDefaultsKeys.currencyCode) private var currencyCode: String = "USD"
    @State private var progress: Double = 0

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: category.systemImage)
                    .font(.caption)
                    .foregroundStyle(Color.accent)
                    .frame(width: 16)
                Text(category.rawValue)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0))))
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                Text("·").foregroundStyle(.white.opacity(0.3))
                Text("\(Int(percent * 100))%")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.07))
                    Capsule()
                        .fill(Color.accent)
                        .frame(width: geo.size.width * percent * progress)
                }
                .frame(height: 6)
            }
            .frame(height: 6)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5).delay(delay)) { progress = 1.0 }
        }
    }
}

// MARK: - RecordCard

private struct RecordCard: View {
    let title:  String
    let month:  String
    let amount: Double
    let icon:   String
    let color:  Color

    @AppStorage(UserDefaultsKeys.currencyCode) private var currencyCode: String = "USD"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(color).font(.body)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
                    .textCase(.uppercase)
                    .kerning(0.4)
            }
            Text(month)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            Text(amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0))))
                .font(.title3.bold())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - AllTimeTile

private struct AllTimeTile: View {
    let label: String
    let value: String
    let icon:  String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.title3).foregroundStyle(color)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}
