import Foundation
import SwiftData

// MARK: - Daily Snapshot (7 días de histórico)

@Model
final class WhoopDailySnapshot {
    var id: UUID
    var date: Date // Inicio del día (00:00)
    var syncedAt: Date // Última sincronización

    // Recovery
    var recoveryScore: Double?
    var hrvRmssd: Double?
    var restingHeartRate: Double?
    var spo2Percentage: Double?
    var skinTempCelsius: Double?

    // Cycle/Strain
    var strain: Double?
    var kilojoules: Double?
    var averageHeartRate: Int?
    var maxHeartRate: Int?

    // Sleep
    var sleepDurationMs: Int?
    var sleepPerformance: Double?
    var sleepEfficiency: Double?
    var sleepConsistency: Double?
    var remSleepMs: Int?
    var deepSleepMs: Int?
    var lightSleepMs: Int?
    var awakeMs: Int?
    var sleepDebtMilli: Int? // Deuda de sueño desde WHOOP API (need_from_sleep_debt_milli)

    // Workouts del día (JSON array)
    var workoutsJson: String?

    // Computed
    var caloriesBurned: Double {
        (kilojoules ?? 0) / 4.184
    }

    var sleepHours: Double {
        Double(sleepDurationMs ?? 0) / 1000 / 60 / 60
    }

    var workouts: [WorkoutSummary] {
        guard let json = workoutsJson,
              let data = json.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([WorkoutSummary].self, from: data)) ?? []
    }

    init(date: Date) {
        self.id = UUID()
        self.date = Calendar.current.startOfDay(for: date)
        self.syncedAt = Date()
    }

    func setWorkouts(_ workouts: [WorkoutSummary]) {
        if let data = try? JSONEncoder().encode(workouts),
           let json = String(data: data, encoding: .utf8) {
            self.workoutsJson = json
        }
    }
}

// MARK: - Workout Summary (para almacenar en JSON)

struct WorkoutSummary: Codable, Identifiable {
    var id: String
    var sportId: Int?
    var sportName: String?
    var start: Date
    var end: Date
    var strain: Double?
    var kilojoules: Double?
    var averageHeartRate: Int?
    var maxHeartRate: Int?
    var distanceMeters: Double?

    var durationMinutes: Double {
        end.timeIntervalSince(start) / 60
    }

    var caloriesBurned: Double {
        (kilojoules ?? 0) / 4.184
    }
}

// MARK: - Weekly Analytics (calculado, no persistido)

struct WhoopWeeklyAnalytics {
    let snapshots: [WhoopDailySnapshot]

    var daysWithData: Int {
        snapshots.count
    }

    // Promedios
    var avgRecovery: Double? {
        let values = snapshots.compactMap { $0.recoveryScore }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var avgStrain: Double? {
        let values = snapshots.compactMap { $0.strain }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var avgSleepHours: Double? {
        let values = snapshots.map { $0.sleepHours }.filter { $0 > 0 }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var avgHRV: Double? {
        let values = snapshots.compactMap { $0.hrvRmssd }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var avgCaloriesBurned: Double? {
        let values = snapshots.map { $0.caloriesBurned }.filter { $0 > 0 }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    // Totales
    var totalCaloriesBurned: Double {
        snapshots.reduce(0) { $0 + $1.caloriesBurned }
    }

    var totalWorkouts: Int {
        snapshots.reduce(0) { $0 + $1.workouts.count }
    }

    var workoutDays: Int {
        snapshots.filter { !$0.workouts.isEmpty }.count
    }

    // Tendencias
    var recoveryTrend: Trend {
        calculateTrend(snapshots.compactMap { $0.recoveryScore })
    }

    var strainTrend: Trend {
        calculateTrend(snapshots.compactMap { $0.strain })
    }

    var sleepTrend: Trend {
        calculateTrend(snapshots.map { $0.sleepHours }.filter { $0 > 0 })
    }

    // Deuda de sueño desde WHOOP API (usar el dato más reciente disponible)
    var sleepDebtHours: Double {
        // Buscar el snapshot más reciente que tenga dato de deuda de sueño de WHOOP
        if let latestDebt = snapshots.compactMap({ $0.sleepDebtMilli }).last {
            // Convertir de milisegundos a horas
            return Double(latestDebt) / 1000 / 60 / 60
        }
        // Fallback: calcular manualmente si no hay dato de WHOOP (para compatibilidad)
        let targetHours = 8.0
        let actualTotal = snapshots.reduce(0.0) { $0 + $1.sleepHours }
        let targetTotal = Double(snapshots.count) * targetHours
        return max(0, targetTotal - actualTotal)
    }

    // Workout breakdown por tipo
    var workoutsByType: [String: Int] {
        var counts: [String: Int] = [:]
        for snapshot in snapshots {
            for workout in snapshot.workouts {
                let name = workout.sportName ?? "Otro"
                counts[name, default: 0] += 1
            }
        }
        return counts
    }

    private func calculateTrend(_ values: [Double]) -> Trend {
        guard values.count >= 3 else { return .stable }

        let firstHalf = Array(values.prefix(values.count / 2))
        let secondHalf = Array(values.suffix(values.count / 2))

        guard !firstHalf.isEmpty && !secondHalf.isEmpty else { return .stable }

        let firstAvg = firstHalf.reduce(0, +) / Double(firstHalf.count)
        let secondAvg = secondHalf.reduce(0, +) / Double(secondHalf.count)

        let diff = secondAvg - firstAvg
        let threshold = firstAvg * 0.1 // 10% cambio

        if diff > threshold { return .up }
        if diff < -threshold { return .down }
        return .stable
    }

    enum Trend: String {
        case up = "subiendo"
        case down = "bajando"
        case stable = "estable"

        var emoji: String {
            switch self {
            case .up: return "📈"
            case .down: return "📉"
            case .stable: return "➡️"
            }
        }
    }

    // Generar resumen para el prompt de nutrición
    func generatePromptContext() -> String {
        var context = "HISTÓRICO ÚLTIMOS \(daysWithData) DÍAS:\n"

        if let avg = avgCaloriesBurned {
            context += "- Promedio kcal quemadas: \(Int(avg)) kcal/día\n"
        }

        if let avg = avgRecovery {
            context += "- Recovery promedio: \(Int(avg))% (\(recoveryTrend.emoji) \(recoveryTrend.rawValue))\n"
        }

        if let avg = avgStrain {
            context += "- Strain promedio: \(String(format: "%.1f", avg)) (\(strainTrend.emoji) \(strainTrend.rawValue))\n"
        }

        if let avg = avgSleepHours {
            context += "- Sueño promedio: \(String(format: "%.1f", avg))h (\(sleepTrend.emoji) \(sleepTrend.rawValue))\n"
        }

        if sleepDebtHours > 2 {
            context += "- Deuda de sueño acumulada: \(String(format: "%.1f", sleepDebtHours))h\n"
        }

        context += "- Entrenamientos: \(totalWorkouts) en \(workoutDays) de \(daysWithData) días\n"

        if !workoutsByType.isEmpty {
            let types = workoutsByType.map { "\($0.key) x\($0.value)" }.joined(separator: ", ")
            context += "- Tipos: \(types)\n"
        }

        return context
    }
}
