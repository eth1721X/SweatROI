import SwiftUI
import UniformTypeIdentifiers

// MARK: - Data model

private struct YearRecapData {
    let year:                        Int
    let totalSpent:                  Double
    let workoutsLogged:              Int
    let avgCostPerWorkout:           Double
    let biggestCategory:             ExpenseCategory?
    let biggestCategoryAmount:       Double
    let biggestCategoryPercent:      Double
    let mostExpensiveAmount:         Double?
    let mostExpensiveCategory:       String?
}

// MARK: - Transferable wrapper for sharing

struct RecapImage: Transferable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { r in
            guard let data = r.image.pngData() else { throw CocoaError(.coderInvalidValue) }
            return data
        }
    }
}

// MARK: - YearRecapView

struct YearRecapView: View {
    @FetchRequest private var yearExpenses: FetchedResults<Expense>
    @AppStorage(UserDefaultsKeys.currencyCode) private var currencyCode: String = "USD"

    @State private var shareImage: UIImage?
    @State private var animate = false

    private let currentYear = Calendar.current.component(.year, from: Date())

    init() {
        let cal   = Calendar.current
        var s     = DateComponents(); s.year = cal.component(.year, from: Date()); s.month = 1; s.day = 1
        var e     = DateComponents(); e.year = cal.component(.year, from: Date()) + 1; e.month = 1; e.day = 1
        let start = cal.date(from: s)!
        let end   = cal.date(from: e)!
        _yearExpenses = FetchRequest<Expense>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Expense.amount, ascending: false)],
            predicate: NSPredicate(format: "date >= %@ AND date < %@", start as CVarArg, end as CVarArg),
            animation: .default
        )
    }

    // MARK: - Computed data

    private var data: YearRecapData {
        let total    = yearExpenses.reduce(0) { $0 + $1.amount }
        let count    = yearExpenses.count
        let avg      = count > 0 ? total / Double(count) : 0

        let grouped  = Dictionary(grouping: yearExpenses, by: { $0.category ?? "" })
        let totals   = grouped.mapValues { $0.reduce(0) { $0 + $1.amount } }
        let topEntry = totals.max(by: { $0.value < $1.value })
        let topCat   = topEntry.flatMap { ExpenseCategory(rawValue: $0.key) }
        let topAmt   = topEntry?.value ?? 0
        let topPct   = total > 0 ? topAmt / total : 0

        let priciest = yearExpenses.first // sorted by amount desc

        return YearRecapData(
            year:                   currentYear,
            totalSpent:             total,
            workoutsLogged:         count,
            avgCostPerWorkout:      avg,
            biggestCategory:        topCat,
            biggestCategoryAmount:  topAmt,
            biggestCategoryPercent: topPct,
            mostExpensiveAmount:    priciest?.amount,
            mostExpensiveCategory:  priciest?.category
        )
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground.ignoresSafeArea()

                if yearExpenses.isEmpty {
                    emptyState
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 28) {
                            cardPreview
                            statsList
                            shareButton
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 48)
                    }
                }
            }
            .navigationTitle("\(currentYear) Recap")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(0.1)) {
                animate = true
            }
            renderShareImage()
        }
    }

    // MARK: - Card preview

    private var cardPreview: some View {
        RecapCard(data: data, currencyCode: currencyCode)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.accent.opacity(0.15), radius: 24, y: 8)
            .shadow(color: .black.opacity(0.5), radius: 16, y: 4)
            .opacity(animate ? 1 : 0)
            .scaleEffect(animate ? 1 : 0.94)
    }

    // MARK: - Stats list

    private var statsList: some View {
        VStack(spacing: 10) {
            statRow(
                icon: "dollarsign.circle.fill", color: Color.accent,
                label: "Total Spent",
                value: data.totalSpent.formatted(.currency(code: currencyCode).precision(.fractionLength(0))),
                delay: 0.15
            )
            statRow(
                icon: "figure.run.circle.fill", color: Color.moneyGreen,
                label: "Workouts Logged",
                value: "\(data.workoutsLogged)",
                delay: 0.22
            )
            statRow(
                icon: "chart.line.uptrend.xyaxis.circle.fill", color: .white,
                label: "Avg Cost / Workout",
                value: data.avgCostPerWorkout > 0
                    ? data.avgCostPerWorkout.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
                    : "--",
                delay: 0.29
            )
            if let cat = data.biggestCategory {
                statRow(
                    icon: cat.systemImage, color: Color.accent,
                    label: "Top Category",
                    value: "\(cat.rawValue) · \(Int(data.biggestCategoryPercent * 100))%",
                    delay: 0.36
                )
            }
            if let amt = data.mostExpensiveAmount, let catName = data.mostExpensiveCategory {
                statRow(
                    icon: "star.circle.fill", color: Color.accent.opacity(0.7),
                    label: "Biggest Purchase",
                    value: "\(amt.formatted(.currency(code: currencyCode))) · \(catName)",
                    delay: 0.43
                )
            }
        }
    }

    private func statRow(
        icon: String, color: Color, label: String, value: String, delay: Double
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)

            Text(label)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))

            Spacer()

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
        .opacity(animate ? 1 : 0)
        .offset(y: animate ? 0 : 12)
        .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(delay), value: animate)
    }

    // MARK: - Share button

    @ViewBuilder
    private var shareButton: some View {
        if let img = shareImage {
            ShareLink(
                item: RecapImage(image: img),
                preview: SharePreview(
                    "My \(currentYear) SweatROI Recap",
                    image: Image(uiImage: img)
                )
            ) {
                Label("Share My Recap", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .foregroundStyle(Color.appBackground)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(Color.accent, in: RoundedRectangle(cornerRadius: 14))
            }
            .opacity(animate ? 1 : 0)
            .animation(.easeOut(duration: 0.3).delay(0.55), value: animate)
        } else {
            // Renders while the image is being generated
            Label("Preparing card…", systemImage: "ellipsis")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.3))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 48))
                .foregroundStyle(.white.opacity(0.1))
            Text("No data for \(currentYear) yet")
                .font(.headline).foregroundStyle(.white.opacity(0.3))
            Text("Log your first expense to start your recap.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.2))
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }

    // MARK: - Image rendering

    @MainActor
    private func renderShareImage() {
        let card = RecapCard(data: data, currencyCode: currencyCode)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        shareImage = renderer.uiImage
    }
}

