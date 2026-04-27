import SwiftUI

struct Health360Card: View {
    let summary: HealthSummary
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "heart.text.square.fill")
                    .font(.title3)
                    .foregroundStyle(.pink)
                Text("Salud 360")
                    .font(.headline)
                Spacer()
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.smooth(duration: 0.3)) { expanded.toggle() }
                } label: {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color(.systemBackground)))
                }
            }

            // Resumen siempre visible: top 4 métricas
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                if let steps = summary.stepsToday {
                    healthStat(icon: "figure.walk", color: .green, value: stepsFormatted(steps), label: "pasos")
                }
                if let kcal = summary.activeKcalToday {
                    healthStat(icon: "flame.fill", color: .orange, value: "\(Int(kcal))", label: "kcal activas")
                }
                if let sleep = summary.sleepHoursLastNight {
                    healthStat(icon: "bed.double.fill", color: .indigo, value: String(format: "%.1fh", sleep), label: "sueño")
                }
                if let weight = summary.weightKg {
                    healthStat(icon: "scalemass.fill", color: .blue, value: String(format: "%.1f", weight), label: "kg")
                }
            }

            if expanded {
                Divider()
                detalleExpandido
            }
        }
        .padding(20)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var detalleExpandido: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Body composition
            if summary.weightKg != nil || summary.bodyFatPercent != nil || summary.leanMassKg != nil {
                seccion(titulo: "COMPOSICIÓN CORPORAL") {
                    if let bf = summary.bodyFatPercent {
                        statRow(label: "Grasa corporal", value: String(format: "%.1f%%", bf))
                    }
                    if let lm = summary.leanMassKg {
                        statRow(label: "Masa magra", value: String(format: "%.1fkg", lm))
                    }
                    if let bmi = summary.bmi {
                        statRow(label: "IMC", value: String(format: "%.1f", bmi))
                    }
                    if let h = summary.heightCm {
                        statRow(label: "Altura", value: "\(Int(h))cm")
                    }
                }
            }

            // Activity detail
            if summary.distanceKmToday != nil || summary.exerciseMinutesToday != nil || summary.flightsClimbedToday != nil {
                seccion(titulo: "ACTIVIDAD HOY") {
                    if let d = summary.distanceKmToday {
                        statRow(label: "Distancia", value: String(format: "%.2fkm", d))
                    }
                    if let e = summary.exerciseMinutesToday {
                        statRow(label: "Min ejercicio", value: "\(e) min")
                    }
                    if let stand = summary.standHoursToday {
                        statRow(label: "Hrs de pie", value: "\(stand)")
                    }
                    if let flights = summary.flightsClimbedToday {
                        statRow(label: "Pisos subidos", value: "\(flights)")
                    }
                    if let basal = summary.basalKcalToday {
                        statRow(label: "Kcal basal", value: "\(Int(basal))")
                    }
                }
            }

            // Vitals
            if summary.restingHeartRate != nil || summary.hrvMs != nil || summary.vo2Max != nil {
                seccion(titulo: "VITALES") {
                    if let rhr = summary.restingHeartRate {
                        statRow(label: "RHR", value: "\(Int(rhr)) bpm")
                    }
                    if let hrv = summary.hrvMs {
                        statRow(label: "HRV", value: "\(Int(hrv)) ms")
                    }
                    if let v = summary.vo2Max {
                        statRow(label: "VO2 max", value: String(format: "%.1f", v))
                    }
                    if let spo2 = summary.spo2Percent {
                        statRow(label: "SpO2", value: String(format: "%.0f%%", spo2))
                    }
                    if let r = summary.respiratoryRate {
                        statRow(label: "Respiración", value: "\(Int(r)) /min")
                    }
                }
            }

            // Workouts
            if summary.workoutsLast7DaysCount > 0 {
                seccion(titulo: "ENTRENAMIENTOS (7 DÍAS)") {
                    statRow(label: "Sesiones", value: "\(summary.workoutsLast7DaysCount)")
                    statRow(label: "Calorías", value: "\(Int(summary.workoutsLast7DaysKcal)) kcal")
                    if !summary.topWorkoutTypes.isEmpty {
                        statRow(label: "Tipos", value: summary.topWorkoutTypes.prefix(3).joined(separator: ", "))
                    }
                }
            }

            // Nutrition logged elsewhere
            if let kcal = summary.loggedKcalToday, kcal > 0 {
                seccion(titulo: "YA CONSUMIDO HOY") {
                    statRow(label: "Calorías", value: "\(Int(kcal))")
                    if let p = summary.loggedProteinToday { statRow(label: "Proteína", value: "\(Int(p))g") }
                    if let c = summary.loggedCarbsToday { statRow(label: "Carbos", value: "\(Int(c))g") }
                    if let f = summary.loggedFatToday { statRow(label: "Grasa", value: "\(Int(f))g") }
                    if let w = summary.waterMlToday, w > 0 { statRow(label: "Agua", value: "\(Int(w))ml") }
                }
            }

            if let m = summary.mindfulMinutesToday, m > 0 {
                seccion(titulo: "MINDFULNESS HOY") {
                    statRow(label: "Tiempo", value: "\(m) min")
                }
            }
        }
    }

    private func seccion(titulo: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 2)
            content()
        }
    }

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
    }

    private func healthStat(icon: String, color: Color, value: String, label: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private func stepsFormatted(_ steps: Int) -> String {
        if steps >= 1000 {
            return String(format: "%.1fk", Double(steps) / 1000.0)
        }
        return "\(steps)"
    }
}
