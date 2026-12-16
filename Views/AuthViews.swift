import SwiftUI
import UIKit
import LocalAuthentication

// MARK: - Flujo de bienvenida, login y registro

struct AuthFlowView: View {
    var onLoggedIn: () -> Void
    @State private var screen: Screen = .welcome

    enum Screen { case welcome, login, register }

    var body: some View {
        ZStack {
            Theme.gradient.ignoresSafeArea()
            AuthBackgroundShapes()
            switch screen {
            case .welcome:
                WelcomeView(onLogin: { withAnimation { screen = .login } },
                            onRegister: { withAnimation { screen = .register } })
                    .transition(.opacity)
            case .login:
                LoginView(onBack: { withAnimation { screen = .welcome } },
                          onRegister: { withAnimation { screen = .register } },
                          onLoggedIn: onLoggedIn)
                    .transition(.move(edge: .trailing))
            case .register:
                RegisterView(onBack: { withAnimation { screen = .welcome } },
                             onLogin: { withAnimation { screen = .login } },
                             onDone: onLoggedIn)
                    .transition(.move(edge: .trailing))
            }
        }
    }
}

struct AuthBackgroundShapes: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Circle().fill(Color.white.opacity(0.08))
                    .frame(width: geo.size.width * 0.9)
                    .offset(x: geo.size.width * 0.45, y: -geo.size.height * 0.35)
                Circle().fill(Theme.accent.opacity(0.25))
                    .frame(width: geo.size.width * 0.6)
                    .blur(radius: 40)
                    .offset(x: -geo.size.width * 0.4, y: geo.size.height * 0.3)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct WelcomeView: View {
    var onLogin: () -> Void
    var onRegister: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 30).fill(.white)
                    .frame(width: 110, height: 110)
                    .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
                Text("BV").font(.system(size: 48, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.gradient)
            }
            Text("BancoVin").font(.system(size: 42, weight: .heavy, design: .rounded))
            Text("Tu banco digital de práctica.\nEnvía, ahorra, pide crédito y controla tus tarjetas.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
            HStack(spacing: 18) {
                feature("paperplane.fill", "Envíos")
                feature("creditcard.fill", "Tarjetas")
                feature("chart.line.uptrend.xyaxis", "Crédito")
                feature("gift.fill", "Promos")
            }
            .padding(.top, 8)
            Spacer()
            Button(action: onRegister) {
                Text("Crear cuenta")
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(.white, in: RoundedRectangle(cornerRadius: 18))
                    .foregroundStyle(Theme.deep)
            }
            Button(action: onLogin) {
                Text("Ya tengo cuenta · Iniciar sesión")
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.4)))
            }
            HStack(spacing: 6) {
                DemoBadge()
                Text("Simulación: no usa dinero real").font(.caption).foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(24)
        .foregroundStyle(.white)
    }

    private func feature(_ icon: String, _ title: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .frame(width: 52, height: 52)
                .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
            Text(title).font(.caption2.weight(.semibold))
        }
    }
}

struct AuthField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var secure: Bool = false
    var keyboard: UIKeyboardType = .default
    var capitalization: TextInputAutocapitalization = .never

    @State private var reveal = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.white.opacity(0.7)).frame(width: 22)
            Group {
                if secure && !reveal {
                    SecureField("", text: $text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.5)))
                } else {
                    TextField("", text: $text, prompt: Text(placeholder).foregroundColor(.white.opacity(0.5)))
                        .keyboardType(keyboard)
                        .textInputAutocapitalization(capitalization)
                }
            }
            .autocorrectionDisabled()
            if secure {
                Button { reveal.toggle() } label: {
                    Image(systemName: reveal ? "eye.slash" : "eye").foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .padding()
        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.18)))
        .foregroundStyle(.white)
    }
}

struct AuthHeader: View {
    let title: String
    let subtitle: String
    var onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.15), in: Circle())
            }
            Text(title).font(.system(size: 34, weight: .bold, design: .rounded)).padding(.top, 10)
            Text(subtitle).foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
    }
}

