import Foundation

// MARK: - Cuenta de usuario (login)

struct UserAccount: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var email: String
    var phone: String
    var passwordHash: String
    var createdAt: Date = Date()
}

// MARK: - Movimientos

enum TxKind: String, Codable {
    case income, expense
}

enum TxCategory: String, Codable, CaseIterable, Identifiable {
    case deposito, transferencia, cobro, comida, transporte, compras, servicios
    case entretenimiento, salud, ahorro, credito, tarjeta, recarga, cashback, otros

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deposito: return "Depósito"
        case .transferencia: return "Transferencia"
        case .cobro: return "Cobro"
        case .comida: return "Comida"
        case .transporte: return "Transporte"
        case .compras: return "Compras"
        case .servicios: return "Servicios"
        case .entretenimiento: return "Entretenimiento"
        case .salud: return "Salud"
        case .ahorro: return "Apartado"
        case .credito: return "Crédito"
        case .tarjeta: return "Pago de tarjeta"
        case .recarga: return "Recarga"
        case .cashback: return "Cashback"
        case .otros: return "Otros"
        }
    }

    var icon: String {
        switch self {
        case .deposito: return "arrow.down.circle.fill"
        case .transferencia: return "paperplane.fill"
        case .cobro: return "qrcode"
        case .comida: return "fork.knife"
        case .transporte: return "car.fill"
        case .compras: return "bag.fill"
        case .servicios: return "bolt.fill"
        case .entretenimiento: return "gamecontroller.fill"
        case .salud: return "cross.case.fill"
        case .ahorro: return "banknote.fill"
        case .credito: return "chart.line.uptrend.xyaxis"
        case .tarjeta: return "creditcard.fill"
        case .recarga: return "iphone.gen3"
        case .cashback: return "gift.fill"
        case .otros: return "ellipsis.circle.fill"
        }
    }

    /// Movimientos internos que no cuentan como ingreso o gasto real en las gráficas
    var countsInStats: Bool { self != .ahorro && self != .tarjeta }
}

struct Transaction: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var detail: String
    var amount: Double
    var kind: TxKind
    var category: TxCategory
    var date: Date
    var reference: String
    var trackingKey: String

    init(id: UUID = UUID(),
         title: String,
         detail: String,
         amount: Double,
         kind: TxKind,
         category: TxCategory,
         date: Date = Date(),
         reference: String = Generator.reference(),
         trackingKey: String = Generator.trackingKey()) {
        self.id = id
        self.title = title
        self.detail = detail
        self.amount = amount
        self.kind = kind
        self.category = category
        self.date = date
        self.reference = reference
        self.trackingKey = trackingKey
    }
}

struct Contact: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var bank: String
    var clabe: String

    var initials: String {
        let parts = name.split(separator: " ").prefix(2)
        return parts.compactMap { $0.first.map(String.init) }.joined().uppercased()
    }
}

// MARK: - Tarjetas

enum CardType: String, Codable {
    case debit, credit, virtual

    var title: String {
        switch self {
        case .debit: return "Débito"
        case .credit: return "Crédito"
        case .virtual: return "Virtual"
        }
    }
}

struct BankCard: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var type: CardType
    var nickname: String
    var number: String
    var holder: String
    var expiry: String
    var cvv: String
    var style: Int                // índice de color
    var isFrozen: Bool = false
    var onlinePurchases: Bool = true
    var dailyLimit: Double = 10_000
    // Solo para crédito
    var creditLimit: Double = 0
    var used: Double = 0

    var available: Double { max(creditLimit - used, 0) }
    var last4: String { String(number.suffix(4)) }
}

// MARK: - Préstamos

struct Loan: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var amount: Double
    var months: Int
    var annualRate: Double
    var monthlyPayment: Double
    var paidInstallments: Int = 0
    var startDate: Date = Date()

    var remainingInstallments: Int { max(months - paidInstallments, 0) }
    var isPaidOff: Bool { paidInstallments >= months }
    var progress: Double { Double(paidInstallments) / Double(max(months, 1)) }
    var remainingTotal: Double { Double(remainingInstallments) * monthlyPayment }

    /// Cuota fija (sistema francés)
    static func payment(amount: Double, months: Int, annualRate: Double) -> Double {
        let r = annualRate / 12
        guard r > 0 else { return amount / Double(months) }
        let factor = pow(1 + r, Double(months))
        return (amount * r * factor / (factor - 1) * 100).rounded() / 100
    }
}

// MARK: - Datos del banco por usuario

struct UserProfile: Codable, Hashable {
    var name: String
    var email: String
    var phone: String
    var clabe: String
    var accountNumber: String
}

