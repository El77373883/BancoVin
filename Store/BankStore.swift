import Foundation
import SwiftUI

enum BankError: LocalizedError {
    case invalidAmount, insufficientFunds, insufficientSavings, cardFrozen, onlineDisabled, overLimit

    var errorDescription: String? {
        switch self {
        case .invalidAmount: return "Escribe un monto válido."
        case .insufficientFunds: return "Saldo insuficiente."
        case .insufficientSavings: return "No tienes tanto en tu apartado."
        case .cardFrozen: return "Tu tarjeta está congelada."
        case .onlineDisabled: return "Las compras en línea están desactivadas."
        case .overLimit: return "La compra supera tu límite diario."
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
    @Published var data: BankData {
        didSet { save() }
    }

    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("bancovin-demo.json")
    }

    init() {
        if let raw = try? Data(contentsOf: Self.fileURL),
           let decoded = try? JSONDecoder().decode(BankData.self, from: raw) {
            data = decoded
        } else {
            data = .sample()
        }
    }

    private func save() {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: Self.fileURL, options: [.atomic])
    }

    // MARK: - Onboarding

    func completeOnboarding(name: String, pin: String) {
        var fresh = BankData.sample(name: name, pin: pin)
        fresh.hasOnboarded = true
        data = fresh
    }

    func reset() {
        data = .sample()
    }

    // MARK: - Operaciones (todas simuladas)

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
    func simulateCardPurchase(online: Bool) throws -> Transaction {
        guard !data.card.isFrozen else { throw BankError.cardFrozen }
        if online && !data.card.onlinePurchases { throw BankError.onlineDisabled }

        let merchants: [(String, TxCategory, ClosedRange<Double>)] = [
            ("Café Luna", .comida, 45...120),
            ("Súper Mercadito", .compras, 200...1200),
            ("Taxi App", .transporte, 60...250),
            ("Streaming Plus", .entretenimiento, 99...299),
            ("Farmacia Salud", .salud, 80...500),
            ("Tienda Online", .compras, 150...2500)
        ]
        let pick = merchants.randomElement()!
        let amount = (Double.random(in: pick.2) * 100).rounded() / 100

        guard amount <= data.card.dailyLimit else { throw BankError.overLimit }
        guard amount <= data.balance else { throw BankError.insufficientFunds }

        let tx = Transaction(title: pick.0, detail: online ? "Compra en línea" : "Compra con tarjeta",
                             amount: amount, kind: .expense, category: pick.1)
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

    // MARK: - Estadísticas

    var monthTransactions: [Transaction] {
        let cal = Calendar.current
        return data.transactions.filter {
            cal.isDate($0.date, equalTo: Date(), toGranularity: .month) && $0.category.countsInStats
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
