import SwiftUI

struct Promo: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let detail: String
    let icon: String
    let colors: [Color]
    let action: String

    static let all: [Promo] = [
        Promo(id: "cashback",
              title: "5% de cashback en comida",
              subtitle: "En restaurantes y cafés con tu tarjeta",
              detail: "Actívala y cada compra con tarjeta en la categoría Comida te regresa el 5% a tu saldo al instante. Promoción de práctica.",
              icon: "gift.fill",
              colors: [Color(red: 1.0, green: 0.45, blue: 0.35), Color(red: 0.95, green: 0.25, blue: 0.55)],
              action: "Activar cashback"),
        Promo(id: "credito",
              title: "Tu tarjeta de crédito te espera",
              subtitle: "Sin anualidad el primer año",
              detail: "Solicita tu tarjeta de crédito BancoVin y obtén una línea según tu puntaje. Todo es simulado.",
              icon: "creditcard.fill",
              colors: [Color(red: 0.2, green: 0.2, blue: 0.3), Color(red: 0.45, green: 0.3, blue: 0.95)],
              action: "Ir a Crédito"),
        Promo(id: "prestamo",
              title: "Préstamo al instante",
              subtitle: "Hasta $100,000 en minutos",
              detail: "Elige monto y plazo, ve tu mensualidad y recibe el dinero (de práctica) en tu cuenta al momento.",
              icon: "bolt.circle.fill",
              colors: [Color(red: 0.1, green: 0.65, blue: 0.55), Color(red: 0.1, green: 0.45, blue: 0.75)],
              action: "Simular préstamo"),
        Promo(id: "ahorro",
              title: "Haz crecer tu apartado",
              subtitle: "Ponte una meta y ve tu progreso",
              detail: "Guarda dinero en tu apartado y ponle una meta. Ideal para practicar el hábito del ahorro.",
              icon: "leaf.fill",
              colors: [Color(red: 0.3, green: 0.75, blue: 0.35), Color(red: 0.1, green: 0.55, blue: 0.45)],
              action: "Ir a mi apartado"),
        Promo(id: "amigos",
              title: "Invita a tus amigos",
              subtitle: "Comparte BancoVin",
              detail: "Comparte tu proyecto con tus amigos para que lo prueben.",
              icon: "person.2.fill",
              colors: [Color(red: 0.95, green: 0.65, blue: 0.1), Color(red: 0.95, green: 0.4, blue: 0.1)],
              action: "Entendido")
    ]
}
