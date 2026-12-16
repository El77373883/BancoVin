import SwiftUI

struct CardsView: View {
    @EnvironmentObject var store: BankStore
    @State private var selectedID: UUID?
    @State private var showDetails = false
    @State private var flipped = false
    @State private var message: String?
    @State private var isError = false
    @State private var confirmDelete = false

    private var cards: [BankCard] { store.data.cards }

    private var currentIndex: Int? {
        guard let id = selectedID ?? cards.first?.id else { return nil }
        return store.cardIndex(id)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    carousel
                    if let i = currentIndex {
                        cardInfo(store.data.cards[i])
                        controls(i)
                        tryCard(store.data.cards[i])
                    }
                    addCardButton
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Mis tarjetas")
            .onAppear { if selectedID == nil { selectedID = cards.first?.id } }
            .onChange(of: selectedID) { _ in
                flipped = false
                message = nil
            }
            .confirmationDialog("¿Eliminar esta tarjeta virtual?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let id = selectedID {
                        store.deleteCard(id)
                        selectedID = store.data.cards.first?.id
                    }
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
    }

    // MARK: Carrusel de tarjetas

    private var carousel: some View {
        VStack(spacing: 10) {
            TabView(selection: $selectedID) {
                ForEach(cards) { card in
                    CardFace(card: card, showDetails: showDetails, flipped: card.id == selectedID && flipped)
                        .padding(.horizontal, 24)
                        .tag(Optional(card.id))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { flipped.toggle() }
                        }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 230)

            HStack(spacing: 6) {
                ForEach(cards) { card in
                    Capsule()
                        .fill(card.id == (selectedID ?? cards.first?.id) ? Theme.primary : Color.secondary.opacity(0.3))
                        .frame(width: card.id == (selectedID ?? cards.first?.id) ? 18 : 6, height: 6)
                }
            }
            Text("Desliza para cambiar · toca para voltear").font(.caption).foregroundStyle(.secondary)
        }
    }

    // MARK: Información

    private func cardInfo(_ card: BankCard) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.nickname).font(.headline)
                    Text("\(card.type.title) · ••\(card.last4)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if card.isFrozen {
                    Label("Congelada", systemImage: "snowflake").font(.caption.bold())
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.blue.opacity(0.15), in: Capsule())
                        .foregroundStyle(.blue)
                }
            }
            if card.type == .credit {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: card.used / max(card.creditLimit, 1)).tint(Theme.primary)
                    HStack {
                        stat("Usado", card.used.mxn)
                        Spacer()
                        stat("Disponible", card.available.mxn)
                        Spacer()
                        stat("Límite", card.creditLimit.mxn)
                    }
                }
            } else {
                HStack {
                    stat("Saldo de tu cuenta", store.data.balance.mxn)
                    Spacer()
                    stat("Límite diario", card.dailyLimit.mxn)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.semibold))
        }
    }

    // MARK: Controles

    private func controls(_ i: Int) -> some View {
        VStack(spacing: 0) {
            Toggle(isOn: $store.data.cards[i].isFrozen) {
                Label("Congelar tarjeta", systemImage: "snowflake")
            }
            .padding()
            Divider().padding(.leading)
            Toggle(isOn: $store.data.cards[i].onlinePurchases) {
                Label("Compras en línea", systemImage: "globe")
            }
            .padding()
            Divider().padding(.leading)
            Toggle(isOn: $showDetails) {
                Label("Mostrar datos de la tarjeta", systemImage: "eye")
            }
            .padding()
            Divider().padding(.leading)
            VStack(alignment: .leading) {
                Label("Límite diario: \(store.data.cards[i].dailyLimit.mxn)", systemImage: "gauge.medium")
                Slider(value: $store.data.cards[i].dailyLimit, in: 500...50_000, step: 500)
            }
            .padding()
            Divider().padding(.leading)
            HStack {
                Label("Apodo", systemImage: "pencil")
                TextField("Apodo", text: $store.data.cards[i].nickname)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
            }
            .padding()
            if store.data.cards[i].type == .virtual {
                Divider().padding(.leading)
                Button(role: .destructive) { confirmDelete = true } label: {
                    Label("Eliminar tarjeta virtual", systemImage: "trash")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }

    private func tryCard(_ card: BankCard) -> some View {
        VStack(spacing: 12) {
            Text("Probar esta tarjeta").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 12) {
                Button { purchase(card.id, online: false) } label: {
                    Label("En tienda", systemImage: "cart.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button { purchase(card.id, online: true) } label: {
                    Label("En línea", systemImage: "globe").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .controlSize(.large)
            if let message {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(isError ? Color.red : Theme.income)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }

    private var addCardButton: some View {
        Button {
            let card = store.createVirtualCard()
            Haptics.success()
            withAnimation { selectedID = card.id }
        } label: {
            Label("Crear tarjeta virtual", systemImage: "plus.rectangle.on.rectangle")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Theme.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
        }
        .padding(.horizontal)
    }

    private func purchase(_ id: UUID, online: Bool) {
        do {
            let tx = try store.simulatePurchase(cardID: id, online: online)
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

// MARK: - Dibujo de la tarjeta

struct CardFace: View {
    let card: BankCard
    var showDetails: Bool
    var flipped: Bool

    var body: some View {
        ZStack {
            front.opacity(flipped ? 0 : 1)
            back.opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(height: 205)
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
    }

    private var background: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(card.isFrozen ? Theme.frozenGradient : Theme.cardGradient(style: card.style))
            Circle().fill(Color.white.opacity(0.08)).frame(width: 240).offset(x: 120, y: -70)
            Circle().fill(Color.white.opacity(0.06)).frame(width: 180).offset(x: -130, y: 90)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
    }

    private var maskedNumber: String {
        showDetails ? card.number : "•••• •••• •••• " + card.last4
    }

    private var front: some View {
        ZStack(alignment: .topLeading) {
            background
            VStack(alignment: .leading) {
                HStack {
                    Text("BancoVin").font(.headline.weight(.heavy))
                    Text(card.type.title.uppercased())
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.white.opacity(0.2), in: Capsule())
                    Spacer()
                    if card.isFrozen { Image(systemName: "snowflake") }
                    Image(systemName: "wave.3.right")
                }
                Spacer()
                if card.type != .virtual {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(colors: [.yellow, .orange.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 44, height: 32)
                }
                Text(maskedNumber).font(.title3.monospaced().weight(.semibold))
                    .minimumScaleFactor(0.7).lineLimit(1)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("TITULAR").font(.system(size: 8, weight: .bold)).opacity(0.7)
                        Text(card.holder).font(.caption.weight(.semibold)).lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 1) {
                        Text("VENCE").font(.system(size: 8, weight: .bold)).opacity(0.7)
                        Text(showDetails ? card.expiry : "••/••").font(.caption.monospaced())
                    }
                    DemoBadge().padding(.leading, 6)
                }
            }
            .padding(20)
            .foregroundStyle(.white)
        }
    }

    private var back: some View {
        ZStack(alignment: .topLeading) {
            background
            VStack(alignment: .leading, spacing: 14) {
                Rectangle().fill(Color.black.opacity(0.8)).frame(height: 40).padding(.horizontal, -20).padding(.top, 24)
                HStack {
                    Rectangle().fill(Color.white.opacity(0.85)).frame(height: 32)
                    Text(showDetails ? card.cvv : "•••")
                        .font(.headline.monospaced())
                        .padding(.horizontal, 10).padding(.vertical, 5)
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
}
