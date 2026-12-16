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
            if !store.data.hasOnboarded {
                OnboardingView(onFinish: { unlocked = true })
            } else if !unlocked {
                LockView(unlocked: $unlocked)
            } else {
                MainTabView()
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background { unlocked = false }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Inicio", systemImage: "house.fill") }
            MovementsView()
                .tabItem { Label("Movimientos", systemImage: "list.bullet.rectangle") }
            CardView()
                .tabItem { Label("Tarjeta", systemImage: "creditcard.fill") }
            StatsView()
                .tabItem { Label("Análisis", systemImage: "chart.bar.fill") }
            ProfileView()
                .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
        }
    }
}
