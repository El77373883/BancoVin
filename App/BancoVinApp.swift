import SwiftUI

@main
struct BancoVinApp: App {
    @StateObject private var store = BankStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.primary)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var unlocked = false

    var body: some View {
        Group {
            if store.currentUser == nil {
                AuthFlowView(onLoggedIn: { unlocked = true })
            } else if !unlocked {
                LockView(unlocked: $unlocked)
            } else {
                MainTabView()
            }
        }
        .animation(.easeInOut, value: store.currentUser?.id)
        .animation(.easeInOut, value: unlocked)
        .onChange(of: scenePhase) { phase in
            if phase == .background { unlocked = false }
        }
    }
}

enum AppTab: Hashable { case home, cards, credit, movements, profile }

final class TabRouter: ObservableObject {
    @Published var selected: AppTab = .home
}

struct MainTabView: View {
    @StateObject private var router = TabRouter()

    var body: some View {
        TabView(selection: $router.selected) {
            HomeView()
                .tabItem { Label("Inicio", systemImage: "house.fill") }
                .tag(AppTab.home)
            CardsView()
                .tabItem { Label("Tarjetas", systemImage: "creditcard.fill") }
                .tag(AppTab.cards)
            CreditView()
                .tabItem { Label("Crédito", systemImage: "chart.line.uptrend.xyaxis") }
                .tag(AppTab.credit)
            MovementsView()
                .tabItem { Label("Movimientos", systemImage: "list.bullet.rectangle.fill") }
                .tag(AppTab.movements)
            ProfileView()
                .tabItem { Label("Perfil", systemImage: "person.crop.circle.fill") }
                .tag(AppTab.profile)
        }
        .environmentObject(router)
    }
}
