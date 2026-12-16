import SwiftUI
import UIKit
import Combine

enum HomeSheet: Identifiable {
    case transfer, deposit, receive, services, recharge, savings, stats, notifications
    case promo(Promo)

    var id: String {
        switch self {
        case .transfer: return "transfer"
        case .deposit: return "deposit"
        case .receive: return "receive"
        case .services: return "services"
        case .recharge: return "recharge"
        case .savings: return "savings"
        case .stats: return "stats"
        case .notifications: return "notifications"
        case .promo(let p): return "promo-" + p.id
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var store: BankStore
    @EnvironmentObject var router: TabRouter
    @State private var sheet: HomeSheet?
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    VStack(spacing: 22) {
                        quickActions
                            .padding(.top, -34)
                        PromoCarousel { promo in sheet = .promo(promo) }
                        if let card = store.data.creditCard {
                            creditSummary(card)
                        }
                        savingsCard
                        recent
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
            }
            .background(Color(.systemGroupedBackground))
            .ignoresSafeArea(edges: .top)
            .navigationDestination(for: Transaction.self) { TransactionDetailView(tx: $0) }
        }
        .sheet(item: $sheet) { s in
            switch s {
            case .transfer: TransferView()
            case .deposit: DepositView()
            case .receive: ReceiveView()
            case .services: PayServiceView()
            case .recharge: RechargeView()
            case .savings: SavingsView()
            case .stats: StatsView()
            case .notifications: NotificationsView()
            case .promo(let p):
                PromoDetailView(promo: p) { action in
                    sheet = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        switch action {
                        case "credito", "prestamo": router.selected = .credit
                        case "ahorro": sheet = .savings
                        default: break
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: Encabezado con saldo

    private var headerSection: some View {
        ZStack(alignment: .top) {
            Theme.gradient
            Circle().fill(Color.white.opacity(0.07)).frame(width: 320).offset(x: 160, y: -60)
            Circle().fill(Theme.accent.opacity(0.25)).frame(width: 220).blur(radius: 50).offset(x: -150, y: 120)

            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 44, height: 44)
                        .overlay(Text(String(store.data.profile.name.prefix(1))).font(.headline))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(greeting).font(.caption).opacity(0.8)
                        Text(store.data.profile.name.components(separatedBy: " ").first ?? "")
                            .font(.headline)
                    }
                    Spacer()
                    DemoBadge()
                    Button { sheet = .notifications } label: {
                        Image(systemName: "bell.fill")
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.15), in: Circle())
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text("Saldo disponible").font(.subheadline).opacity(0.85)
                        Button {
                            withAnimation { store.data.hideBalance.toggle() }
                        } label: {
                            Image(systemName: store.data.hideBalance ? "eye.slash.fill" : "eye.fill").font(.subheadline)
                        }
                    }
                    Text(store.data.hideBalance ? "$ ••••••" : store.data.balance.mxn)
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CLABE").font(.caption2).opacity(0.7)
                        Text(store.data.profile.clabe.groupedClabe).font(.caption.monospaced())
                    }
                    Spacer()
                    Button {
                        UIPasteboard.general.string = store.data.profile.clabe
                        Haptics.success()
                        copied = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                    } label: {
                        Label(copied ? "Copiada" : "Copiar", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Color.white.opacity(0.2), in: Capsule())
                    }
                }
                .padding(12)
                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.top, 64)
            .padding(.bottom, 56)
        }
        .clipShape(RoundedCorner(radius: 32, corners: [.bottomLeft, .bottomRight]))
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return "Buenos días"
        case 12..<19: return "Buenas tardes"
        default: return "Buenas noches"
        }
    }

    // MARK: Accesos rápidos

    private var quickActions: some View {
        let items: [(String, String, Color, () -> Void)] = [
            ("Enviar", "paperplane.fill", Theme.primary, { sheet = .transfer }),
            ("Recibir", "qrcode", Theme.accent, { sheet = .receive }),
            ("Depositar", "plus.circle.fill", Theme.income, { sheet = .deposit }),
            ("Servicios", "bolt.fill", .orange, { sheet = .services }),
            ("Recargas", "iphone.gen3", .cyan, { sheet = .recharge }),
            ("Apartado", "banknote.fill", .teal, { sheet = .savings }),
            ("Crédito", "chart.line.uptrend.xyaxis", .indigo, { router.selected = .credit }),
            ("Análisis", "chart.pie.fill", .pink, { sheet = .stats })
        ]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 16) {
            ForEach(items.indices, id: \.self) { i in
                Button(action: items[i].3) {
                    VStack(spacing: 8) {
                        Image(systemName: items[i].1)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(items[i].2)
                            .frame(width: 50, height: 50)
                            .background(items[i].2.opacity(0.13), in: RoundedRectangle(cornerRadius: 16))
                        Text(items[i].0).font(.caption.weight(.medium)).foregroundStyle(.primary)
                    }
                }
            }
        }
        .padding(.vertical, 18)
        .padding(.horizontal, 8)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
    }

    // MARK: Resumen de tarjeta de crédito

    private func creditSummary(_ card: BankCard) -> some View {
        Button { router.selected = .credit } label: {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Theme.cardGradient(style: card.style))
                    .frame(width: 54, height: 36)
                    .overlay(Text("••\(card.last4)").font(.caption2.bold()).foregroundStyle(.white))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tarjeta de crédito").font(.subheadline.weight(.semibold))
                    ProgressView(value: card.used / max(card.creditLimit, 1)).tint(Theme.primary)
                    Text("Disponible \(card.available.mxn) de \(card.creditLimit.mxn)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            .foregroundStyle(.primary)
        }
    }

    private var savingsCard: some View {
        let progress = min(store.data.savings / max(store.data.savingsGoal, 1), 1)
        return Button { sheet = .savings } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.teal.opacity(0.2), lineWidth: 6)
                    Circle().trim(from: 0, to: progress)
                        .stroke(Color.teal, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(progress * 100))%").font(.caption2.bold())
                }
                .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Mi apartado").font(.subheadline.weight(.semibold))
                    Text(store.data.hideBalance ? "$ ••••" : store.data.savings.mxn).font(.title3.bold())
                    Text("Meta: \(store.data.savingsGoal.mxn)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            .foregroundStyle(.primary)
        }
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Últimos movimientos").font(.headline)
                Spacer()
                Button("Ver todo") { router.selected = .movements }.font(.subheadline.weight(.semibold))
            }
            VStack(spacing: 0) {
                let items = Array(store.data.transactions.prefix(5))
                ForEach(items) { tx in
                    NavigationLink(value: tx) {
                        TransactionRow(tx: tx).padding(.horizontal)
                    }
                    .buttonStyle(.plain)
                    if tx.id != items.last?.id {
                        Divider().padding(.leading, 70)
                    }
                }
                if items.isEmpty {
                    Text("Aún no tienes movimientos").foregroundStyle(.secondary).padding()
                }
            }
            .padding(.vertical, 8)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        }
    }
}