// MARK: - RecapCard (shared view + rendered image)

struct RecapCard: View {
    let data: YearRecapData
    var currencyCode: String = "USD"

    var body: some View {
        ZStack {
            Color(hex: "#0D0D1A")

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 5) {
                    Text("SweatROI")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(Color(hex: "#FFB800"))
                    Text("\(data.year) · Year Recap")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.45))
                        .kerning(1)
                }
                .padding(.top, 36)

                // Gold rule
                Rectangle()
                    .fill(Color(hex: "#FFB800").opacity(0.3))
                    .frame(height: 1)
                    .padding(.horizontal, 28)
                    .padding(.top, 20)
                    .padding(.bottom, 24)

                // Hero number
                VStack(spacing: 4) {
                    Text(data.totalSpent.formatted(
                        .currency(code: currencyCode).precision(.fractionLength(0))
                    ))
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .foregroundColor(Color(hex: "#FFB800"))

                    Text("spent on fitness this year")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.4))
                }
                .padding(.bottom, 28)

                // Stats rows
                VStack(spacing: 0) {
                    cardRow(label: "Workouts logged",
                            value: "\(data.workoutsLogged)")
                    cardDivider
                    cardRow(label: "Avg cost / workout",
                            value: data.avgCostPerWorkout > 0
                                ? data.avgCostPerWorkout.formatted(
                                    .currency(code: currencyCode).precision(.fractionLength(0)))
                                : "--")
                    if let cat = data.biggestCategory {
                        cardDivider
                        cardRow(label: "Top category",
                                value: "\(cat.rawValue) · \(Int(data.biggestCategoryPercent * 100))%")
                    }
                    if let amt = data.mostExpensiveAmount, let catName = data.mostExpensiveCategory {
                        cardDivider
                        cardRow(label: "Biggest purchase",
                                value: "\(amt.formatted(.currency(code: currencyCode))) · \(catName)")
                    }
                }
                .padding(.horizontal, 28)

                Spacer()

                // Footer
                Rectangle()
                    .fill(Color(hex: "#FFB800").opacity(0.15))
                    .frame(height: 1)
                    .padding(.horizontal, 28)

                Text("Track your sweat. Know your ROI.")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.28))
                    .padding(.top, 14)
                    .padding(.bottom, 28)
            }
        }
        .frame(width: 360, height: 540)
    }

    private func cardRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.5))
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
        .padding(.vertical, 12)
    }

    private var cardDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 1)
    }
}
