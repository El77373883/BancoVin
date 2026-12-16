import SwiftUI

struct CreditView: View {
    @EnvironmentObject var store: BankStore
    @State private var showLoan = false
    @State private var showPayCard = false
    @State private var alertMessage: String?
    @State private var approvedCard: BankCard?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    scoreCard
                    creditCardSection
                    loansSection
                    tips
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Crédito")
            .sheet(isPresented: $showLoan) { LoanRequestView() }
            .sheet(isPresented: $showPayCard) { PayCreditCardView() }
            .sheet(item: $approvedCard) { card in
                CardApprovedView(card: card)
                    .presentationDetents([.medium])
            }
            .alert("Aviso", isPresented: Binding(get: { alertMessage != nil }, set: { if !$0 { alertMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    // MARK: Puntaje

    private var scoreLabel: (String, Color) {
        switch store.data.creditScore {
        case ..<580: return ("Bajo", .red)
        case 580..<670: return ("Regular", .orange)
        case 670..<740: return ("Bueno", .yellow)
        case 740..<800: return ("Muy bueno", .green)
        default: return ("Excelente", Theme.income)
        }
    }

    private var scoreCard: some View {
        let score = store.data.creditScore
        let fraction = Double(score - 300) / 550.0
        let label = scoreLabel
        return VStack(spacing: 12) {
            ZStack {
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(Color.white.opacity(0.2), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(135))
                Circle()
                    .trim(from: 0, to: 0.75 * fraction)
                    .stroke(AngularGradient(colors: [.red, .orange, .yellow, .green], center: .center,
                                            startAngle: .degrees(0), endAngle: .degrees(270)),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(135))
                VStack(spacing: 2) {
                    Text("\(score)").font(.system(size: 44, weight: .bold, design: .rounded))
                    Text(label.0).font(.subheadline.bold()).foregroundStyle(label.1)
                }
            }
            .frame(width: 180, height: 180)
            Text("Tu puntaje BancoVin (simulado)").font(.subheadline).opacity(0.85)
            Text("Sube cuando pagas a tiempo tus mensualidades y tu tarjeta.").font(.caption).opacity(0.7)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 26))
    }

    // MARK: Tarjeta de crédito

    @ViewBuilder
    private var creditCardSection: some View {
        if let card = store.data.creditCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Tarjeta de crédito", systemImage: "creditcard.fill").font(.headline)
                    Spacer()
                    Text("••\(card.last4)").font(.subheadline.monospaced()).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Saldo por pagar").font(.caption).foregroundStyle(.secondary)
                    Text(card.used.mxn).font(.title.bold())
                }
                ProgressView(value: card.used / max(card.creditLimit, 1)).tint(Theme.primary)
                HStack {
                    Text("Disponible: \(card.available.mxn)").font(.caption)
                    Spacer()
                    Text("Límite: \(card.creditLimit.mxn)").font(.caption).foregroundStyle(.secondary)
                }
                PrimaryButton(title: "Pagar tarjeta", disabled: card.used <= 0) { showPayCard = true }
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        } else {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Theme.cardGradient(style: 1))
                        .frame(width: 70, height: 46)
                        .overlay(Image(systemName: "sparkles").foregroundStyle(.white))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tarjeta de crédito BancoVin").font(.headline)
                        Text("Sin anualidad · Línea según tu puntaje").font(.caption).foregroundStyle(.secondary)
                    }
                }
                PrimaryButton(title: "Solicitar tarjeta de crédito") {
                    do {
                        let card = try store.requestCreditCard()
                        Haptics.success()
                        approvedCard = card
                    } catch {
                        Haptics.error()
                        alertMessage = error.localizedDescription
                    }
                }
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        }
    }

    // MARK: Préstamos

    private var loansSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Préstamos personales", systemImage: "banknote").font(.headline)
                Spacer()
            }
            Text("Te podemos prestar hasta \(store.maxLoanAmount.mxn) (simulado)")
                .font(.caption).foregroundStyle(.secondary)

            ForEach(store.data.loans) { loan in
                LoanRow(loan: loan) {
                    do {
                        try store.payInstallment(loan.id)
                        Haptics.success()
                    } catch {
                        Haptics.error()
                        alertMessage = error.localizedDescription
                    }
                }
            }

            PrimaryButton(title: "Solicitar préstamo") { showLoan = true }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Consejos").font(.headline)
            tip("checkmark.circle.fill", "Paga tus mensualidades a tiempo para subir tu puntaje.")
            tip("percent", "Usa menos del 30% de tu línea de crédito.")
            tip("exclamationmark.triangle.fill", "Pide solo lo que puedas pagar cada mes.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    private func tip(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundStyle(Theme.primary).frame(width: 22)
            Text(text).font(.subheadline)
        }
    }
}