// MARK: - Carrusel de promociones

struct PromoCarousel: View {
    var onTap: (Promo) -> Void
    @State private var index = 0
    private let timer = Timer.publish(every: 4.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Promociones para ti").font(.headline)
                Spacer()
            }
            TabView(selection: $index) {
                ForEach(Promo.all.indices, id: \.self) { i in
                    Button { onTap(Promo.all[i]) } label: { PromoBanner(promo: Promo.all[i]) }
                        .buttonStyle(.plain)
                        .tag(i)
                        .padding(.horizontal, 2)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 140)
            HStack(spacing: 6) {
                ForEach(Promo.all.indices, id: \.self) { i in
                    Capsule()
                        .fill(i == index ? Theme.primary : Color.secondary.opacity(0.3))
                        .frame(width: i == index ? 18 : 6, height: 6)
                        .animation(.spring(), value: index)
                }
            }
        }
        .onReceive(timer) { _ in
            withAnimation(.easeInOut) { index = (index + 1) % Promo.all.count }
        }
    }
}

struct PromoBanner: View {
    let promo: Promo

    var body: some View {
        ZStack(alignment: .leading) {
            LinearGradient(colors: promo.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: promo.icon)
                .font(.system(size: 110))
                .foregroundStyle(.white.opacity(0.15))
                .rotationEffect(.degrees(-12))
                .offset(x: 210, y: 10)
            VStack(alignment: .leading, spacing: 6) {
                Text("PROMO").font(.caption2.weight(.heavy)).opacity(0.8)
                Text(promo.title).font(.title3.bold()).lineLimit(2)
                Text(promo.subtitle).font(.caption).opacity(0.9)
                Text("Ver más →").font(.caption.bold())
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.white.opacity(0.22), in: Capsule())
                    .padding(.top, 2)
            }
            .foregroundStyle(.white)
            .padding(18)
            .frame(maxWidth: 260, alignment: .leading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}

struct PromoDetailView: View {
    @EnvironmentObject var store: BankStore
    let promo: Promo
    var onAction: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            PromoBanner(promo: promo).frame(height: 150)
            Text(promo.title).font(.title2.bold())
            Text(promo.detail).foregroundStyle(.secondary)
            if promo.id == "cashback" {
                Label(store.isPromoActive("cashback") ? "Promoción activa" : "Promoción inactiva",
                      systemImage: store.isPromoActive("cashback") ? "checkmark.seal.fill" : "circle.dashed")
                    .foregroundStyle(store.isPromoActive("cashback") ? Theme.income : Color.secondary)
            }
            Spacer()
            PrimaryButton(title: buttonTitle) {
                if promo.id == "cashback" {
                    store.togglePromo("cashback")
                    Haptics.success()
                } else {
                    onAction(promo.id)
                }
            }
        }
        .padding()
    }

    private var buttonTitle: String {
        if promo.id == "cashback" {
            return store.isPromoActive("cashback") ? "Desactivar cashback" : promo.action
        }
        return promo.action
    }
}

// MARK: - Notificaciones

struct NotificationsView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.data.transactions.prefix(15)) { tx in
                    HStack(alignment: .top, spacing: 12) {
                        CategoryIcon(category: tx.category, size: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(message(for: tx)).font(.subheadline)
                            Text(tx.date.shortDayTime).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Notificaciones")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { dismiss() } } }
        }
    }

    private func message(for tx: Transaction) -> String {
        switch tx.kind {
        case .income: return "Recibiste \(tx.amount.mxn) · \(tx.title)"
        case .expense: return "Pagaste \(tx.amount.mxn) · \(tx.title)"
        }
    }
}

// MARK: - Esquinas redondeadas selectivas

struct RoundedCorner: Shape {
    var radius: CGFloat
    var corners: UIRectCorner

    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(roundedRect: rect, byRoundingCorners: corners,
                          cornerRadii: CGSize(width: radius, height: radius)).cgPath)
    }
}
