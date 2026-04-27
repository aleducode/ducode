import Foundation
import FoundationModels

// MARK: - Display Models (consumidos por las vistas)

struct Ingrediente: Identifiable {
    let id = UUID()
    let nombre: String
    let cantidad: String
    let calorias: Int
}

struct RecomendacionComida: Identifiable {
    let id = UUID()
    let tipo: String
    let nombrePlato: String
    let descripcion: String
    let ingredientes: [Ingrediente]
    let calorias: Int
    let proteina: Int
    let carbohidratos: Int
    let grasa: Int

    var alimentos: [String] {
        ingredientes.map { "\($0.nombre) (\($0.cantidad))" }
    }
}

struct PlanDiario {
    let fecha: Date
    let resumenEstado: String
    let caloriasTotales: Int
    let proteinaTotales: Int
    let comidas: [RecomendacionComida]
    let consejos: [String]
}

// MARK: - Generable Models (estructura garantizada por Foundation Models)

@Generable
private struct PlanGenerado {
    @Guide(description: "Análisis personalizado en 1-2 frases del estado del usuario y por qué este plan")
    let resumen: String

    @Guide(description: "Calorías totales del día ajustadas según objetivo y estado físico")
    let caloriasTotales: Int

    @Guide(description: "Proteína total del día en gramos")
    let proteinaTotal: Int

    @Guide(description: "Comidas del día en orden cronológico: desayuno, almuerzo, snack, cena")
    let comidas: [ComidaGenerada]

    @Guide(description: "2 a 3 consejos cortos de hidratación, recuperación o nutrición")
    let consejos: [String]
}

@Generable
private struct ComidaGenerada {
    @Guide(description: "Tipo de comida, uno de: Desayuno, Almuerzo, Snack, Cena")
    let tipo: String

    @Guide(description: "Nombre del plato según el estilo de cocina del usuario indicado en las instrucciones")
    let nombrePlato: String

    @Guide(description: "Descripción breve del plato en 1 frase")
    let descripcion: String

    @Guide(description: "Ingredientes con cantidades concretas")
    let ingredientes: [IngredienteGenerado]

    @Guide(description: "Calorías totales de la comida")
    let calorias: Int

    @Guide(description: "Proteína de la comida en gramos")
    let proteina: Int

    @Guide(description: "Carbohidratos de la comida en gramos")
    let carbohidratos: Int

    @Guide(description: "Grasa de la comida en gramos")
    let grasa: Int
}

@Generable
private struct IngredienteGenerado {
    let nombre: String

    @Guide(description: "Cantidad con unidad concreta: '100g', '2 unidades', '1 taza', '50ml'")
    let cantidad: String

    @Guide(description: "Calorías aproximadas del ingrediente")
    let calorias: Int
}

// MARK: - Service

@MainActor
class NutritionAIService: ObservableObject {
    @Published var isLoading = false
    @Published var error: String?
    @Published var currentPlan: PlanDiario?
    @Published var availability: SystemLanguageModel.Availability
    @Published var regeneratingMealIndex: Int?

    init() {
        self.availability = SystemLanguageModel.default.availability
    }

