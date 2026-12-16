import SwiftUI
import Charts

// MARK: - Detalle de movimiento

struct TransactionDetailView: View {
    let tx: Transaction

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                CategoryIcon(category: tx.category, size: 72)
                Text(tx.title).font(.title3.bold())
                Text((tx.kind == .income ? "+" : "-") + tx.amount.mxn)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(tx.kind == .income ? Theme.income : .primary)
                TransactionInfoCard(tx: tx)
            }
            .padding()
        }
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Movimientos

struct MovementsView: View {
    @EnvironmentObject var store: BankStore
    @State private var search = ""
    @State private var filter = 0  // 0 todos, 1 ingresos, 2 gastos

    private var filtered: [Transaction] {
        store.data.transactions.filter { tx in
            let matchesFilter = filter == 0 || (filter == 1 && tx.kind == .income) || (filter == 2 && tx.kind == .expense)
            let matchesSearch = search.isEmpty
                || tx.title.localizedCaseInsensitiveContains(search)
                || tx.detail.localizedCaseInsensitiveContains(search)
                || tx.category.title.localizedCaseInsensitiveContains(search)
            return matchesFilter && matchesSearch
        }
    }

    private struct DayGroup: Identifiable {
        let day: Date
        let items: [Transaction]
        var id: Date { day }
    }

    private var grouped: [DayGroup] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filtered) { cal.startOfDay(for: $0.date) }
        return dict.map { DayGroup(day: $0.key, items: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Filtro", selection: $filter) {
                        Text("Todos").tag(0)
                        Text("Ingresos").tag(1)
                        Text("Gastos").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                ForEach(grouped) { group in
                    Section(group.day.dayHeader) {
                        ForEach(group.items) { tx in
                            NavigationLink(value: tx) { TransactionRow(tx: tx) }
                        }
                    }
                }
                if filtered.isEmpty {
                    Text("No hay movimientos").foregroundStyle(.secondary)
                }
            }
            .searchable(text: $search, prompt: "Buscar movimientos")
            .navigationTitle("Movimientos")
            .navigationDestination(for: Transaction.self) { TransactionDetailView(tx: $0) }
        }
    }
}

// MARK: - Análisis

struct StatsView: View {
    @EnvironmentObject var store: BankStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 12) {
                        summaryTile("Ingresos del mes", store.monthIncome, Theme.income, "arrow.down.left")
                        summaryTile("Gastos del mes", store.monthExpense, .red, "arrow.up.right")
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Últimos 6 meses").font(.headline)
                        Chart {
                            ForEach(store.lastSixMonths) { m in
                                BarMark(x: .value("Mes", m.month, unit: .month),
                                        y: .value("Monto", m.income))
                                    .foregroundStyle(by: .value("Tipo", "Ingresos"))
                                    .position(by: .value("Tipo", "Ingresos"))
                                BarMark(x: .value("Mes", m.month, unit: .month),
                                        y: .value("Monto", m.expense))
                                    .foregroundStyle(by: .value("Tipo", "Gastos"))
                                    .position(by: .value("Tipo", "Gastos"))
                            }
                        }
                        .chartForegroundStyleScale(["Ingresos": Theme.income, "Gastos": Theme.primary])
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .month)) { _ in
                                AxisValueLabel(format: .dateTime.month(.abbreviated))
                            }
                        }
                        .frame(height: 220)
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Gastos por categoría (este mes)").font(.headline)
                        if store.spendingByCategory.isEmpty {
                            Text("Sin gastos este mes").foregroundStyle(.secondary)
                        } else {
                            Chart(store.spendingByCategory) { item in
                                BarMark(x: .value("Monto", item.total),
                                        y: .value("Categoría", item.category.title))
                                    .foregroundStyle(item.category.color)
                                    .annotation(position: .trailing) {
                                        Text(item.total.mxn).font(.caption2).foregroundStyle(.secondary)
                                    }
                            }
                            .chartXAxis(.hidden)
                            .frame(height: CGFloat(store.spendingByCategory.count) * 38 + 20)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Análisis")
        }
    }

    private func summaryTile(_ title: String, _ value: Double, _ color: Color, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.15), in: Circle())
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value.mxn).font(.headline).minimumScaleFactor(0.6).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}

