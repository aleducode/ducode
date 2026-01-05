import Foundation
import SwiftData

@Model
final class DiaRegistro {
    var id: UUID
    var fecha: Date

    // Datos de Whoop
    var recoveryScore: Double? // 0-100
    var strainScore: Double? // 0-21
    var hrv: Double? // ms
    var restingHR: Double? // bpm
    var sleepScore: Double? // 0-100
    var sleepDuration: Double? // horas
    var kilojoules: Double? // energía gastada
    var workoutType: String?

    // Comidas planificadas (JSON string para simplicidad)
    var comidasPlanificadas: String?

    // Comidas reales registradas
    var comidasReales: String?

    // Totales del día
    var caloriasConsumidas: Double
    var proteinaConsumida: Double
    var carbohidratosConsumidos: Double
    var grasaConsumida: Double

    // Meta del día (ajustada por Whoop)
    var caloriasMeta: Double
    var proteinaMeta: Double

    var cumplimientoCalorias: Double {
        guard caloriasMeta > 0 else { return 0 }
        return min((caloriasConsumidas / caloriasMeta) * 100, 150)
    }

    var cumplimientoProteina: Double {
        guard proteinaMeta > 0 else { return 0 }
        return min((proteinaConsumida / proteinaMeta) * 100, 150)
    }

    init(fecha: Date = Date()) {
        self.id = UUID()
        self.fecha = Calendar.current.startOfDay(for: fecha)
        self.caloriasConsumidas = 0
        self.proteinaConsumida = 0
        self.carbohidratosConsumidos = 0
        self.grasaConsumida = 0
        self.caloriasMeta = 2000
        self.proteinaMeta = 150
    }

    // Ajustar metas basado en datos de Whoop
    func ajustarMetasConWhoop(objetivoBase: Objetivo) {
        var caloriasAjustadas = objetivoBase.caloriasObjetivo

        // Ajustar por strain (más strain = más calorías)
        if let strain = strainScore {
            let ajusteStrain = (strain - 10) * 30 // +/- 30 kcal por punto de strain sobre/bajo 10
            caloriasAjustadas += ajusteStrain
        }

        // Ajustar por recovery (menos recovery = menos intensidad recomendada)
        if let recovery = recoveryScore, recovery < 50 {
            // Si recovery bajo, reducir un poco las calorías (día de descanso)
            caloriasAjustadas *= 0.95
        }

        // Agregar kilojoules quemados si están disponibles
        if let kj = kilojoules {
            let kcalQuemadas = kj / 4.184
            caloriasAjustadas += kcalQuemadas * 0.5 // Agregar 50% de lo quemado
        }

        self.caloriasMeta = caloriasAjustadas
        self.proteinaMeta = objetivoBase.proteinaObjetivo
    }
}

// Estructura para comidas individuales
struct ComidaRegistro: Codable, Identifiable {
    var id: UUID = UUID()
    var tipo: TipoComida
    var alimentoNombre: String
    var cantidad: Double
    var unidad: String
    var calorias: Double
    var proteina: Double
    var carbohidratos: Double
    var grasa: Double
    var hora: Date

    enum TipoComida: String, Codable, CaseIterable {
        case desayuno = "Desayuno"
        case almuerzo = "Almuerzo"
        case cena = "Cena"
        case snack = "Snack"
        case preEntreno = "Pre-entreno"
        case postEntreno = "Post-entreno"
    }
}