    private func buildInstructions(preferences: UserPreferences?) -> String {
        let cuisines = preferences?.cuisines.filter { $0 != .sinPreferencia } ?? []
        let dietary = preferences?.dietary ?? []
        let allergies = preferences?.allergies.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let dislikes = preferences?.dislikes.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let cuisineLine: String
        if cuisines.isEmpty {
            cuisineLine = "Genera platos de comida casera saludable internacional, variada en estilos."
        } else if cuisines.count == 1 {
            cuisineLine = "Especializado en \(cuisines[0].promptHint)."
        } else {
            let hints = cuisines.map { $0.promptHint }.joined(separator: "; o ")
            cuisineLine = "Combina y rota entre estos estilos: \(hints)."
        }

        var dietarySection = ""
        if !dietary.isEmpty {
            let rules = dietary.map { "  • \($0.rawValue): \($0.promptRule)" }.joined(separator: "\n")
            dietarySection = "\n\nRESTRICCIONES DIETÉTICAS (obligatorias):\n\(rules)"
        }

        var avoidSection = ""
        if !allergies.isEmpty {
            avoidSection += "\n\nALERGIAS (NUNCA incluir): \(allergies)"
        }
        if !dislikes.isEmpty {
            avoidSection += "\n\nNO LE GUSTA (evitar): \(dislikes)"
        }

        let extraNotes = (preferences?.extraNotes ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        var notesSection = ""
        if !extraNotes.isEmpty {
            notesSection = "\n\nNOTAS DEL USUARIO (instrucciones adicionales personales que debes respetar):\n\(extraNotes)"
        }

        return """
        Eres un nutricionista experto que genera planes de alimentación diarios personalizados.
        \(cuisineLine)

        Considera el objetivo del usuario, su estado físico (datos de Whoop) y los alimentos disponibles en su inventario.

        Reglas generales:
        - Usa los alimentos del inventario cuando el usuario los provee.
        - Ajusta calorías y macros al objetivo y al estado físico:
          Recovery <33% (rojo): día ligero, más proteína, menos carbos.
          Recovery 33-66% (amarillo): balance normal.
          Recovery >66% (verde): puede aumentar carbos e intensidad.
        - Si hay deuda de sueño, incluye alimentos que ayuden al descanso (banano, almendras, avena).
        - Si hay workout planeado, sube carbohidratos pre y post entreno.
        - Estructura siempre 4 comidas en este orden: Desayuno, Almuerzo, Snack, Cena.
        - Cantidades de ingredientes siempre en gramos o unidades concretas (ej: "100g", "2 unidades").
        - Las macros de cada comida deben sumar coherentemente sus calorías (4 kcal/g proteína, 4 kcal/g carbo, 9 kcal/g grasa).\(dietarySection)\(avoidSection)\(notesSection)
        """
    }

    func refreshAvailability() {
        availability = SystemLanguageModel.default.availability
    }

    var isAvailable: Bool {
        availability == .available
    }

    var availabilityMessage: String {
        mensajeAvailability(availability)
    }

    func generarPlanDiario(
        objetivo: Objetivo,
        alimentosDisponibles: [Alimento],
        preferences: UserPreferences?,
        recoveryScore: Double?,
        strainScore: Double?,
        sleepHours: Double?,
        workoutPrevisto: String?,
        weeklyAnalytics: WhoopWeeklyAnalytics? = nil,
        healthSummary: HealthSummary? = nil
    ) async {
        availability = SystemLanguageModel.default.availability

        guard availability == .available else {
            error = mensajeAvailability(availability)
            print("🔴 [NutritionAI] Modelo no disponible: \(availability)")
            return
        }

        isLoading = true
        error = nil
        defer { isLoading = false }

        let prompt = construirPrompt(
            objetivo: objetivo,
            alimentos: alimentosDisponibles,
            recovery: recoveryScore,
            strain: strainScore,
            sleep: sleepHours,
            workout: workoutPrevisto,
            weeklyAnalytics: weeklyAnalytics,
            healthSummary: healthSummary
        )

        print("🤖 [NutritionAI] Generando plan on-device con \(weeklyAnalytics?.daysWithData ?? 0) días de histórico")

        do {
            let session = LanguageModelSession(instructions: buildInstructions(preferences: preferences))
            let response = try await session.respond(
                to: prompt,
                generating: PlanGenerado.self
            )
            currentPlan = mapToDisplay(response.content, fecha: Date())
            print("🟢 [NutritionAI] Plan generado: \(response.content.comidas.count) comidas")
        } catch {
            self.error = error.localizedDescription
            print("🔴 [NutritionAI] Error generando plan: \(error)")
        }
    }

    private func construirPrompt(
        objetivo: Objetivo,
        alimentos: [Alimento],
        recovery: Double?,
        strain: Double?,
        sleep: Double?,
        workout: String?,
        weeklyAnalytics: WhoopWeeklyAnalytics?,
        healthSummary: HealthSummary? = nil
    ) -> String {
        let alimentosTexto = alimentos
            .filter { $0.activo && $0.cantidadDisponible > 0 }
            .prefix(20)
            .map { "- \($0.nombre): \(Int($0.calorias))kcal P\(Int($0.proteina))g C\(Int($0.carbohidratos))g G\(Int($0.grasa))g" }
            .joined(separator: "\n")

        var contextoHoy: [String] = []
        if let r = recovery { contextoHoy.append("Recovery \(Int(r))%") }
        if let s = strain { contextoHoy.append("Strain \(String(format: "%.1f", s))") }
        if let sl = sleep { contextoHoy.append("Sueño \(String(format: "%.1f", sl))h") }
        if let w = workout { contextoHoy.append("Workout: \(w)") }
        let contextoTexto = contextoHoy.isEmpty ? "Sin datos de Whoop hoy" : contextoHoy.joined(separator: ", ")

        let historicoTexto: String
        if let analytics = weeklyAnalytics, analytics.daysWithData > 0 {
            historicoTexto = analytics.generatePromptContext()
        } else {
            historicoTexto = "Sin histórico"
        }

        let alimentosSection = alimentosTexto.isEmpty
            ? "Sin inventario registrado. Usa ingredientes comunes y accesibles según el estilo de cocina."
            : "Alimentos disponibles (priorizar):\n\(alimentosTexto)"

        let healthSection: String
        if let s = healthSummary, s.hasAnyData {
            healthSection = "\n\(s.generatePromptContext())\n"
        } else {
            healthSection = ""
        }

        return """
        OBJETIVO: \(objetivo.tipo.rawValue), \(Int(objetivo.pesoActual))kg → \(Int(objetivo.pesoMeta))kg
        Meta calórica diaria: \(Int(objetivo.caloriasObjetivo)) kcal
        Meta proteína diaria: \(Int(objetivo.proteinaObjetivo))g

        ESTADO HOY: \(contextoTexto)

        HISTÓRICO SEMANAL: \(historicoTexto)
        \(healthSection)
        \(alimentosSection)

        Genera el plan del día completo siguiendo las reglas de tus instrucciones.
        """
    }

    // MARK: - Regenerate single meal

    func regenerarComida(
        at indice: Int,
        objetivo: Objetivo,
        alimentosDisponibles: [Alimento],
        preferences: UserPreferences?,
        recoveryScore: Double?,
        strainScore: Double?,
        sleepHours: Double?,
        healthSummary: HealthSummary? = nil
    ) async {
        availability = SystemLanguageModel.default.availability
        guard availability == .available else {
            error = mensajeAvailability(availability)
            return
        }
        guard let plan = currentPlan, indice >= 0, indice < plan.comidas.count else { return }

        let comidaActual = plan.comidas[indice]
        regeneratingMealIndex = indice
        error = nil
        defer { regeneratingMealIndex = nil }

        let otrosPlatos = plan.comidas.enumerated()
            .filter { $0.offset != indice }
            .map { $0.element.nombrePlato }
            .joined(separator: ", ")

        let alimentosTexto = alimentosDisponibles
            .filter { $0.activo && $0.cantidadDisponible > 0 }
            .prefix(15)
            .map { "- \($0.nombre): \(Int($0.calorias))kcal P\(Int($0.proteina))g C\(Int($0.carbohidratos))g G\(Int($0.grasa))g" }
            .joined(separator: "\n")

        var contextoLine = ""
        if let r = recoveryScore, r > 0 { contextoLine += "Recovery \(Int(r))%, " }
        if let s = strainScore, s > 0 { contextoLine += "Strain \(String(format: "%.1f", s)), " }
        if let sl = sleepHours, sl > 0 { contextoLine += "Sueño \(String(format: "%.1f", sl))h" }
        contextoLine = contextoLine.trimmingCharacters(in: CharacterSet(charactersIn: ", "))

        let healthLine = healthSummary?.hasAnyData == true ? "\n\(healthSummary!.generatePromptContext())" : ""

        let prompt = """
        El usuario quiere REEMPLAZAR UNA comida específica de su plan diario porque no le gustó o quiere cambiar.

        COMIDA A REEMPLAZAR:
        - Tipo: \(comidaActual.tipo)
        - Plato actual (que NO le gustó, NO repetir): \(comidaActual.nombrePlato)

        REQUISITOS DEL NUEVO PLATO:
        - Tipo: \(comidaActual.tipo) (mismo tipo de comida)
        - Aproximadamente \(comidaActual.calorias) kcal (±15%)
        - Aproximadamente \(comidaActual.proteina)g proteína (±20%)
        - Distinto al plato anterior y a los otros del día

        OTROS PLATOS DEL DÍA (NO repitas estos): \(otrosPlatos)

        CONTEXTO DEL USUARIO:
        - Objetivo: \(objetivo.tipo.rawValue), meta diaria \(Int(objetivo.caloriasObjetivo))kcal / \(Int(objetivo.proteinaObjetivo))g proteína
        \(contextoLine.isEmpty ? "" : "- Estado hoy: \(contextoLine)")\(healthLine)

        \(alimentosTexto.isEmpty ? "" : "ALIMENTOS DISPONIBLES (priorizar):\n\(alimentosTexto)\n")
        Genera UNA sola comida nueva, completa con ingredientes, macros y descripción.
        """

        do {
            let session = LanguageModelSession(instructions: buildInstructions(preferences: preferences))
            let response = try await session.respond(to: prompt, generating: ComidaGenerada.self)
            let nueva = mapComida(response.content)
            replaceMeal(at: indice, with: nueva)
            print("🟢 [NutritionAI] Comida regenerada en pos \(indice): \(nueva.nombrePlato)")
        } catch {
            self.error = error.localizedDescription
            print("🔴 [NutritionAI] Error regenerando comida: \(error)")
        }
    }

    private func mapComida(_ c: ComidaGenerada) -> RecomendacionComida {
        RecomendacionComida(
            tipo: c.tipo,
            nombrePlato: c.nombrePlato,
            descripcion: c.descripcion,
            ingredientes: c.ingredientes.map {
                Ingrediente(nombre: $0.nombre, cantidad: $0.cantidad, calorias: $0.calorias)
            },
            calorias: c.calorias,
            proteina: c.proteina,
            carbohidratos: c.carbohidratos,
            grasa: c.grasa
        )
    }

    private func replaceMeal(at indice: Int, with nueva: RecomendacionComida) {
        guard let plan = currentPlan, indice < plan.comidas.count else { return }
        var comidas = plan.comidas
        comidas[indice] = nueva
        let totalKcal = comidas.reduce(0) { $0 + $1.calorias }
        let totalProtein = comidas.reduce(0) { $0 + $1.proteina }
        currentPlan = PlanDiario(
            fecha: plan.fecha,
            resumenEstado: plan.resumenEstado,
            caloriasTotales: totalKcal,
            proteinaTotales: totalProtein,
            comidas: comidas,
            consejos: plan.consejos
        )
    }

    private func mapToDisplay(_ generado: PlanGenerado, fecha: Date) -> PlanDiario {
        let comidas = generado.comidas.map { c in
            RecomendacionComida(
                tipo: c.tipo,
                nombrePlato: c.nombrePlato,
                descripcion: c.descripcion,
                ingredientes: c.ingredientes.map {
                    Ingrediente(nombre: $0.nombre, cantidad: $0.cantidad, calorias: $0.calorias)
                },
                calorias: c.calorias,
                proteina: c.proteina,
                carbohidratos: c.carbohidratos,
                grasa: c.grasa
            )
        }
        return PlanDiario(
            fecha: fecha,
            resumenEstado: generado.resumen,
            caloriasTotales: generado.caloriasTotales,
            proteinaTotales: generado.proteinaTotal,
            comidas: comidas,
            consejos: generado.consejos
        )
    }

    private func mensajeAvailability(_ availability: SystemLanguageModel.Availability) -> String {
        switch availability {
        case .available:
            return ""
        case .unavailable(.deviceNotEligible):
            return "Tu dispositivo no soporta Apple Intelligence. Se requiere iPhone 15 Pro o superior."
        case .unavailable(.appleIntelligenceNotEnabled):
            return "Activa Apple Intelligence en Ajustes → Apple Intelligence y Siri."
        case .unavailable(.modelNotReady):
            return "El modelo se está descargando. Intenta de nuevo en unos minutos."
        case .unavailable:
            return "Apple Intelligence no está disponible en este momento."
        }
    }
}
