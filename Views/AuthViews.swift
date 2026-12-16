import SwiftUI
import LocalAuthentication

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
        VStack(spacing: 18) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 28) {
                    ForEach(row, id: \.self) { key in keyButton(key) }
                }
            }
            HStack(spacing: 28) {
                if showBiometrics {
                    Button(action: onBiometrics) {
                        Image(systemName: "faceid").font(.title)
                            .frame(width: 76, height: 76)
                    }
                } else {
                    Color.clear.frame(width: 76, height: 76)
                }
                keyButton("0")
                Button {
                    if !pin.isEmpty { pin.removeLast() }
                } label: {
                    Image(systemName: "delete.left").font(.title2)
                        .frame(width: 76, height: 76)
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

// MARK: - Pantalla de bloqueo

struct LockView: View {
    @EnvironmentObject var store: BankStore
    @Binding var unlocked: Bool
    @State private var pin = ""
    @State private var error = false

    var body: some View {
        ZStack {
            Theme.gradient.ignoresSafeArea()
            VStack(spacing: 28) {
                Spacer()
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
                VStack(spacing: 6) {
                    Text("Hola, \(store.data.profile.name.components(separatedBy: " ").first ?? "")")
                        .font(.title2.bold()).foregroundStyle(.white)
                    Text(error ? "PIN incorrecto" : "Ingresa tu PIN")
                        .foregroundStyle(error ? Color.red : Color.white.opacity(0.8))
                }
                PinDots(count: pin.count, error: error)
                    .modifier(Shake(animatableData: error ? 1 : 0))
                Spacer()
                PinPad(pin: $pin,
                       showBiometrics: store.data.useBiometrics && Biometrics.isAvailable,
                       onBiometrics: authenticate)
                HStack { DemoBadge(); Text("App de simulación").font(.caption).foregroundStyle(.white.opacity(0.7)) }
                    .padding(.bottom, 12)
            }
            .padding()
        }
        .onChange(of: pin) { value in
            error = false
            guard value.count == 4 else { return }
            if value == store.data.pin {
                Haptics.success()
                unlocked = true
            } else {
                Haptics.error()
                withAnimation(.default) { error = true }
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

// MARK: - Bienvenida / registro

struct OnboardingView: View {
    @EnvironmentObject var store: BankStore
    var onFinish: () -> Void

    enum Step { case welcome, name, pin, confirm }
    @State private var step: Step = .welcome
    @State private var name = ""
    @State private var pin = ""
    @State private var confirmPin = ""
    @State private var mismatch = false

    var body: some View {
        ZStack {
            Theme.gradient.ignoresSafeArea()
            VStack(spacing: 24) {
                switch step {
                case .welcome: welcome
                case .name: nameStep
                case .pin: pinStep(title: "Crea tu PIN de 4 dígitos", binding: $pin)
                case .confirm: pinStep(title: mismatch ? "No coinciden, intenta otra vez" : "Confirma tu PIN", binding: $confirmPin)
                }
            }
            .padding(24)
            .foregroundStyle(.white)
        }
        .onChange(of: pin) { value in
            if value.count == 4 { withAnimation { step = .confirm } }
        }
        .onChange(of: confirmPin) { value in
            guard value.count == 4 else { return }
            if value == pin {
                Haptics.success()
                store.completeOnboarding(name: name.trimmingCharacters(in: .whitespaces), pin: pin)
                onFinish()
            } else {
                Haptics.error()
                mismatch = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    pin = ""; confirmPin = ""
                    withAnimation { step = .pin }
                }
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "building.columns.fill").font(.system(size: 72))
            Text("BancoVin").font(.largeTitle.bold())
            Text("Tu banco digital de práctica. Todo el dinero aquí es simulado: puedes depositar, transferir y pagar sin riesgo.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.85))
            DemoBadge()
            Spacer()
            Button {
                withAnimation { step = .name }
            } label: {
                Text("Crear mi cuenta demo")
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(Theme.deep)
            }
        }
    }

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text("¿Cómo te llamas?").font(.largeTitle.bold())
            TextField("", text: $name, prompt: Text("Tu nombre").foregroundColor(.white.opacity(0.5)))
                .font(.title2)
                .padding()
                .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                .textInputAutocapitalization(.words)
            Spacer()
            Button {
                withAnimation { step = .pin }
            } label: {
                Text("Continuar")
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(Theme.deep)
            }
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
        }
    }

    private func pinStep(title: String, binding: Binding<String>) -> some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "lock.fill").font(.system(size: 40))
            Text(title).font(.title2.bold()).multilineTextAlignment(.center)
            PinDots(count: binding.wrappedValue.count)
            Spacer()
            PinPad(pin: binding)
        }
    }
}
