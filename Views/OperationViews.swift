import SwiftUI

// MARK: - Transferir

struct TransferView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss

    @State private var selected: Contact?
    @State private var amountText = ""
    @State private var concept = ""
    @State private var showConfirm = false
    @State private var showNewContact = false
    @State private var errorMessage: String?
    @State private var receipt: Transaction?

    var body: some View {
        NavigationStack {
            Group {
                if let receipt {
                    ReceiptView(tx: receipt, subtitle: "Transferencia enviada") { dismiss() }
                } else if let contact = selected {
                    amountStep(contact)
                } else {
                    contactList
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if receipt == nil { Button("Cerrar") { dismiss() } }
                }
            }
        }
        .sheet(isPresented: $showNewContact) {
            NewContactView { contact in selected = contact }
        }
    }

    private var contactList: some View {
        List {
            Section {
                Button {
                    showNewContact = true
                } label: {
                    Label("Nuevo destinatario", systemImage: "person.badge.plus")
                }
            }
            Section("Destinatarios") {
                ForEach(store.data.contacts) { c in
                    Button { selected = c } label: {
                        HStack(spacing: 12) {
                            Circle().fill(Theme.gradient).frame(width: 40, height: 40)
                                .overlay(Text(c.initials).font(.subheadline.bold()).foregroundStyle(.white))
                            VStack(alignment: .leading) {
                                Text(c.name).foregroundStyle(.primary)
                                Text("\(c.bank) · ••\(String(c.clabe.suffix(4)))").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onDelete { store.deleteContacts(at: $0) }
            }
        }
        .navigationTitle("Transferir")
    }

    private func amountStep(_ contact: Contact) -> some View {
        let amount = amountText.parsedAmount
        return VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Circle().fill(Theme.gradient).frame(width: 48, height: 48)
                    .overlay(Text(contact.initials).bold().foregroundStyle(.white))
                VStack(alignment: .leading) {
                    Text(contact.name).font(.headline)
                    Text("\(contact.bank) · \(contact.clabe.groupedClabe)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cambiar") { selected = nil }.font(.caption)
            }
            Text("¿Cuánto quieres enviar?").font(.subheadline).foregroundStyle(.secondary)
            AmountField(text: $amountText)
            Text("Disponible: \(store.data.balance.mxn)").font(.caption).foregroundStyle(.secondary)
            TextField("Concepto (opcional)", text: $concept)
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red).font(.callout)
            }
            Spacer()
            PrimaryButton(title: "Continuar", disabled: amount == nil) {
                errorMessage = nil
                showConfirm = true
            }
        }
        .padding()
        .navigationTitle("Monto")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Confirmar transferencia simulada",
                            isPresented: $showConfirm, titleVisibility: .visible) {
            Button("Enviar \(amount?.mxn ?? "") a \(contact.name)") {
                guard let amount else { return }
                do {
                    let tx = try store.transfer(to: contact, amount: amount, concept: concept)
                    Haptics.success()
                    withAnimation { receipt = tx }
                } catch {
                    Haptics.error()
                    errorMessage = error.localizedDescription
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Es una operación de práctica: no se mueve dinero real.")
        }
    }
}

struct NewContactView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    var onCreate: (Contact) -> Void

    @State private var name = ""
    @State private var bank = "Banco Ficticio"
    @State private var clabe = ""

    private let banks = ["Banco Ficticio", "Banco Ejemplo", "Banco Prueba", "Fintech Demo"]

    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && clabe.count == 18 && clabe.allSatisfy(\.isNumber)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre", text: $name)
                Picker("Banco", selection: $bank) {
                    ForEach(banks, id: \.self) { Text($0) }
                }
                TextField("CLABE (18 dígitos)", text: $clabe)
                    .keyboardType(.numberPad)
                    .onChange(of: clabe) { v in clabe = String(v.filter(\.isNumber).prefix(18)) }
                Button("Generar CLABE de prueba") { clabe = Generator.clabe() }
            }
            .navigationTitle("Nuevo destinatario")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let c = store.addContact(name: name.trimmingCharacters(in: .whitespaces), bank: bank, clabe: clabe)
                        onCreate(c)
                        dismiss()
                    }
                    .disabled(!valid)
                }
            }
        }
    }
}

// MARK: - Depositar (simulado)

