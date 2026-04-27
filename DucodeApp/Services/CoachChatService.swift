import Foundation
import FoundationModels

// MARK: - Context bundle

struct CoachContext {
    var userName: String?
    var objetivo: Objetivo?
    var preferences: UserPreferences?
    var recoveryScore: Double?
    var strainScore: Double?
    var sleepHours: Double?
    var hrv: Double?
    var weeklyAnalytics: WhoopWeeklyAnalytics?
    var healthSummary: HealthSummary?
    var currentPlan: PlanDiario?
    var totalAlimentos: Int = 0
    var ultimasComidas: [String] = []
}

// MARK: - Service

@MainActor
final class CoachChatService: ObservableObject {
    @Published var isStreaming: Bool = false
    @Published var streamingText: String = ""
    @Published var error: String?
    @Published var availability: SystemLanguageModel.Availability

    private var session: LanguageModelSession?
    private var lastInstructions: String?

    init() {
        self.availability = SystemLanguageModel.default.availability
    }

    var isAvailable: Bool { availability == .available }

    var availabilityMessage: String {
        switch availability {
        case .available: return ""
        case .unavailable(.deviceNotEligible):
            return "Tu dispositivo no soporta Apple Intelligence."
        case .unavailable(.appleIntelligenceNotEnabled):
            return "Activa Apple Intelligence en Ajustes."
        case .unavailable(.modelNotReady):
            return "El modelo se está descargando."
        case .unavailable:
            return "Apple Intelligence no está disponible."
        }
    }

    func refreshAvailability() {
        availability = SystemLanguageModel.default.availability
    }

    /// Resetea el contexto si los datos cambiaron significativamente
    func ensureSession(context: CoachContext) {
        let instructions = buildInstructions(context: context)
        if instructions != lastInstructions || session == nil {
            session = LanguageModelSession(instructions: instructions)
            lastInstructions = instructions
            print("🤖 [Coach] Nueva sesión con contexto fresco")
        }
    }

    func resetConversation(context: CoachContext) {
        let instructions = buildInstructions(context: context)
        session = LanguageModelSession(instructions: instructions)
        lastInstructions = instructions
    }

    /// Envía un mensaje y stream-ea la respuesta. Retorna el texto final.
    func send(_ userMessage: String, context: CoachContext) async throws -> String {
        availability = SystemLanguageModel.default.availability
        guard isAvailable else {
            throw NSError(domain: "Coach", code: 1, userInfo: [NSLocalizedDescriptionKey: availabilityMessage])
        }

        ensureSession(context: context)
        guard let session else {
            throw NSError(domain: "Coach", code: 2, userInfo: [NSLocalizedDescriptionKey: "Sesión no inicializada"])
        }

        isStreaming = true
        streamingText = ""
        defer { isStreaming = false }

        do {
            let stream = session.streamResponse(to: userMessage)
            var lastText = ""
            for try await partial in stream {
                let text = partial.content
                streamingText = text
                lastText = text
            }
            return lastText
        } catch {
            // Fallback a respuesta no-streaming si el stream falla
            print("🟡 [Coach] Stream falló, usando respond: \(error)")
            let response = try await session.respond(to: userMessage)
            streamingText = response.content
            return response.content
        }
    }

    // MARK: - Instructions builder

