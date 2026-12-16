import SwiftUI
import CoreImage.CIFilterBuiltins
import UIKit

enum Theme {
    static let primary = Color(red: 0.42, green: 0.27, blue: 0.95)
    static let deep = Color(red: 0.22, green: 0.13, blue: 0.62)
    static let accent = Color(red: 0.13, green: 0.71, blue: 0.86)
    static let income = Color(red: 0.13, green: 0.68, blue: 0.40)

    static let gradient = LinearGradient(colors: [primary, deep],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cardGradient = LinearGradient(colors: [Color(red: 0.10, green: 0.10, blue: 0.18), primary],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)
    static func cardGradient(style: Int) -> LinearGradient {
        let palettes: [[Color]] = [
            [Color(red: 0.10, green: 0.10, blue: 0.18), Color(red: 0.42, green: 0.27, blue: 0.95)],
            [Color(red: 0.05, green: 0.05, blue: 0.08), Color(red: 0.30, green: 0.30, blue: 0.36)],
            [Color(red: 0.95, green: 0.35, blue: 0.45), Color(red: 0.98, green: 0.62, blue: 0.30)],
            [Color(red: 0.10, green: 0.60, blue: 0.55), Color(red: 0.15, green: 0.40, blue: 0.80)],
            [Color(red: 0.55, green: 0.25, blue: 0.85), Color(red: 0.95, green: 0.40, blue: 0.75)]
        ]
        let colors = palettes[abs(style) % palettes.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let frozenGradient = LinearGradient(colors: [Color.gray.opacity(0.8), Color(red: 0.55, green: 0.75, blue: 0.9)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
}

private let mxnFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.currencyCode = "MXN"
    f.locale = Locale(identifier: "es_MX")
    return f
}()

extension Double {
    var mxn: String { mxnFormatter.string(from: NSNumber(value: self)) ?? "$\(self)" }
}

extension String {
    var parsedAmount: Double? {
        let cleaned = self
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard let v = Double(cleaned), v > 0 else { return nil }
        return (v * 100).rounded() / 100
    }

    var groupedClabe: String {
        var out = ""
        for (i, c) in self.enumerated() {
            if i > 0 && i % 4 == 0 { out += " " }
            out.append(c)
        }
        return out
    }
}

extension TxCategory {
    var color: Color {
        switch self {
        case .deposito: return Theme.income
        case .transferencia: return Theme.primary
        case .cobro: return Theme.accent
        case .comida: return .orange
        case .transporte: return .blue
        case .compras: return .pink
        case .servicios: return .yellow
        case .entretenimiento: return .purple
        case .salud: return .red
        case .ahorro: return .teal
        case .credito: return .indigo
        case .tarjeta: return .mint
        case .recarga: return .cyan
        case .cashback: return .pink
        case .otros: return .gray
        }
    }
}

extension Date {
    var shortDayTime: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateFormat = "d MMM · HH:mm"
        return f.string(from: self)
    }

    var longDate: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateStyle = .long
        f.timeStyle = .short
        return f.string(from: self)
    }

    var dayHeader: String {
        let cal = Calendar.current
        if cal.isDateInToday(self) { return "Hoy" }
        if cal.isDateInYesterday(self) { return "Ayer" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateFormat = "EEEE d 'de' MMMM"
        return f.string(from: self).capitalized
    }
}

// MARK: - Componentes reutilizables

struct DemoBadge: View {
    var body: some View {
        Text("DEMO")
            .font(.caption2.weight(.heavy))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.orange, in: Capsule())
            .foregroundStyle(.white)
    }
}

struct CategoryIcon: View {
    let category: TxCategory
    var size: CGFloat = 42

    var body: some View {
        Image(systemName: category.icon)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(category.color)
            .frame(width: size, height: size)
            .background(category.color.opacity(0.15), in: RoundedRectangle(cornerRadius: size * 0.3))
    }
}

struct TransactionRow: View {
    let tx: Transaction

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(category: tx.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(tx.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text((tx.kind == .income ? "+" : "-") + tx.amount.mxn)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tx.kind == .income ? Theme.income : .primary)
                Text(tx.date.shortDayTime).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PrimaryButton: View {
    let title: String
    var disabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(disabled ? AnyShapeStyle(Color.gray.opacity(0.4)) : AnyShapeStyle(Theme.gradient),
                            in: RoundedRectangle(cornerRadius: 16))
                .foregroundStyle(.white)
        }
        .disabled(disabled)
    }
}

struct AmountField: View {
    @Binding var text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("$").font(.system(size: 40, weight: .bold)).foregroundStyle(.secondary)
            TextField("0.00", text: $text)
                .keyboardType(.decimalPad)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
        }
        .padding(.vertical, 8)
    }
}

enum QRCode {
    static func image(from string: String) -> UIImage {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        if let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
           let cg = context.createCGImage(output, from: output.extent) {
            return UIImage(cgImage: cg)
        }
        return UIImage(systemName: "xmark.circle") ?? UIImage()
    }
}

enum Haptics {
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}