struct DepositView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""
    @State private var source = "Depósito en efectivo"
    @State private var receipt: Transaction?

    private let sources = ["Depósito en efectivo", "Nómina", "Transferencia desde otro banco", "Regalo"]
    private let presets: [Double] = [100, 500, 1000, 5000]

    var body: some View {
        NavigationStack {
            if let receipt {
                ReceiptView(tx: receipt, subtitle: "Depósito recibido") { dismiss() }
            } else {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Agrega fondos de práctica a tu cuenta.").foregroundStyle(.secondary)
                    AmountField(text: $amountText)
                    HStack {
                        ForEach(presets, id: \.self) { p in
                            Button(p.mxn.replacingOccurrences(of: ".00", with: "")) {
                                amountText = String(Int(p))
                            }
                            .buttonStyle(.bordered)
                            .font(.caption)
                        }
                    }
                    Picker("Origen", selection: $source) {
                        ForEach(sources, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.menu)
                    Spacer()
                    PrimaryButton(title: "Depositar", disabled: amountText.parsedAmount == nil) {
                        guard let a = amountText.parsedAmount,
                              let tx = try? store.deposit(a, source: source + " (simulado)") else { return }
                        Haptics.success()
                        withAnimation { receipt = tx }
                    }
                }
                .padding()
                .navigationTitle("Depositar")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
            }
        }
    }
}

// MARK: - Cobrar con QR

struct ReceiveView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""
    @State private var concept = ""
    @State private var receipt: Transaction?

    private var payload: String {
        var s = "bancovin-demo://cobro?clabe=\(store.data.profile.clabe)&nombre=\(store.data.profile.name)"
        if let a = amountText.parsedAmount { s += "&monto=\(a)" }
        if !concept.isEmpty { s += "&concepto=\(concept)" }
        return s
    }

    var body: some View {
        NavigationStack {
            if let receipt {
                ReceiptView(tx: receipt, subtitle: "Cobro recibido") { dismiss() }
            } else {
                ScrollView {
                    VStack(spacing: 18) {
                        Image(uiImage: QRCode.image(from: payload))
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 220, height: 220)
                            .padding()
                            .background(.white, in: RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 6)
                        Text(store.data.profile.name).font(.headline)
                        Text("CLABE \(store.data.profile.clabe.groupedClabe)").font(.caption.monospaced()).foregroundStyle(.secondary)

                        TextField("Monto a cobrar (opcional)", text: $amountText)
                            .keyboardType(.decimalPad)
                            .padding().background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                        TextField("Concepto (opcional)", text: $concept)
                            .padding().background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                        PrimaryButton(title: "Simular que alguien me paga", disabled: amountText.parsedAmount == nil) {
                            guard let a = amountText.parsedAmount else { return }
                            let payer = ["Ana López", "Carlos Ruiz", "Cliente Demo", "Mamá"].randomElement()!
                            if let tx = try? store.receivePayment(from: payer, amount: a, concept: concept) {
                                Haptics.success()
                                withAnimation { receipt = tx }
                            }
                        }
                        Text("El QR es solo de práctica y no funciona con otros bancos.")
                            .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                    .padding()
                }
                .navigationTitle("Cobrar")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
            }
        }
    }
}

// MARK: - Pagar servicios

struct PayServiceView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss

    private let services: [(String, String)] = [
        ("Luz", "bolt.fill"), ("Agua", "drop.fill"), ("Internet", "wifi"),
        ("Teléfono", "iphone"), ("Gas", "flame.fill"), ("Streaming", "play.tv.fill")
    ]
    @State private var service: String?
    @State private var reference = ""
    @State private var amountText = ""
    @State private var errorMessage: String?
    @State private var receipt: Transaction?

    var body: some View {
        NavigationStack {
            if let receipt {
                ReceiptView(tx: receipt, subtitle: "Pago realizado") { dismiss() }
            } else if let service {
                Form {
                    Section("Servicio") { Text(service + " (demo)") }
                    Section("Datos del pago") {
                        TextField("Número de referencia", text: $reference).keyboardType(.numberPad)
                        TextField("Monto", text: $amountText).keyboardType(.decimalPad)
                    }
                    if let errorMessage {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                    Section {
                        Button("Pagar") {
                            guard let a = amountText.parsedAmount else { return }
                            do {
                                let tx = try store.payService(service + " (demo)",
                                                              reference: reference.isEmpty ? Generator.reference() : reference,
                                                              amount: a)
                                Haptics.success()
                                withAnimation { receipt = tx }
                            } catch {
                                Haptics.error()
                                errorMessage = error.localizedDescription
                            }
                        }
                        .disabled(amountText.parsedAmount == nil)
                    }
                }
                .navigationTitle("Pagar")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Atrás") { self.service = nil } } }
            } else {
                List {
                    ForEach(services.indices, id: \.self) { i in
                        Button { service = services[i].0 } label: {
                            Label(services[i].0, systemImage: services[i].1).foregroundStyle(.primary)
                        }
                    }
                }
                .navigationTitle("Servicios")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
            }
        }
    }
}

// MARK: - Apartado (ahorro)