struct ErrorBanner: View {
    let message: String
    var body: some View {
        Label(message, systemImage: "exclamationmark.circle.fill")
            .font(.callout.weight(.medium))
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct LoginView: View {
    @EnvironmentObject var store: BankStore
    var onBack: () -> Void
    var onRegister: () -> Void
    var onLoggedIn: () -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var error: String?
    @State private var showForgot = false
    @State private var loading = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                AuthHeader(title: "Bienvenido de vuelta", subtitle: "Inicia sesión en tu cuenta BancoVin", onBack: onBack)
                    .padding(.bottom, 12)
                AuthField(icon: "envelope.fill", placeholder: "Correo electrónico", text: $email, keyboard: .emailAddress)
                AuthField(icon: "lock.fill", placeholder: "Contraseña", text: $password, secure: true)
                HStack {
                    Spacer()
                    Button("¿Olvidaste tu contraseña?") { showForgot = true }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                }
                if let error { ErrorBanner(message: error) }

                Button(action: submit) {
                    HStack {
                        if loading { ProgressView().tint(Theme.deep) }
                        Text(loading ? "Entrando..." : "Iniciar sesión")
                    }
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(.white, in: RoundedRectangle(cornerRadius: 18))
                    .foregroundStyle(Theme.deep)
                }
                .disabled(email.isEmpty || password.isEmpty || loading)
                .opacity(email.isEmpty || password.isEmpty ? 0.6 : 1)
                .padding(.top, 6)

                HStack(spacing: 4) {
                    Text("¿No tienes cuenta?").foregroundStyle(.white.opacity(0.8))
                    Button("Regístrate", action: onRegister).fontWeight(.bold).foregroundStyle(.white)
                }
                .font(.subheadline)
                .padding(.top, 8)
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(isPresented: $showForgot) { ForgotPasswordView(prefill: email) }
    }

    private func submit() {
        error = nil
        loading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            loading = false
            do {
                try store.login(email: email, password: password)
                Haptics.success()
                onLoggedIn()
            } catch {
                Haptics.error()
                self.error = error.localizedDescription
            }
        }
    }
}

struct RegisterView: View {
    @EnvironmentObject var store: BankStore
    var onBack: () -> Void
    var onLogin: () -> Void
    var onDone: () -> Void

    @State private var step = 0  // 0 datos, 1 crear PIN, 2 confirmar PIN
    @State private var name = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var terms = false
    @State private var error: String?
    @State private var pin = ""
    @State private var pinConfirm = ""