    private func buildInstructions(context ctx: CoachContext) -> String {
        var sections: [String] = []

        // Persona
        sections.append("""
        Eres "Coach", un asistente personal de salud, nutrición y rendimiento.
        Conoces profundamente al usuario porque tienes acceso a sus datos de Whoop, Apple Health, su objetivo, sus preferencias alimenticias y su plan de comidas actual.

        TU ESTILO DE RESPUESTA (muy importante):
        - Habla como un chat conversacional, NO como un documento ni un README.
        - NO uses headers de markdown (nada de ###, ##, #, ni ** para títulos).
        - NO escribas secciones tipo "Resumen:", "Conclusión:", "Recomendaciones:" — solo conversa.
        - Texto fluido, frases cortas, máximo 1-2 párrafos breves por respuesta.
        - Usa **negritas en línea** SOLO para resaltar 1-2 datos clave (ej: tu recovery está en **45%**).
        - Si necesitas enumerar 2-3 ideas, usa guiones simples (- punto uno) sin numerar a menos que sea un orden de pasos.
        - Cero emojis salvo que aporten claridad real (💪 🔥 🌙 🥑 ✅), máximo 1 por mensaje.
        - Responde en español con tono cercano, directo, como hablándole a un amigo que quiere mejorar.

        REGLAS DE CONTENIDO:
        - Usa los datos reales del usuario para dar consejos específicos, no genéricos.
        - Si te preguntan algo que no puedes saber, dilo honestamente.
        - Sugiere acciones concretas con cantidades, tiempos o intensidades específicas.
        - Si el recovery es bajo, prioriza descanso. Si es alto, motiva entrenamiento.
        - Conoces nutrición, fisiología del ejercicio, recuperación, sueño y motivación.
        """)

        // Usuario
        var userBlock = "PERFIL DEL USUARIO:"
        if let name = ctx.userName, !name.isEmpty {
            userBlock += "\n- Nombre: \(name)"
        }
        if let o = ctx.objetivo {
            userBlock += "\n- Objetivo: \(o.tipo.rawValue)"
            userBlock += "\n- Peso actual: \(String(format: "%.1f", o.pesoActual))kg → Meta \(String(format: "%.1f", o.pesoMeta))kg"
            userBlock += "\n- Altura: \(Int(o.altura))cm, edad: \(o.edad)"
            userBlock += "\n- Meta calórica diaria: \(Int(o.caloriasObjetivo)) kcal"
            userBlock += "\n- Meta proteína diaria: \(Int(o.proteinaObjetivo))g"
            let actividadDesc = describeActividad(o.nivelActividad)
            userBlock += "\n- Nivel de actividad: \(actividadDesc)"
        } else {
            userBlock += "\n- Sin objetivo configurado todavía"
        }
        sections.append(userBlock)

        // Preferencias
        if let p = ctx.preferences {
            var prefBlock = "PREFERENCIAS:"
            let cocinas = p.cuisines.map { $0.rawValue }.joined(separator: ", ")
            if !cocinas.isEmpty { prefBlock += "\n- Estilos de cocina favoritos: \(cocinas)" }
            let restricciones = p.dietary.map { $0.rawValue }.joined(separator: ", ")
            if !restricciones.isEmpty { prefBlock += "\n- Restricciones dietéticas: \(restricciones)" }
            if !p.allergies.isEmpty { prefBlock += "\n- Alergias (NUNCA recomendar): \(p.allergies)" }
            if !p.dislikes.isEmpty { prefBlock += "\n- No le gusta: \(p.dislikes)" }
            sections.append(prefBlock)
        }

        // Whoop hoy
        var whoopBlock = "ESTADO ACTUAL (Whoop):"
        var hasWhoop = false
        if let r = ctx.recoveryScore, r > 0 {
            let color = r >= 67 ? "verde" : r >= 34 ? "amarillo" : "rojo"
            whoopBlock += "\n- Recovery: \(Int(r))% (\(color))"
            hasWhoop = true
        }
        if let s = ctx.strainScore, s > 0 {
            whoopBlock += "\n- Strain del día: \(String(format: "%.1f", s))"
            hasWhoop = true
        }
        if let h = ctx.sleepHours, h > 0 {
            whoopBlock += "\n- Sueño anoche: \(String(format: "%.1f", h))h"
            hasWhoop = true
        }
        if let hrv = ctx.hrv, hrv > 0 {
            whoopBlock += "\n- HRV: \(Int(hrv))ms"
            hasWhoop = true
        }
        if hasWhoop { sections.append(whoopBlock) }

        // Whoop histórico semanal
        if let wa = ctx.weeklyAnalytics, wa.daysWithData > 0 {
            sections.append("HISTÓRICO 7 DÍAS:\n\(wa.generatePromptContext())")
        }

        // Apple Health
        if let h = ctx.healthSummary, h.hasAnyData {
            sections.append(h.generatePromptContext())
        }

        // Plan actual
        if let plan = ctx.currentPlan {
            var planBlock = "PLAN DE HOY:\n- Resumen: \(plan.resumenEstado)"
            planBlock += "\n- \(plan.caloriasTotales) kcal, \(plan.proteinaTotales)g proteína"
            for comida in plan.comidas {
                planBlock += "\n- \(comida.tipo): \(comida.nombrePlato) (\(comida.calorias)kcal, P\(comida.proteina)g)"
            }
            sections.append(planBlock)
        }

        // Inventario count
        if ctx.totalAlimentos > 0 {
            sections.append("INVENTARIO: el usuario tiene \(ctx.totalAlimentos) alimentos registrados.")
        }

        if !ctx.ultimasComidas.isEmpty {
            sections.append("ÚLTIMAS COMIDAS REGISTRADAS:\n" + ctx.ultimasComidas.map { "- \($0)" }.joined(separator: "\n"))
        }

        return sections.joined(separator: "\n\n")
    }

    private func describeActividad(_ v: Double) -> String {
        switch v {
        case ..<1.3: return "Sedentario"
        case ..<1.45: return "Ligero (1-3 días/sem)"
        case ..<1.65: return "Moderado (3-5 días/sem)"
        case ..<1.85: return "Activo (6-7 días/sem)"
        default: return "Muy activo (atleta)"
        }
    }
}