struct SavingsView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""
    @State private var goalText = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(store.data.savings.mxn).font(.largeTitle.bold())
                        Text("Meta: \(store.data.savingsGoal.mxn)").foregroundStyle(.secondary)
                        ProgressView(value: min(store.data.savings / max(store.data.savingsGoal, 1), 1)).tint(.teal)
                    }
                    .padding(.vertical, 6)
                }
                Section("Mover dinero") {
                    TextField("Monto", text: $amountText).keyboardType(.decimalPad)
                    Button("Guardar en apartado") { run { try store.moveToSavings($0) } }
                    Button("Retirar a mi cuenta") { run { try store.withdrawSavings($0) } }
                    if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
                }
                Section("Cambiar meta") {
                    TextField("Nueva meta", text: $goalText).keyboardType(.decimalPad)
                    Button("Actualizar meta") {
                        if let g = goalText.parsedAmount { store.data.savingsGoal = g; goalText = "" }
                    }
                }
            }
            .navigationTitle("Mi apartado")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { dismiss() } } }
        }
    }

    private func run(_ op: (Double) throws -> Void) {
        guard let a = amountText.parsedAmount else { errorMessage = BankError.invalidAmount.errorDescription; return }
        do {
            try op(a)
            Haptics.success()
            errorMessage = nil
            amountText = ""
        } catch {
            Haptics.error()
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Comprobante simulado

struct ReceiptView: View {
    let tx: Transaction
    var subtitle: String
    var onDone: () -> Void

    @State private var appear = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(Theme.income)
                    .scaleEffect(appear ? 1 : 0.3)
                    .opacity(appear ? 1 : 0)
                Text(subtitle).font(.title3.bold())
                Text((tx.kind == .income ? "+" : "-") + tx.amount.mxn)
                    .font(.system(size: 40, weight: .bold, design: .rounded))

                TransactionInfoCard(tx: tx)

                Text("Comprobante de práctica · sin validez")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.orange)

                PrimaryButton(title: "Listo", action: onDone)
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appear = true } }
    }
}

struct TransactionInfoCard: View {
    let tx: Transaction

    var body: some View {
        VStack(spacing: 0) {
            row("Movimiento", tx.title)
            row("Concepto", tx.detail)
            row("Categoría", tx.category.title)
            row("Fecha", tx.date.longDate)
            row("Referencia", tx.reference)
            row("Clave de rastreo", tx.trackingKey, last: true)
        }
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        .overlay(alignment: .center) {
            Text("SIMULADO")
                .font(.system(size: 44, weight: .black))
                .foregroundStyle(.orange.opacity(0.12))
                .rotationEffect(.degrees(-18))
                .allowsHitTesting(false)
        }
    }

    private func row(_ label: String, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                Text(label).foregroundStyle(.secondary)
                Spacer()
                Text(value).multilineTextAlignment(.trailing).font(.callout.weight(.medium))
            }
            .padding()
            if !last { Divider().padding(.leading) }
        }
    }
}

// MARK: - Recargas de celular

struct RechargeView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss

    private let carriers = ["Operador Uno", "Operador Dos", "Operador Tres"]
    private let amounts: [Double] = [20, 50, 100, 150, 200, 300, 500]

    @State private var phone = ""
    @State private var carrier = "Operador Uno"
    @State private var amount: Double = 100
    @State private var error: String?
    @State private var receipt: Transaction?

    var body: some View {
        NavigationStack {
            if let receipt {
                ReceiptView(tx: receipt, subtitle: "Recarga exitosa") { dismiss() }
            } else {
                Form {
                    Section("Número") {
                        TextField("Celular (10 dígitos)", text: $phone)
                            .keyboardType(.phonePad)
                            .onChange(of: phone) { v in phone = String(v.filter(\.isNumber).prefix(10)) }
                        Button("Usar mi número") { phone = store.data.profile.phone }
                    }
                    Section("Compañía") {
                        Picker("Compañía", selection: $carrier) {
                            ForEach(carriers, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    Section("Monto") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                            ForEach(amounts, id: \.self) { a in
                                Button {
                                    amount = a
                                } label: {
                                    Text("$\(Int(a))")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(amount == a ? Theme.primary : Color(.tertiarySystemFill),
                                                    in: RoundedRectangle(cornerRadius: 10))
                                        .foregroundStyle(amount == a ? Color.white : Color.primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    if let error { Section { Text(error).foregroundStyle(.red) } }
                    Section {
                        Button("Recargar $\(Int(amount))") {
                            do {
                                let tx = try store.recharge(phone: phone, carrier: carrier, amount: amount)
                                Haptics.success()
                                withAnimation { receipt = tx }
                            } catch {
                                Haptics.error()
                                self.error = error.localizedDescription
                            }
                        }
                        .disabled(phone.count != 10)
                    } footer: {
                        Text("Recarga simulada: no llega saldo a ningún celular.")
                    }
                }
                .navigationTitle("Recargas")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { dismiss() } } }
            }
        }
    }
}
