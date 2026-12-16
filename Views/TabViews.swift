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

// MARK: - Tarjeta

struct CardView: View {
    @EnvironmentObject var store: BankStore
    @State private var showDetails = false
    @State private var flipped = false
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    cardVisual
                        .onTapGesture {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { flipped.toggle() }
                        }
                    Text("Toca la tarjeta para ver el reverso").font(.caption).foregroundStyle(.secondary)

                    VStack(spacing: 0) {
                        Toggle(isOn: $store.data.card.isFrozen) {
                            Label("Congelar tarjeta", systemImage: "snowflake")
                        }
                        .padding()
                        Divider()
                        Toggle(isOn: $store.data.card.onlinePurchases) {
                            Label("Compras en línea", systemImage: "globe")
                        }
                        .padding()
                        Divider()
                        Toggle(isOn: $showDetails) {
                            Label("Mostrar datos", systemImage: "eye")
                        }
                        .padding()
                        Divider()
                        VStack(alignment: .leading) {
                            Label("Límite diario: \(store.data.card.dailyLimit.mxn)", systemImage: "gauge.medium")
                            Slider(value: $store.data.card.dailyLimit, in: 500...50_000, step: 500)
                        }
                        .padding()
                    }
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))

                    VStack(spacing: 12) {
                        Text("Probar la tarjeta").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 12) {
                            Button { purchase(online: false) } label: {
                                Label("Compra en tienda", systemImage: "cart.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            Button { purchase(online: true) } label: {
                                Label("Compra en línea", systemImage: "globe").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                        }
                        if let message {
                            Text(message)
                                .font(.callout)
                                .foregroundStyle(isError ? Color.red : Theme.income)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Mi tarjeta")
        }
    }

    private var maskedNumber: String {
        showDetails ? store.data.card.number : "•••• •••• •••• " + String(store.data.card.number.suffix(4))
    }

    private var cardVisual: some View {
        ZStack {
            front.opacity(flipped ? 0 : 1)
            back.opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(height: 210)
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(store.data.card.isFrozen ? Theme.frozenGradient : Theme.cardGradient)
            .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
    }

    private var front: some View {
        ZStack(alignment: .topLeading) {
            cardBackground
            VStack(alignment: .leading) {
                HStack {
                    Text("BancoVin").font(.headline.bold())
                    DemoBadge()
                    Spacer()
                    if store.data.card.isFrozen { Image(systemName: "snowflake") }
                    Image(systemName: "wave.3.right")
                }
                Spacer()
                RoundedRectangle(cornerRadius: 6).fill(Color.yellow.opacity(0.8)).frame(width: 44, height: 32)
                Text(maskedNumber).font(.title3.monospaced().weight(.semibold))
                HStack {
                    Text(store.data.card.holder).font(.caption.weight(.semibold))
                    Spacer()
                    Text(showDetails ? store.data.card.expiry : "••/••").font(.caption.monospaced())
                    Text("DEMO").font(.headline.italic().weight(.black))
                }
            }
            .padding(20)
            .foregroundStyle(.white)
        }
    }

    private var back: some View {
        ZStack(alignment: .topLeading) {
            cardBackground
            VStack(alignment: .leading, spacing: 16) {
                Rectangle().fill(Color.black.opacity(0.8)).frame(height: 40).padding(.horizontal, -20).padding(.top, 24)
                HStack {
                    Rectangle().fill(Color.white.opacity(0.85)).frame(height: 32)
                    Text(showDetails ? store.data.card.cvv : "•••")
                        .font(.headline.monospaced())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(.black)
                }
                Text("Tarjeta de práctica. No funciona en comercios reales.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.8))
                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }

    private func purchase(online: Bool) {
        do {
            let tx = try store.simulateCardPurchase(online: online)
            Haptics.success()
            isError = false
            message = "Compra aprobada: \(tx.title) por \(tx.amount.mxn)"
        } catch {
            Haptics.error()
            isError = true
            message = "Compra rechazada: \(error.localizedDescription)"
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

// MARK: - Perfil

struct ProfileView: View {
    @EnvironmentObject var store: BankStore
    @State private var showReset = false
    @State private var showChangePin = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Circle().fill(Theme.gradient).frame(width: 60, height: 60)
                            .overlay(Text(String(store.data.profile.name.prefix(1))).font(.title.bold()).foregroundStyle(.white))
                        VStack(alignment: .leading) {
                            Text(store.data.profile.name).font(.headline)
                            Text("Cuenta \(store.data.profile.accountNumber)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Datos personales") {
                    TextField("Nombre", text: $store.data.profile.name)
                    TextField("Correo", text: $store.data.profile.email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Teléfono", text: $store.data.profile.phone).keyboardType(.phonePad)
                    LabeledContent("CLABE", value: store.data.profile.clabe.groupedClabe)
                }
                Section("Seguridad") {
                    Toggle("Desbloquear con Face ID", isOn: $store.data.useBiometrics)
                    Toggle("Ocultar saldo en inicio", isOn: $store.data.hideBalance)
                    Button("Cambiar PIN") { showChangePin = true }
                }
                Section("Acerca de") {
                    Label("BancoVin es una app de simulación. Ningún saldo, tarjeta, CLABE o comprobante es real.",
                          systemImage: "info.circle")
                        .font(.footnote)
                    LabeledContent("Versión", value: "1.0 (demo)")
                }
                Section {
                    Button("Reiniciar app (borrar todo)", role: .destructive) { showReset = true }
                }
            }
            .navigationTitle("Perfil")
            .confirmationDialog("¿Borrar todos los datos de la app?", isPresented: $showReset, titleVisibility: .visible) {
                Button("Borrar y empezar de nuevo", role: .destructive) { store.reset() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se borran movimientos, contactos y tu PIN. Volverás a la pantalla de bienvenida.")
            }
            .sheet(isPresented: $showChangePin) { ChangePinView() }
        }
    }
}

struct ChangePinView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var stage = 0  // 0 actual, 1 nuevo, 2 confirmar
    @State private var current = ""
    @State private var newPin = ""
    @State private var confirm = ""
    @State private var error: String?

    private var title: String {
        switch stage {
        case 0: return "PIN actual"
        case 1: return "Nuevo PIN"
        default: return "Confirma el nuevo PIN"
        }
    }

    private var binding: Binding<String> {
        switch stage {
        case 0: return $current
        case 1: return $newPin
        default: return $confirm
        }
    }

    var body: some View {
        ZStack {
            Theme.gradient.ignoresSafeArea()
            VStack(spacing: 26) {
                HStack { Spacer(); Button("Cerrar") { dismiss() }.foregroundStyle(.white) }
                Spacer()
                Text(title).font(.title2.bold()).foregroundStyle(.white)
                if let error { Text(error).foregroundStyle(.red) }
                PinDots(count: binding.wrappedValue.count)
                Spacer()
                PinPad(pin: binding)
            }
            .padding()
        }
        .onChange(of: current) { v in
            guard v.count == 4 else { return }
            if v == store.data.pin { error = nil; stage = 1 } else { error = "PIN incorrecto"; current = "" }
        }
        .onChange(of: newPin) { v in if v.count == 4 { stage = 2 } }
        .onChange(of: confirm) { v in
            guard v.count == 4 else { return }
            if v == newPin {
                store.data.pin = v
                Haptics.success()
                dismiss()
            } else {
                error = "No coinciden"
                newPin = ""; confirm = ""; stage = 1
            }
        }
    }
}