    var body: some View {
        Group {
            if step == 0 {
                form
            } else {
                pinStep
            }
        }
        .onChange(of: pin) { v in
            if v.count == 4 { withAnimation { step = 2 } }
        }
        .onChange(of: pinConfirm) { v in
            guard v.count == 4 else { return }
            if v == pin {
                Haptics.success()
                store.register(name: name, email: email, phone: phone, password: password, pin: pin)
                onDone()
            } else {
                Haptics.error()
                error = "Los PIN no coinciden. Intenta otra vez."
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    pin = ""; pinConfirm = ""
                    withAnimation { step = 1 }
                }
            }
        }
    }

    private var passwordStrength: (label: String, color: Color, value: Double) {
        var score = 0
        if password.count >= 6 { score += 1 }
        if password.count >= 10 { score += 1 }
        if password.contains(where: \.isNumber) { score += 1 }
        if password.contains(where: \.isUppercase) { score += 1 }
        switch score {
        case 0...1: return ("Débil", .red, 0.25)
        case 2: return ("Regular", .orange, 0.5)
        case 3: return ("Buena", .yellow, 0.75)
        default: return ("Fuerte", .green, 1)
        }
    }

    private var form: some View {
        ScrollView {
            VStack(spacing: 14) {
                AuthHeader(title: "Crea tu cuenta", subtitle: "Solo toma un minuto", onBack: onBack)
                    .padding(.bottom, 10)
                AuthField(icon: "person.fill", placeholder: "Nombre completo", text: $name, capitalization: .words)
                AuthField(icon: "envelope.fill", placeholder: "Correo electrónico", text: $email, keyboard: .emailAddress)
                AuthField(icon: "phone.fill", placeholder: "Celular (10 dígitos)", text: $phone, keyboard: .phonePad)
                AuthField(icon: "lock.fill", placeholder: "Contraseña (mín. 6)", text: $password, secure: true)
                if !password.isEmpty {
                    let s = passwordStrength
                    HStack {
                        ProgressView(value: s.value).tint(s.color)
                        Text(s.label).font(.caption.bold()).foregroundStyle(s.color)
                    }
                }
                AuthField(icon: "lock.rotation", placeholder: "Confirmar contraseña", text: $confirm, secure: true)

                Toggle(isOn: $terms) {
                    Text("Acepto los términos de uso de esta app de práctica")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.9))
                }
                .tint(Theme.accent)
                .padding(.vertical, 4)

                if let error { ErrorBanner(message: error) }

                Button {
                    do {
                        try store.validateRegistration(name: name, email: email, phone: phone,
                                                       password: password, confirm: confirm, acceptedTerms: terms)
                        error = nil
                        withAnimation { step = 1 }
                    } catch {
                        Haptics.error()
                        self.error = error.localizedDescription
                    }
                } label: {
                    Text("Continuar")
                        .font(.headline).frame(maxWidth: .infinity).padding()
                        .background(.white, in: RoundedRectangle(cornerRadius: 18))
                        .foregroundStyle(Theme.deep)
                }

                HStack(spacing: 4) {
                    Text("¿Ya tienes cuenta?").foregroundStyle(.white.opacity(0.8))
                    Button("Inicia sesión", action: onLogin).fontWeight(.bold).foregroundStyle(.white)
                }
                .font(.subheadline)
                .padding(.top, 6)
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var pinStep: some View {
        let binding = step == 1 ? $pin : $pinConfirm
        return VStack(spacing: 26) {
            HStack {
                Button {
                    pin = ""; pinConfirm = ""
                    withAnimation { step = 0 }
                } label: {
                    Image(systemName: "chevron.left").font(.headline)
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.15), in: Circle())
                }
                Spacer()
            }
            Spacer()
            Image(systemName: "lock.shield.fill").font(.system(size: 44))
            Text(step == 1 ? "Crea tu PIN de 4 dígitos" : "Confirma tu PIN").font(.title2.bold())
            Text("Lo usarás para entrar rápido a la app").font(.subheadline).foregroundStyle(.white.opacity(0.8))
            if let error, step == 1 { Text(error).font(.footnote).foregroundStyle(.white) }
            PinDots(count: binding.wrappedValue.count)
            Spacer()
            PinPad(pin: binding)
        }
        .padding(24)
        .foregroundStyle(.white)
    }
}

struct ForgotPasswordView: View {
    @EnvironmentObject var store: BankStore
    @Environment(\.dismiss) private var dismiss
    var prefill: String

    @State private var email = ""
    @State private var newPassword = ""
    @State private var confirm = ""
    @State private var error: String?
    @State private var done = false

    var body: some View {
        NavigationStack {
            Form {
                if done {
                    Section {
                        Label("Contraseña actualizada. Ya puedes iniciar sesión.", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.income)
                    }
                } else {
                    Section(footer: Text("En esta app de práctica la contraseña se cambia directamente en tu teléfono.")) {
                        TextField("Correo de tu cuenta", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        SecureField("Nueva contraseña", text: $newPassword)
                        SecureField("Confirmar contraseña", text: $confirm)
                    }
                    if let error { Section { Text(error).foregroundStyle(.red) } }
                    Section {
                        Button("Cambiar contraseña") {
                            do {
                                try store.resetPassword(email: email, newPassword: newPassword, confirm: confirm)
                                Haptics.success()
                                withAnimation { done = true }
                            } catch {
                                Haptics.error()
                                self.error = error.localizedDescription
                            }
                        }
                    }
                }
            }
            .navigationTitle("Recuperar acceso")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(done ? "Listo" : "Cerrar") { dismiss() } } }
            .onAppear { email = prefill }
        }
    }
}

// MARK: - Teclado de PIN

