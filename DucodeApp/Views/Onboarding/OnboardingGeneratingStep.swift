import SwiftUI
import SwiftData

struct OnboardingGeneratingStep: View {
    @ObservedObject var state: OnboardingState
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var whoopService: WhoopService
    @EnvironmentObject var nutritionAI: NutritionAIService
    @EnvironmentObject var healthKit: HealthKitService
    let onComplete: () -> Void

    @State private var phase: Phase = .saving
    @State private var pulse = false
    @State private var aiUnavailable = false
    @State private var aiUnavailableMessage = ""

    enum Phase {
        case saving
        case generating
        case done
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Color.orange.opacity(0.2 - Double(i) * 0.05), lineWidth: 2)
                        .frame(width: 140 + CGFloat(i * 40), height: 140 + CGFloat(i * 40))
                        .scaleEffect(pulse ? 1.05 : 1)
                        .opacity(pulse ? 0.4 : 1)
                        .animation(
                            .easeInOut(duration: 1.6)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.2),
                            value: pulse
                        )
                }

                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 100, height: 100)

                Image(systemName: phase == .done ? "checkmark.circle.fill" : "sparkles")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(phase == .done ? .green : .orange)
                    .symbolEffect(.bounce, value: phase)
            }

            VStack(spacing: 8) {
                Text(headlineText)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                Text(subtitleText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .contentTransition(.opacity)
            }

            Spacer()

            if aiUnavailable {
                VStack(spacing: 12) {
                    Text(aiUnavailableMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    OnboardingPrimaryButton(title: "Continuar al inicio", icon: "house.fill") {
                        onComplete()
                    }
                }
            } else if phase == .done {
                OnboardingPrimaryButton(title: "Ver mi plan", icon: "arrow.right") {
                    onComplete()
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .onAppear {
            pulse = true
            Task { await runFlow() }
        }
    }

    private var headlineText: String {
        switch phase {
        case .saving: return "Guardando tus datos…"
        case .generating: return "Generando tu primer plan…"
        case .done: return "¡Tu plan está listo!"
        }
    }

    private var subtitleText: String {
        switch phase {
        case .saving: return "Configurando tu perfil personalizado"
        case .generating: return "Apple Intelligence está creando un plan basado en tu objetivo, preferencias y estado físico"
        case .done: return "Tu primer plan personalizado te espera en el dashboard"
        }
    }

    @MainActor
    private func runFlow() async {
        // Persistir todo
        let objetivo = saveObjetivo()
        let preferences = savePreferences()
        let alimentos = saveAlimentos()

        try? modelContext.save()

        try? await Task.sleep(nanoseconds: 600_000_000)

        withAnimation(.smooth) { phase = .generating }

        // Refrescar HealthKit antes de generar
        if healthKit.hasRequestedAuthorization {
            await healthKit.refreshAll()
        }

        // Generar primer plan
        await nutritionAI.generarPlanDiario(
            objetivo: objetivo,
            alimentosDisponibles: alimentos,
            preferences: preferences,
            recoveryScore: whoopService.recoveryPercentage > 0 ? whoopService.recoveryPercentage : nil,
            strainScore: whoopService.strainScore > 0 ? whoopService.strainScore : nil,
            sleepHours: whoopService.sleepHours > 0 ? whoopService.sleepHours : nil,
            workoutPrevisto: nil,
            weeklyAnalytics: nil,
            healthSummary: healthKit.summary.hasAnyData ? healthKit.summary : nil
        )

        if !nutritionAI.isAvailable {
            aiUnavailableMessage = nutritionAI.availabilityMessage
            withAnimation(.smooth) { aiUnavailable = true }
            return
        }

        try? await Task.sleep(nanoseconds: 400_000_000)
        withAnimation(.smooth) { phase = .done }
    }

    private func saveObjetivo() -> Objetivo {
        // Desactivar previos
        let descriptor = FetchDescriptor<Objetivo>(predicate: #Predicate { $0.activo })
        if let prev = try? modelContext.fetch(descriptor) {
            prev.forEach { $0.activo = false }
        }

        let nuevo = Objetivo(
            tipo: state.tipoObjetivo,
            pesoActual: state.pesoActual,
            pesoMeta: state.pesoMeta,
            altura: state.altura,
            edad: Int(state.edad),
            nivelActividad: state.nivelActividad,
            proteinaPorKg: 2.0
        )
        modelContext.insert(nuevo)
        return nuevo
    }

    private func savePreferences() -> UserPreferences {
        let descriptor = FetchDescriptor<UserPreferences>()
        let existing = (try? modelContext.fetch(descriptor)) ?? []
        existing.forEach { modelContext.delete($0) }

        let prefs = UserPreferences(
            cuisines: Array(state.cuisines),
            dietary: Array(state.dietary),
            allergies: state.allergies,
            dislikes: state.dislikes,
            extraNotes: state.extraNotes
        )
        modelContext.insert(prefs)
        return prefs
    }

    private func saveAlimentos() -> [Alimento] {
        var nuevos: [Alimento] = []
        for ejemplo in Alimento.ejemplos where state.alimentosSeleccionados.contains(ejemplo.0) {
            let a = Alimento(
                nombre: ejemplo.0,
                proteina: ejemplo.1,
                carbohidratos: ejemplo.2,
                grasa: ejemplo.3,
                calorias: ejemplo.4,
                cantidadDisponible: 100,
                unidad: "g"
            )
            modelContext.insert(a)
            nuevos.append(a)
        }
        return nuevos
    }
}
