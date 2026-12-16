import Foundation
import SwiftUI
import CryptoKit

enum BankError: LocalizedError {
    case invalidAmount, insufficientFunds, insufficientSavings, cardFrozen, onlineDisabled
    case overLimit, creditExceeded, noCreditCard, creditDenied, nothingToPay

    var errorDescription: String? {
        switch self {
        case .invalidAmount: return "Escribe un monto válido."
        case .insufficientFunds: return "Saldo insuficiente."
        case .insufficientSavings: return "No tienes tanto en tu apartado."
        case .cardFrozen: return "La tarjeta está congelada."
        case .onlineDisabled: return "Las compras en línea están desactivadas."
        case .overLimit: return "La compra supera tu límite diario."
        case .creditExceeded: return "No tienes crédito disponible suficiente."
        case .noCreditCard: return "Aún no tienes tarjeta de crédito."
        case .creditDenied: return "Por ahora no pudimos aprobar tu solicitud. Mejora tu puntaje pagando a tiempo."
        case .nothingToPay: return "No tienes nada por pagar."
        }
    }
}

enum AuthError: LocalizedError {
    case emptyName, invalidEmail, invalidPhone, shortPassword, passwordsDontMatch
    case emailTaken, wrongCredentials, termsNotAccepted, userNotFound

    var errorDescription: String? {
        switch self {
        case .emptyName: return "Escribe tu nombre."
        case .invalidEmail: return "Escribe un correo válido."
        case .invalidPhone: return "El celular debe tener 10 dígitos."
        case .shortPassword: return "La contraseña debe tener al menos 6 caracteres."
        case .passwordsDontMatch: return "Las contraseñas no coinciden."
        case .emailTaken: return "Ya existe una cuenta con ese correo."
        case .wrongCredentials: return "Correo o contraseña incorrectos."
        case .termsNotAccepted: return "Acepta los términos para continuar."
        case .userNotFound: return "No encontramos una cuenta con ese correo."
        }
    }
}

struct CategoryTotal: Identifiable {
    let category: TxCategory
    let total: Double
    var id: String { category.rawValue }
}

struct MonthSummary: Identifiable {
    let id = UUID()
    let month: Date
    let income: Double
    let expense: Double
}

@MainActor
final class BankStore: ObservableObject {
    // Cuentas registradas en este teléfono
    @Published private(set) var users: [UserAccount] = []
    @Published private(set) var currentUser: UserAccount?

    // Datos del usuario con sesión iniciada
    @Published var data: BankData = .placeholder {
        didSet { saveData() }
    }

    private static var docs: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private static var usersURL: URL { docs.appendingPathComponent("bancovin-users.json") }
    private static func dataURL(for id: UUID) -> URL { docs.appendingPathComponent("bancovin-\(id.uuidString).json") }
    private static let sessionKey = "bancovin.session"

    init() {
        if let raw = try? Data(contentsOf: Self.usersURL),
           let decoded = try? JSONDecoder().decode([UserAccount].self, from: raw) {
            users = decoded
        }
        if let idString = UserDefaults.standard.string(forKey: Self.sessionKey),
           let user = users.first(where: { $0.id.uuidString == idString }),
           let raw = try? Data(contentsOf: Self.dataURL(for: user.id)),
           let decoded = try? JSONDecoder().decode(BankData.self, from: raw) {
            currentUser = user
            data = decoded
        }
    }

    // MARK: - Guardado

    private func saveUsers() {
        guard let raw = try? JSONEncoder().encode(users) else { return }
        try? raw.write(to: Self.usersURL, options: [.atomic])
    }