struct PinDots: View {
    let count: Int
    var length: Int = 4
    var error: Bool = false

    var body: some View {
        HStack(spacing: 18) {
            ForEach(0..<length, id: \.self) { i in
                Circle()
                    .fill(i < count ? (error ? Color.red : Color.white) : Color.white.opacity(0.25))
                    .frame(width: 16, height: 16)
                    .scaleEffect(i < count ? 1.15 : 1)
                    .animation(.spring(response: 0.25), value: count)
            }
        }
    }
}

struct PinPad: View {
    @Binding var pin: String
    var length: Int = 4
    var showBiometrics: Bool = false
    var onBiometrics: () -> Void = {}

    private let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]

    var body: some View {
        VStack(spacing: 16) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 28) {
                    ForEach(row, id: \.self) { key in keyButton(key) }
                }
            }
            HStack(spacing: 28) {
                if showBiometrics {
                    Button(action: onBiometrics) {
                        Image(systemName: "faceid").font(.title).frame(width: 76, height: 76)
                    }
                } else {
                    Color.clear.frame(width: 76, height: 76)
                }
                keyButton("0")
                Button {
                    if !pin.isEmpty { pin.removeLast() }
                } label: {
                    Image(systemName: "delete.left").font(.title2).frame(width: 76, height: 76)
                }
            }
        }
        .foregroundStyle(.white)
    }

    private func keyButton(_ key: String) -> some View {
        Button {
            guard pin.count < length else { return }
            Haptics.tap()
            pin.append(key)
        } label: {
            Text(key)
                .font(.system(size: 30, weight: .medium, design: .rounded))
                .frame(width: 76, height: 76)
                .background(Color.white.opacity(0.12), in: Circle())
        }
    }
}

// MARK: - Pantalla de bloqueo (después de iniciar sesión)

struct LockView: View {
    @EnvironmentObject var store: BankStore
    @Binding var unlocked: Bool
    @State private var pin = ""
    @State private var error = false
    @State private var attempts = 0

    var body: some View {
        ZStack {
            Theme.gradient.ignoresSafeArea()
            AuthBackgroundShapes()
            VStack(spacing: 24) {
                Spacer()
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 84, height: 84)
                    .overlay(Text(String(store.data.profile.name.prefix(1))).font(.largeTitle.bold()))
                VStack(spacing: 6) {
                    Text("Hola, \(store.data.profile.name.components(separatedBy: " ").first ?? "")")
                        .font(.title2.bold())
                    Text(error ? "PIN incorrecto" : "Ingresa tu PIN")
                        .foregroundStyle(error ? Color.red : Color.white.opacity(0.8))
                }
                PinDots(count: pin.count, error: error)
                    .modifier(Shake(animatableData: CGFloat(attempts)))
                Spacer()
                PinPad(pin: $pin,
                       showBiometrics: store.data.useBiometrics && Biometrics.isAvailable,
                       onBiometrics: authenticate)
                Button("¿No eres tú? Cerrar sesión") { store.logout() }
                    .font(.footnote.weight(.semibold))
                    .padding(.bottom, 8)
            }
            .padding()
            .foregroundStyle(.white)
        }
        .onChange(of: pin) { value in
            if value.count < 4 { error = false }
            guard value.count == 4 else { return }
            if value == store.data.pin {
                Haptics.success()
                unlocked = true
            } else {
                Haptics.error()
                error = true
                withAnimation(.default) { attempts += 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { pin = "" }
            }
        }
        .onAppear {
            if store.data.useBiometrics { authenticate() }
        }
    }

    private func authenticate() {
        Biometrics.authenticate { ok in
            if ok { unlocked = true }
        }
    }
}

struct Shake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatableData * .pi * 4), y: 0))
    }
}

enum Biometrics {
    static var isAvailable: Bool {
        var err: NSError?
        return LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err)
    }

    static func authenticate(completion: @escaping (Bool) -> Void) {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            completion(false)
            return
        }
        ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                           localizedReason: "Desbloquear BancoVin") { ok, _ in
            DispatchQueue.main.async { completion(ok) }
        }
    }
}
