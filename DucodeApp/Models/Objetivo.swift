import Foundation
import SwiftData

enum TipoObjetivo: String, Codable, CaseIterable {
    case perdida = "Pérdida de grasa"
    case mantenimiento = "Mantenimiento"
    case ganancia = "Ganancia muscular"

    var descripcion: String {
        switch self {
        case .perdida:
            return "Déficit calórico para perder grasa"
        case .mantenimiento:
            return "Mantener peso y composición actual"
        case .ganancia:
            return "Superávit calórico para ganar músculo"
        }
    }

    var ajusteCaloricoBase: Double {
        switch self {
        case .perdida: return -500 // déficit de 500 kcal
        case .mantenimiento: return 0
        case .ganancia: return 300 // superávit de 300 kcal
        }
    }
}

@Model
final class Objetivo {
    var id: UUID
    var tipo: TipoObjetivo
    var pesoActual: Double // kg
    var pesoMeta: Double // kg
    var altura: Double // cm
    var edad: Int
    var nivelActividad: Double // 1.2 sedentario - 1.9 muy activo
    var proteinaPorKg: Double // gramos de proteína por kg de peso
    var fechaCreacion: Date
    var activo: Bool

    // TDEE base calculado con Mifflin-St Jeor
    var tmb: Double {
        // Fórmula para hombres (ajustar si necesitas para mujeres)
        return (10 * pesoActual) + (6.25 * altura) - (5 * Double(edad)) + 5
    }

    var tdee: Double {
        return tmb * nivelActividad
    }

    var caloriasObjetivo: Double {
        return tdee + tipo.ajusteCaloricoBase
    }

    var proteinaObjetivo: Double {
        return pesoActual * proteinaPorKg
    }

    init(
        tipo: TipoObjetivo = .mantenimiento,
        pesoActual: Double = 75,
        pesoMeta: Double = 75,
        altura: Double = 175,
        edad: Int = 30,
        nivelActividad: Double = 1.55,
        proteinaPorKg: Double = 2.0
    ) {
        self.id = UUID()
        self.tipo = tipo
        self.pesoActual = pesoActual
        self.pesoMeta = pesoMeta
        self.altura = altura
        self.edad = edad
        self.nivelActividad = nivelActividad
        self.proteinaPorKg = proteinaPorKg
        self.fechaCreacion = Date()
        self.activo = true
    }
}