    private func saveData() {
        guard let user = currentUser, let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: Self.dataURL(for: user.id), options: [.atomic])
    }

    private static func hash(_ password: String, email: String) -> String {
        let input = Data((email.lowercased() + "::bancovin::" + password).utf8)
        return SHA256.hash(data: input).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Registro e inicio de sesión

    func validateRegistration(name: String, email: String, phone: String,
                              password: String, confirm: String, acceptedTerms: Bool) throws {
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { throw AuthError.emptyName }
        guard mail.contains("@"), mail.contains("."), mail.count >= 5 else { throw AuthError.invalidEmail }
        guard phone.filter(\.isNumber).count == 10 else { throw AuthError.invalidPhone }
        guard password.count >= 6 else { throw AuthError.shortPassword }
        guard password == confirm else { throw AuthError.passwordsDontMatch }
        guard acceptedTerms else { throw AuthError.termsNotAccepted }
        guard !users.contains(where: { $0.email == mail }) else { throw AuthError.emailTaken }
    }

    func register(name: String, email: String, phone: String, password: String, pin: String) {
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let account = UserAccount(name: cleanName, email: mail, phone: phone.filter(\.isNumber),
                                  passwordHash: Self.hash(password, email: mail))
        users.append(account)
        saveUsers()
        currentUser = account
        UserDefaults.standard.set(account.id.uuidString, forKey: Self.sessionKey)
        data = .newAccount(name: cleanName, email: mail, phone: account.phone, pin: pin)
    }

    func login(email: String, password: String) throws {
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard let user = users.first(where: { $0.email == mail }),
              user.passwordHash == Self.hash(password, email: mail) else {
            throw AuthError.wrongCredentials
        }
        let loaded: BankData
        if let raw = try? Data(contentsOf: Self.dataURL(for: user.id)),
           let decoded = try? JSONDecoder().decode(BankData.self, from: raw) {
            loaded = decoded
        } else {
            loaded = .newAccount(name: user.name, email: user.email, phone: user.phone, pin: "0000")
        }
        currentUser = user
        UserDefaults.standard.set(user.id.uuidString, forKey: Self.sessionKey)
        data = loaded
    }

    func resetPassword(email: String, newPassword: String, confirm: String) throws {
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard let index = users.firstIndex(where: { $0.email == mail }) else { throw AuthError.userNotFound }
        guard newPassword.count >= 6 else { throw AuthError.shortPassword }
        guard newPassword == confirm else { throw AuthError.passwordsDontMatch }
        users[index].passwordHash = Self.hash(newPassword, email: mail)
        saveUsers()
    }

    func changePassword(current: String, new: String, confirm: String) throws {
        guard let user = currentUser, let index = users.firstIndex(of: user) else { return }
        guard user.passwordHash == Self.hash(current, email: user.email) else { throw AuthError.wrongCredentials }
        guard new.count >= 6 else { throw AuthError.shortPassword }
        guard new == confirm else { throw AuthError.passwordsDontMatch }
        users[index].passwordHash = Self.hash(new, email: user.email)
        currentUser = users[index]
        saveUsers()
    }

    func logout() {
        UserDefaults.standard.removeObject(forKey: Self.sessionKey)
        currentUser = nil
        data = .placeholder
    }

    func deleteAccount() {
        guard let user = currentUser else { return }
        try? FileManager.default.removeItem(at: Self.dataURL(for: user.id))
        users.removeAll { $0.id == user.id }
        saveUsers()
        logout()
    }

    // MARK: - Operaciones simuladas

    private func record(_ tx: Transaction) {
        data.transactions.insert(tx, at: 0)
    }

    @discardableResult
    func deposit(_ amount: Double, source: String) throws -> Transaction {
        guard amount > 0 else { throw BankError.invalidAmount }
        let tx = Transaction(title: "Depósito", detail: source, amount: amount, kind: .income, category: .deposito)
        data.balance += amount
        record(tx)
        return tx
    }

    @discardableResult
    func transfer(to contact: Contact, amount: Double, concept: String) throws -> Transaction {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard amount <= data.balance else { throw BankError.insufficientFunds }
        let tx = Transaction(title: contact.name,
                             detail: concept.isEmpty ? "Transferencia" : concept,
                             amount: amount, kind: .expense, category: .transferencia)
        data.balance -= amount
        record(tx)
        return tx
    }

    @discardableResult
    func receivePayment(from name: String, amount: Double, concept: String) throws -> Transaction {
        guard amount > 0 else { throw BankError.invalidAmount }
        let tx = Transaction(title: name, detail: concept.isEmpty ? "Cobro con QR" : concept,
                             amount: amount, kind: .income, category: .cobro)
        data.balance += amount
        record(tx)
        return tx
    }

    @discardableResult
    func payService(_ service: String, reference: String, amount: Double) throws -> Transaction {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard amount <= data.balance else { throw BankError.insufficientFunds }
        let tx = Transaction(title: service, detail: "Pago de servicio · Ref. \(reference)",
                             amount: amount, kind: .expense, category: .servicios, reference: reference)
        data.balance -= amount
        record(tx)
        return tx
    }

    @discardableResult
    func recharge(phone: String, carrier: String, amount: Double) throws -> Transaction {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard amount <= data.balance else { throw BankError.insufficientFunds }
        let tx = Transaction(title: "Recarga \(carrier)", detail: "Celular \(phone)",
                             amount: amount, kind: .expense, category: .recarga)
        data.balance -= amount
        record(tx)
        return tx
    }

    func moveToSavings(_ amount: Double) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard amount <= data.balance else { throw BankError.insufficientFunds }
        data.balance -= amount
        data.savings += amount
        record(Transaction(title: "Apartado", detail: "Guardaste en tu apartado", amount: amount, kind: .expense, category: .ahorro))
    }

    func withdrawSavings(_ amount: Double) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard amount <= data.savings else { throw BankError.insufficientSavings }
        data.savings -= amount
        data.balance += amount
        record(Transaction(title: "Apartado", detail: "Retiraste de tu apartado", amount: amount, kind: .income, category: .ahorro))
    }

    func addContact(name: String, bank: String, clabe: String) -> Contact {
        let c = Contact(name: name, bank: bank, clabe: clabe)
        data.contacts.append(c)
        return c
    }

    func deleteContacts(at offsets: IndexSet) {
        data.contacts.remove(atOffsets: offsets)
    }

    // MARK: - Tarjetas

    func cardIndex(_ id: UUID) -> Int? { data.cards.firstIndex { $0.id == id } }

    func createVirtualCard() -> BankCard {
        let count = data.cards.filter { $0.type == .virtual }.count
        let card = BankCard(type: .virtual, nickname: "Virtual \(count + 1)",
                            number: Generator.cardNumber(prefix: "4111"),
                            holder: data.profile.name.uppercased(),
                            expiry: Generator.expiry(yearsAhead: 1), cvv: Generator.digits(3),
                            style: 2 + (count % 3), dailyLimit: 3_000)
        data.cards.append(card)
        return card
    }

    func deleteCard(_ id: UUID) {
        data.cards.removeAll { $0.id == id && $0.type == .virtual }
    }

    @discardableResult
    func simulatePurchase(cardID: UUID, online: Bool) throws -> Transaction {
        guard let i = cardIndex(cardID) else { throw BankError.invalidAmount }
        let card = data.cards[i]
        guard !card.isFrozen else { throw BankError.cardFrozen }
        if online && !card.onlinePurchases { throw BankError.onlineDisabled }

        let merchants: [(String, TxCategory, ClosedRange<Double>)] = [
            ("Café Luna", .comida, 45...120),
            ("Tacos El Güero", .comida, 90...260),
            ("Súper Mercadito", .compras, 200...1200),
            ("Taxi App", .transporte, 60...250),
            ("Streaming Plus", .entretenimiento, 99...299),
            ("Farmacia Salud", .salud, 80...500),
            ("Tienda Online", .compras, 150...2500)
        ]
        let pick = merchants.randomElement()!
        let amount = (Double.random(in: pick.2) * 100).rounded() / 100
        guard amount <= card.dailyLimit else { throw BankError.overLimit }

        if card.type == .credit {
            guard amount <= card.available else { throw BankError.creditExceeded }
            data.cards[i].used += amount
        } else {
            guard amount <= data.balance else { throw BankError.insufficientFunds }
            data.balance -= amount
        }

        let tx = Transaction(title: pick.0,
                             detail: "\(online ? "Compra en línea" : "Compra en tienda") · \(card.type.title) ••\(card.last4)",
                             amount: amount, kind: .expense, category: pick.1)
        record(tx)

        if pick.1 == .comida && data.activePromos.contains("cashback") {
            let back = (amount * 0.05 * 100).rounded() / 100
            data.balance += back
            record(Transaction(title: "Cashback 5%", detail: "Por tu compra en \(pick.0)", amount: back,
                               kind: .income, category: .cashback))
        }
        return tx
    }

    // MARK: - Crédito

    func requestCreditCard() throws -> BankCard {
        if let existing = data.creditCard { return existing }
        guard data.creditScore >= 600 else { throw BankError.creditDenied }
        let limit = Double((data.creditScore - 550) * 150).rounded()
        let card = BankCard(type: .credit, nickname: "Tarjeta de crédito",
                            number: Generator.cardNumber(prefix: "5200"),
                            holder: data.profile.name.uppercased(),
                            expiry: Generator.expiry(), cvv: Generator.digits(3),
                            style: 1, dailyLimit: 20_000, creditLimit: max(limit, 5_000), used: 0)
        data.cards.append(card)
        record(Transaction(title: "Tarjeta de crédito aprobada", detail: "Línea de \(card.creditLimit.mxn)",
                           amount: 0, kind: .income, category: .credito))
        return card
    }

    func payCreditCard(_ amount: Double) throws {
        guard let card = data.creditCard, let i = cardIndex(card.id) else { throw BankError.noCreditCard }
        guard card.used > 0 else { throw BankError.nothingToPay }
        guard amount > 0 else { throw BankError.invalidAmount }
        let pay = min(amount, card.used)
        guard pay <= data.balance else { throw BankError.insufficientFunds }
        data.balance -= pay
        data.cards[i].used -= pay
        if pay >= card.used { data.creditScore = min(data.creditScore + 8, 850) }
        record(Transaction(title: "Pago a tarjeta de crédito", detail: "Tarjeta ••\(card.last4)",
                           amount: pay, kind: .expense, category: .tarjeta))
    }

    var maxLoanAmount: Double {
        Double(max(data.creditScore - 500, 50)) * 300
    }

    static let loanRate = 0.24  // 24% anual simulado

    @discardableResult
    func requestLoan(amount: Double, months: Int) throws -> Loan {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard amount <= maxLoanAmount, data.creditScore >= 580 else { throw BankError.creditDenied }
        let loan = Loan(amount: amount, months: months, annualRate: Self.loanRate,
                        monthlyPayment: Loan.payment(amount: amount, months: months, annualRate: Self.loanRate))
        data.loans.insert(loan, at: 0)
        data.balance += amount
        record(Transaction(title: "Préstamo personal", detail: "\(months) meses · Depósito a tu cuenta",
                           amount: amount, kind: .income, category: .credito))
        return loan
    }

    func payInstallment(_ loanID: UUID) throws {
        guard let i = data.loans.firstIndex(where: { $0.id == loanID }) else { return }
        let loan = data.loans[i]
        guard !loan.isPaidOff else { throw BankError.nothingToPay }
        guard loan.monthlyPayment <= data.balance else { throw BankError.insufficientFunds }
        data.balance -= loan.monthlyPayment
        data.loans[i].paidInstallments += 1
        data.creditScore = min(data.creditScore + (data.loans[i].isPaidOff ? 25 : 4), 850)
        record(Transaction(title: "Mensualidad de préstamo",
                           detail: "Pago \(data.loans[i].paidInstallments) de \(loan.months)",
                           amount: loan.monthlyPayment, kind: .expense, category: .credito))
    }

    // MARK: - Promociones

    func isPromoActive(_ id: String) -> Bool { data.activePromos.contains(id) }

    func togglePromo(_ id: String) {
        if let i = data.activePromos.firstIndex(of: id) {
            data.activePromos.remove(at: i)
        } else {
            data.activePromos.append(id)
        }
    }

    // MARK: - Estadísticas

    var monthTransactions: [Transaction] {
        let cal = Calendar.current
        return data.transactions.filter {
            cal.isDate($0.date, equalTo: Date(), toGranularity: .month) && $0.category.countsInStats && $0.amount > 0
        }
    }

    var monthIncome: Double {
        monthTransactions.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    var monthExpense: Double {
        monthTransactions.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    var spendingByCategory: [CategoryTotal] {
        var totals: [TxCategory: Double] = [:]
        for tx in monthTransactions where tx.kind == .expense {
            totals[tx.category, default: 0] += tx.amount
        }
        return totals.map { CategoryTotal(category: $0.key, total: $0.value) }.sorted { $0.total > $1.total }
    }

    var lastSixMonths: [MonthSummary] {
        let cal = Calendar.current
        let startOfThisMonth = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        return (0..<6).reversed().compactMap { offset in
            guard let month = cal.date(byAdding: .month, value: -offset, to: startOfThisMonth) else { return nil }
            let txs = data.transactions.filter {
                cal.isDate($0.date, equalTo: month, toGranularity: .month) && $0.category.countsInStats
            }
            let inc = txs.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
            let exp = txs.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
            return MonthSummary(month: month, income: inc, expense: exp)
        }
    }
}
