import SwiftUI
import UIKit

enum HomeSheet: String, Identifiable {
    case transfer, deposit, receive, services, savings
    var id: String { rawValue }
}

struct HomeView: View {
    @EnvironmentObject var store: BankStore
    @State private var sheet: HomeSheet?
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    balanceCard
                    quickActions
                    savingsCard
                    recent
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .navigationDestination(for: Transaction.self) { TransactionDetailView(tx: $0) }
        }
        .sheet(item: $sheet) { s in
            switch s {
            case .transfer: TransferView()
            case .deposit: DepositView()
            case .receive: ReceiveView()
            case .services: PayServiceView()
            case .savings: SavingsView()
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Hola,").font(.subheadline).foregroundStyle(.secondary)
                Text(store.data.profile.name).font(.title2.bold())
            }
            Spacer()
            DemoBadge()
            Circle()
                .fill(Theme.gradient)
                .frame(width: 44, height: 44)
                .overlay(Text(String(store.data.profile.name.prefix(1))).font(.headline).foregroundStyle(.white))
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Saldo disponible").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                Spacer()
                Button {
                    store.data.hideBalance.toggle()
                } label: {
                    Image(systemName: store.data.hideBalance ? "eye.slash.fill" : "eye.fill")
                        .foregroundStyle(.white)
                }
            }
            Text(store.data.hideBalance ? "$ ••••••" : store.data.balance.mxn)
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Divider().overlay(Color.white.opacity(0.3))
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CLABE (ficticia)").font(.caption2).foregroundStyle(.white.opacity(0.7))
                    Text(store.data.profile.clabe.groupedClabe).font(.caption.monospaced()).foregroundStyle(.white)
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
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Color.white.opacity(0.2), in: Capsule())
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(20)
        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: Theme.primary.opacity(0.35), radius: 16, y: 8)
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            action("Transferir", "arrow.up.right", .transfer)
            action("Depositar", "plus", .deposit)
            action("Cobrar", "qrcode", .receive)
            action("Servicios", "bolt.fill", .services)
        }
    }

    private func action(_ title: String, _ icon: String, _ target: HomeSheet) -> some View {
        Button {
            sheet = target
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .frame(width: 52, height: 52)
                    .background(Theme.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(Theme.primary)
                Text(title).font(.caption.weight(.medium)).foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var savingsCard: some View {
        let progress = min(store.data.savings / max(store.data.savingsGoal, 1), 1)
        return Button { sheet = .savings } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Mi apartado", systemImage: "banknote.fill").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(store.data.hideBalance ? "$ ••••" : store.data.savings.mxn).font(.title3.bold())
                    Text("de \(store.data.savingsGoal.mxn)").font(.caption).foregroundStyle(.secondary)
                }
                ProgressView(value: progress).tint(.teal)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            .foregroundStyle(.primary)
        }
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Últimos movimientos").font(.headline)
            VStack(spacing: 0) {
                ForEach(store.data.transactions.prefix(6)) { tx in
                    NavigationLink(value: tx) {
                        TransactionRow(tx: tx).padding(.horizontal)
                    }
                    .buttonStyle(.plain)
                    if tx.id != store.data.transactions.prefix(6).last?.id {
                        Divider().padding(.leading, 70)
                    }
                }
                if store.data.transactions.isEmpty {
                    Text("Aún no tienes movimientos").foregroundStyle(.secondary).padding()
                }
            }
            .padding(.vertical, 8)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        }
    }
}