struct BankData: Codable {
    var profile: UserProfile
    var balance: Double
    var savings: Double
    var savingsGoal: Double
    var transactions: [Transaction]
    var contacts: [Contact]
    var cards: [BankCard]
    var loans: [Loan]
    var creditScore: Int
    var activePromos: [String]
    var pin: String
    var useBiometrics: Bool
    var hideBalance: Bool

    var debitCard: BankCard? { cards.first { $0.type == .debit } }
    var creditCard: BankCard? { cards.first { $0.type == .credit } }
}

// MARK: - Generadores de datos ficticios

enum Generator {
    static func digits(_ n: Int) -> String {
        (0..<n).map { _ in String(Int.random(in: 0...9)) }.joined()
    }

    static func clabe() -> String { "999" + digits(15) }   // 999 = banco ficticio

    static func reference() -> String { digits(7) }

    static func trackingKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        return "BVDEMO" + f.string(from: Date()) + digits(8)
    }

    static func cardNumber(prefix: String = "4000") -> String {
        let raw = prefix + digits(16 - prefix.count)
        var out = ""
        for (i, c) in raw.enumerated() {
            if i > 0 && i % 4 == 0 { out += " " }
            out.append(c)
        }
        return out
    }

    static func expiry(yearsAhead: Int = 4) -> String {
        let cal = Calendar.current
        let d = cal.date(byAdding: .year, value: yearsAhead, to: Date()) ?? Date()
        let f = DateFormatter()
        f.dateFormat = "MM/yy"
        return f.string(from: d)
    }
}

extension BankData {
    static func newAccount(name: String, email: String, phone: String, pin: String) -> BankData {
        let cal = Calendar.current
        func daysAgo(_ d: Int, hour: Int = 12) -> Date {
            let base = cal.date(byAdding: .day, value: -d, to: Date()) ?? Date()
            return cal.date(bySettingHour: hour, minute: Int.random(in: 0...59), second: 0, of: base) ?? base
        }

        let txs: [Transaction] = [
            Transaction(title: "Bono de bienvenida", detail: "Saldo de práctica para probar la app", amount: 5000,
                        kind: .income, category: .deposito, date: Date()),
            Transaction(title: "Café Luna", detail: "Compra con tarjeta", amount: 68, kind: .expense, category: .comida, date: daysAgo(1, hour: 9)),
            Transaction(title: "Depósito", detail: "Nómina (simulada)", amount: 8500, kind: .income, category: .deposito, date: daysAgo(3, hour: 8)),
            Transaction(title: "Luz (demo)", detail: "Pago de servicio", amount: 420, kind: .expense, category: .servicios, date: daysAgo(5)),
            Transaction(title: "Cine Estrella", detail: "Compra con tarjeta", amount: 230, kind: .expense, category: .entretenimiento, date: daysAgo(8, hour: 19)),
            Transaction(title: "Súper Mercadito", detail: "Compra con tarjeta", amount: 860, kind: .expense, category: .compras, date: daysAgo(15)),
            Transaction(title: "Depósito", detail: "Nómina (simulada)", amount: 8500, kind: .income, category: .deposito, date: daysAgo(33, hour: 8)),
            Transaction(title: "Tacos El Güero", detail: "Compra con tarjeta", amount: 140, kind: .expense, category: .comida, date: daysAgo(40, hour: 22)),
            Transaction(title: "Internet (demo)", detail: "Pago de servicio", amount: 399, kind: .expense, category: .servicios, date: daysAgo(45))
        ]

        let debit = BankCard(type: .debit, nickname: "Tarjeta de débito",
                             number: Generator.cardNumber(), holder: name.uppercased(),
                             expiry: Generator.expiry(), cvv: Generator.digits(3), style: 0)

        return BankData(
            profile: UserProfile(name: name, email: email, phone: phone,
                                 clabe: Generator.clabe(), accountNumber: Generator.digits(10)),
            balance: 20_342.00,
            savings: 1_500,
            savingsGoal: 10_000,
            transactions: txs,
            contacts: [
                Contact(name: "Ana López", bank: "Banco Ficticio", clabe: Generator.clabe()),
                Contact(name: "Carlos Ruiz", bank: "Banco Ejemplo", clabe: Generator.clabe()),
                Contact(name: "Mamá", bank: "BancoVin", clabe: Generator.clabe())
            ],
            cards: [debit],
            loans: [],
            creditScore: 680,
            activePromos: [],
            pin: pin,
            useBiometrics: true,
            hideBalance: false
        )
    }

    static let placeholder = BankData.newAccount(name: "", email: "", phone: "", pin: "0000")
}
