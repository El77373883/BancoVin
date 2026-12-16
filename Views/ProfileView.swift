import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var store: BankStore
    @State private var showLogout = false
    @State private var showDelete = false
    @State private var showChangePin = false
    @State private var showChangePassword = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Circle().fill(Theme.gradient).frame(width: 64, height: 64)
                            .overlay(Text(String(store.data.profile.name.prefix(1))).font(.title.bold()).foregroundStyle(.white))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(store.data.profile.name).font(.headline)
                            Text(store.data.profile.email).font(.caption).foregroundStyle(.secondary)
                            Text("Cuenta \(store.data.profile.accountNumber)").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section("Datos personales") {
                    TextField("Nombre", text: $store.data.profile.name)
                    TextField("Teléfono", text: $store.data.profile.phone).keyboardType(.phonePad)
                    LabeledContent("Correo", value: store.data.profile.email)
                    LabeledContent("CLABE", value: store.data.profile.clabe.groupedClabe)
                }
                Section("Seguridad") {
                    Toggle("Entrar con Face ID", isOn: $store.data.useBiometrics)
                    Toggle("Ocultar saldo en inicio", isOn: $store.data.hideBalance)
                    Button("Cambiar PIN") { showChangePin = true }
                    Button("Cambiar contraseña") { showChangePassword = true }
                }
                Section("Promociones") {
                    Toggle("Cashback 5% en comida", isOn: Binding(
                        get: { store.isPromoActive("cashback") },
                        set: { _ in store.togglePromo("cashback") }))
                }
                Section("Acerca de") {
                    Label("BancoVin es una app de simulación. Ningún saldo, tarjeta, crédito, CLABE o comprobante es real.",
                          systemImage: "info.circle")
                        .font(.footnote)
                    LabeledContent("Versión", value: "2.0 (demo)")
                }
                Section {
                    Button("Cerrar sesión") { showLogout = true }
                    Button("Eliminar mi cuenta", role: .destructive) { showDelete = true }
                }
            }
            .navigationTitle("Perfil")
            .confirmationDialog("¿Cerrar sesión?", isPresented: $showLogout, titleVisibility: .visible) {
                Button("Cerrar sesión", role: .destructive) { store.logout() }
                Button("Cancelar", role: .cancel) {}
            }
            .confirmationDialog("¿Eliminar tu cuenta de este teléfono?", isPresented: $showDelete, titleVisibility: .visible) {
                Button("Eliminar cuenta y datos", role: .destructive) { store.deleteAccount() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se borran tus movimientos, tarjetas, préstamos y contactos. No se puede deshacer.")
            }
            .sheet(isPresented: $showChangePin) { ChangePinView() }
            .sheet(isPresented: $showChangePassword) { ChangePasswordView() }
        }
    }
}

struct ChangePasswordView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var new = ""
    @State private var confirm = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Contraseña actual", text: $current)
                    SecureField("Nueva contraseña", text: $new)
                    SecureField("Confirmar nueva contraseña", text: $confirm)
                }
                if let error { Section { Text(error).foregroundStyle(.red) } }
                Section {
                    Button("Guardar") {
                        do {
                            try store.changePassword(current: current, new: new, confirm: confirm)
                            Haptics.success()
                            dismiss()
                        } catch {
                            Haptics.error()
                            self.error = error.localizedDescription
                        }
                    }
                }
            }
            .navigationTitle("Cambiar contraseña")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } } }
        }
    }
}

struct ChangePinView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var stage = 0  // 0 actual, 1 nuevo, 2 confirmar
    @State private var current = ""
    @State private var newPin = ""
    @State private var confirm = ""
    @State private var error: String?

    private var title: String {
        switch stage {
        case 0: return "PIN actual"
        case 1: return "Nuevo PIN"
        default: return "Confirma el nuevo PIN"
        }
    }

    private var binding: Binding<String> {
        switch stage {
        case 0: return $current
        case 1: return $newPin
        default: return $confirm
        }
    }

    var body: some View {
        ZStack {
            Theme.gradient.ignoresSafeArea()
            VStack(spacing: 26) {
                HStack { Spacer(); Button("Cerrar") { dismiss() }.foregroundStyle(.white) }
                Spacer()
                Text(title).font(.title2.bold()).foregroundStyle(.white)
                if let error { Text(error).foregroundStyle(.white).font(.footnote) }
                PinDots(count: binding.wrappedValue.count)
                Spacer()
                PinPad(pin: binding)
            }
            .padding()
        }
        .onChange(of: current) { v in
            guard v.count == 4 else { return }
            if v == store.data.pin { error = nil; stage = 1 } else { error = "PIN incorrecto"; current = "" }
        }
        .onChange(of: newPin) { v in if v.count == 4 { stage = 2 } }
        .onChange(of: confirm) { v in
            guard v.count == 4 else { return }
            if v == newPin {
                store.data.pin = v
                Haptics.success()
                dismiss()
            } else {
                error = "No coinciden"
                newPin = ""; confirm = ""; stage = 1
            }
        }
    }
}
