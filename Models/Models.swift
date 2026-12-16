import Foundation

enum TxKind: String, Codable {
    case income, expense
}

enum TxCategory: String, Codable, CaseIterable, Identifiable {
    case deposito, transferencia, cobro, comida, transporte, compras, servicios, entretenimiento, salud, ahorro, otros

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
        case .otros: return "Otros"
        }
    }

    var icon: String {
        switch self {
        case .deposito: return "arrow.down.circle.fill"
        case .transferencia: return "arrow.left.arrow.right.circle.fill"
        case .cobro: return "qrcode"
        case .comida: return "fork.knife"
        case .transporte: return "car.fill"
        case .compras: return "bag.fill"
        case .servicios: return "bolt.fill"
        case .entretenimiento: return "gamecontroller.fill"
        case .salud: return "cross.case.fill"
        case .ahorro: return "banknote.fill"
        case .otros: return "ellipsis.circle.fill"
        }
    }

    /// Categorías que cuentan como gasto real en las estadísticas
    var countsInStats: Bool { self != .ahorro }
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

    var signedAmount: Double { kind == .income ? amount : -amount }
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

struct CardInfo: Codable, Hashable {
    var number: String
    var holder: String
    var expiry: String
    var cvv: String
    var isFrozen: Bool = false
    var onlinePurchases: Bool = true
    var dailyLimit: Double = 10_000
}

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
    var card: CardInfo
    var pin: String
    var useBiometrics: Bool
    var hideBalance: Bool
    var hasOnboarded: Bool
}

enum Generator {
    static func digits(_ n: Int) -> String {
        (0..<n).map { _ in String(Int.random(in: 0...9)) }.joined()
    }

    static func clabe() -> String { "999" + digits(15) }  // 999 = banco ficticio

    static func reference() -> String { digits(7) }

    static func trackingKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        return "BVDEMO" + f.string(from: Date()) + digits(8)
    }

    static func cardNumber() -> String {
        let raw = "4000" + digits(12)
        var out = ""
        for (i, c) in raw.enumerated() {
            if i > 0 && i % 4 == 0 { out += " " }
            out.append(c)
        }
        return out
    }
}

extension BankData {
    static func sample(name: String = "Usuario Demo", pin: String = "1234") -> BankData {
        let cal = Calendar.current
        func daysAgo(_ d: Int, hour: Int = 12) -> Date {
            let base = cal.date(byAdding: .day, value: -d, to: Date()) ?? Date()
            return cal.date(bySettingHour: hour, minute: Int.random(in: 0...59), second: 0, of: base) ?? base
        }

        let contacts = [
            Contact(name: "Ana López", bank: "Banco Ficticio", clabe: Generator.clabe()),
            Contact(name: "Carlos Ruiz", bank: "Banco Ejemplo", clabe: Generator.clabe()),
            Contact(name: "Mamá", bank: "Banco Prueba", clabe: Generator.clabe())
        ]

        let txs: [Transaction] = [
            Transaction(title: "Café Luna", detail: "Compra con tarjeta", amount: 68, kind: .expense, category: .comida, date: daysAgo(0, hour: 9)),
            Transaction(title: "Ana López", detail: "Pizza del viernes", amount: 150, kind: .expense, category: .transferencia, date: daysAgo(1, hour: 21)),
            Transaction(title: "Depósito", detail: "Nómina (simulada)", amount: 8500, kind: .income, category: .deposito, date: daysAgo(2, hour: 8)),
            Transaction(title: "Luz CFE (demo)", detail: "Pago de servicio", amount: 420, kind: .expense, category: .servicios, date: daysAgo(4)),
            Transaction(title: "Cine Estrella", detail: "Compra con tarjeta", amount: 230, kind: .expense, category: .entretenimiento, date: daysAgo(6, hour: 19)),
            Transaction(title: "Taxi App", detail: "Compra en línea", amount: 95, kind: .expense, category: .transporte, date: daysAgo(8, hour: 23)),
            Transaction(title: "Carlos Ruiz", detail: "Te devolvió lo del súper", amount: 300, kind: .income, category: .transferencia, date: daysAgo(12)),
            Transaction(title: "Súper Mercadito", detail: "Compra con tarjeta", amount: 860, kind: .expense, category: .compras, date: daysAgo(15)),
            Transaction(title: "Farmacia Salud", detail: "Compra con tarjeta", amount: 180, kind: .expense, category: .salud, date: daysAgo(20)),
            Transaction(title: "Depósito", detail: "Nómina (simulada)", amount: 8500, kind: .income, category: .deposito, date: daysAgo(32, hour: 8)),
            Transaction(title: "Internet (demo)", detail: "Pago de servicio", amount: 399, kind: .expense, category: .servicios, date: daysAgo(35)),
            Transaction(title: "Tacos El Güero", detail: "Compra con tarjeta", amount: 140, kind: .expense, category: .comida, date: daysAgo(40, hour: 22))
        ]

        return BankData(
            profile: UserProfile(name: name,
                                 email: "demo@bancovin.app",
                                 phone: "55 0000 0000",
                                 clabe: Generator.clabe(),
                                 accountNumber: Generator.digits(10)),
            balance: 12_480.50,
            savings: 2_000,
            savingsGoal: 10_000,
            transactions: txs,
            contacts: contacts,
            card: CardInfo(number: Generator.cardNumber(),
                           holder: name.uppercased(),
                           expiry: "12/30",
                           cvv: Generator.digits(3)),
            pin: pin,
            useBiometrics: true,
            hideBalance: false,
            hasOnboarded: false
        )
    }
}