struct LoanRow: View {
    let loan: Loan
    var onPay: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(loan.amount.mxn).font(.headline)
                    Text("\(loan.months) meses · \(Int(loan.annualRate * 100))% anual").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if loan.isPaidOff {
                    Label("Liquidado", systemImage: "checkmark.seal.fill").font(.caption.bold()).foregroundStyle(Theme.income)
                } else {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(loan.monthlyPayment.mxn).font(.subheadline.bold())
                        Text("al mes").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
            ProgressView(value: loan.progress).tint(loan.isPaidOff ? Theme.income : Theme.primary)
            HStack {
                Text("Pagos: \(loan.paidInstallments) de \(loan.months)").font(.caption)
                Spacer()
                if !loan.isPaidOff {
                    Text("Restan \(loan.remainingTotal.mxn)").font(.caption).foregroundStyle(.secondary)
                }
            }
            if !loan.isPaidOff {
                Button(action: onPay) {
                    Text("Pagar mensualidad").font(.subheadline.bold()).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Solicitar préstamo

struct LoanRequestView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var amount: Double = 10_000
    @State private var months = 12
    @State private var error: String?
    @State private var approved: Loan?
    @State private var processing = false

    private let terms = [3, 6, 12, 18, 24]

    private var monthly: Double {
        Loan.payment(amount: amount, months: months, annualRate: BankStore.loanRate)
    }

    var body: some View {
        NavigationStack {
            if let approved {
                VStack(spacing: 18) {
                    Spacer()
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 80)).foregroundStyle(Theme.income)
                    Text("¡Préstamo aprobado!").font(.title.bold())
                    Text("Depositamos \(approved.amount.mxn) en tu cuenta (simulado).")
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Text("Pagarás \(approved.monthlyPayment.mxn) durante \(approved.months) meses.")
                        .font(.headline)
                    Spacer()
                    PrimaryButton(title: "Listo") { dismiss() }
                }
                .padding()
            } else {
                Form {
                    Section("¿Cuánto necesitas?") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(amount.mxn).font(.system(size: 36, weight: .bold, design: .rounded))
                            Slider(value: $amount, in: 1_000...max(store.maxLoanAmount, 2_000), step: 500)
                            HStack {
                                Text("$1,000").font(.caption)
                                Spacer()
                                Text(max(store.maxLoanAmount, 2_000).mxn).font(.caption)
                            }
                            .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    }
                    Section("Plazo") {
                        Picker("Meses", selection: $months) {
                            ForEach(terms, id: \.self) { Text("\($0) m").tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    Section("Resumen") {
                        LabeledContent("Mensualidad", value: monthly.mxn)
                        LabeledContent("Tasa anual (demo)", value: "\(Int(BankStore.loanRate * 100))%")
                        LabeledContent("Total a pagar", value: (monthly * Double(months)).mxn)
                        LabeledContent("Intereses", value: (monthly * Double(months) - amount).mxn)
                    }
                    if let error { Section { Text(error).foregroundStyle(.red) } }
                    Section {
                        Button {
                            processing = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                processing = false
                                do {
                                    let loan = try store.requestLoan(amount: amount, months: months)
                                    Haptics.success()
                                    withAnimation { approved = loan }
                                } catch {
                                    Haptics.error()
                                    self.error = error.localizedDescription
                                }
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if processing { ProgressView() }
                                Text(processing ? "Evaluando solicitud..." : "Solicitar préstamo").bold()
                                Spacer()
                            }
                        }
                        .disabled(processing)
                    } footer: {
                        Text("Simulación: no es un préstamo real ni genera deuda.")
                    }
                }
                .navigationTitle("Préstamo")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
                .onAppear { amount = min(amount, store.maxLoanAmount) }
            }
        }
    }
}

// MARK: - Pagar tarjeta de crédito

struct PayCreditCardView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var option = 0  // 0 total, 1 mínimo, 2 otro
    @State private var custom = ""
    @State private var error: String?

    private var used: Double { store.data.creditCard?.used ?? 0 }
    private var minimum: Double { (max(used * 0.1, min(used, 200)) * 100).rounded() / 100 }

    private var amount: Double? {
        switch option {
        case 0: return used
        case 1: return minimum
        default: return custom.parsedAmount
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Saldo por pagar") {
                    Text(used.mxn).font(.title.bold())
                    LabeledContent("Saldo de tu cuenta", value: store.data.balance.mxn)
                }
                Section("¿Cuánto quieres pagar?") {
                    Picker("Opción", selection: $option) {
                        Text("Total").tag(0)
                        Text("Mínimo").tag(1)
                        Text("Otro").tag(2)
                    }
                    .pickerStyle(.segmented)
                    switch option {
                    case 0: LabeledContent("Pago total", value: used.mxn)
                    case 1: LabeledContent("Pago mínimo", value: minimum.mxn)
                    default:
                        TextField("Monto", text: $custom).keyboardType(.decimalPad)
                    }
                }
                if let error { Section { Text(error).foregroundStyle(.red) } }
                Section {
                    Button("Pagar \(amount?.mxn ?? "")") {
                        guard let amount else { return }
                        do {
                            try store.payCreditCard(amount)
                            Haptics.success()
                            dismiss()
                        } catch {
                            Haptics.error()
                            self.error = error.localizedDescription
                        }
                    }
                    .disabled(amount == nil)
                }
            }
            .navigationTitle("Pagar tarjeta")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
        }
    }
}

struct CardApprovedView: View {
    let card: BankCard
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("¡Felicidades! 🎉").font(.title.bold())
            Text("Tu tarjeta de crédito fue aprobada con una línea de \(card.creditLimit.mxn).")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            CardFace(card: card, showDetails: false, flipped: false)
                .padding(.horizontal, 30)
            Text("La encuentras en la pestaña Tarjetas.").font(.footnote).foregroundStyle(.secondary)
            PrimaryButton(title: "Genial") { dismiss() }
        }
        .padding()
    }
}
