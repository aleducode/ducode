import Foundation

// MARK: - Data Models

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

    // Para compatibilidad con vistas existentes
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

// MARK: - Claude API Models

private struct ClaudeRequest: Codable {
    let model: String
    let maxTokens: Int
    let messages: [ClaudeMessage]

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case messages
    }
}

private struct ClaudeMessage: Codable {
    let role: String
    let content: String
}

private struct ClaudeResponse: Codable {
    let content: [ContentBlock]

    struct ContentBlock: Codable {
        let text: String?
    }
}

// MARK: - Nutrition AI Service (Claude)

@MainActor
class NutritionAIService: ObservableObject {
    // Configuration from AppConfig
    private let apiKey = AppConfig.claudeApiKey
    private let apiURL = "https://api.anthropic.com/v1/messages"
    private let model = AppConfig.claudeModel

    @Published var isLoading = false
    @Published var error: String?
    @Published var currentPlan: PlanDiario?

    func generarPlanDiario(
        objetivo: Objetivo,
        alimentosDisponibles: [Alimento],
        recoveryScore: Double?,
        strainScore: Double?,
        sleepHours: Double?,
        workoutPrevisto: String?,
        weeklyAnalytics: WhoopWeeklyAnalytics? = nil
    ) async {
        isLoading = true
        error = nil

        let prompt = construirPrompt(
            objetivo: objetivo,
            alimentos: alimentosDisponibles,
            recovery: recoveryScore,
            strain: strainScore,
            sleep: sleepHours,
            workout: workoutPrevisto,
            weeklyAnalytics: weeklyAnalytics
        )

        print("🤖 [NutritionAI] Generando plan con \(weeklyAnalytics?.daysWithData ?? 0) días de histórico")

        do {
            let response = try await sendMessage(prompt: prompt)
            currentPlan = parseResponse(response, fecha: Date())
            isLoading = false
        } catch {
            self.error = error.localizedDescription
            isLoading = false
        }
    }

    private func construirPrompt(
        objetivo: Objetivo,
        alimentos: [Alimento],
        recovery: Double?,
        strain: Double?,
        sleep: Double?,
        workout: String?,
        weeklyAnalytics: WhoopWeeklyAnalytics?
    ) -> String {
        let alimentosTexto = alimentos
            .filter { $0.activo && $0.cantidadDisponible > 0 }
            .map { "\($0.nombre): \(Int($0.calorias))kcal, P:\(Int($0.proteina))g, C:\(Int($0.carbohidratos))g, G:\(Int($0.grasa))g" }
            .joined(separator: "\n")

        // Contexto del día actual
        var contextoHoy = ""
        if let r = recovery {
            contextoHoy += "Recovery HOY: \(Int(r))%\n"
        }
        if let s = strain {
            contextoHoy += "Strain actual: \(String(format: "%.1f", s))\n"
        }
        if let sl = sleep {
            contextoHoy += "Sueño anoche: \(String(format: "%.1f", sl))h\n"
        }
        if let w = workout {
            contextoHoy += "Entreno planeado: \(w)\n"
        }

        // Histórico semanal
        let historicoSection: String
        if let analytics = weeklyAnalytics, analytics.daysWithData > 0 {
            historicoSection = analytics.generatePromptContext()
        } else {
            historicoSection = "Sin histórico disponible (primera vez o datos insuficientes)"
        }

        let alimentosSection = alimentosTexto.isEmpty
            ? "No hay alimentos registrados. Genera el plan con comida colombiana casera."
            : "Alimentos disponibles (priorizar estos):\n\(alimentosTexto)"

        return """
        Eres un nutricionista experto en COMIDA COLOMBIANA, con preferencia por platos caseros y tradicionales.
        Genera un plan de alimentación detallado y personalizado para hoy.

        OBJETIVO DEL USUARIO:
        - Meta: \(objetivo.tipo.rawValue)
        - Peso actual: \(objetivo.pesoActual)kg → Meta: \(objetivo.pesoMeta)kg
        - Calorías objetivo: \(Int(objetivo.caloriasObjetivo)) kcal/día
        - Proteína objetivo: \(Int(objetivo.proteinaObjetivo))g/día

        ESTADO FÍSICO HOY (Whoop):
        \(contextoHoy.isEmpty ? "Sin datos de hoy" : contextoHoy)

        \(historicoSection)

        \(alimentosSection)

        REGLAS DE PERSONALIZACIÓN:
        1. USA el histórico para ajustar calorías:
           - Si promedio de kcal quemadas es alto → aumentar calorías
           - Si recovery está bajando → priorizar descanso y proteína
           - Si hay deuda de sueño → incluir alimentos que ayuden al sueño
        2. Incluye el NOMBRE del plato colombiano (ej: "Bandeja Paisa", "Sancocho", "Ajiaco")
        3. Lista TODOS los ingredientes con cantidades en gramos
        4. Ajusta según recovery HOY:
           - Recovery < 33% (rojo): día ligero, más proteína, menos carbos
           - Recovery 33-66% (amarillo): balance normal
           - Recovery > 66% (verde): puede aumentar intensidad y carbos
        5. Si hay workout planeado: aumentar carbohidratos pre/post entreno
        6. Estructura: Desayuno, Almuerzo, Snacks (1-2), Cena

        PLATOS COLOMBIANOS SUGERIDOS (varía según macros necesarios):
        - Proteína alta: Bandeja paisa (sin chicharrón), Carne asada, Pollo sudado
        - Carbos moderados: Arroz con pollo, Sancocho, Ajiaco
        - Ligeros: Ceviche, Ensalada con aguacate, Frutas tropicales
        - Tradicionales: Arepa con huevo, Empanadas, Patacones

        Responde SOLO con este JSON (sin texto adicional):
        {
          "resumen": "Análisis personalizado basado en tu estado y tendencias de la semana",
          "calorias_ajustadas": 2200,
          "proteina_total": 160,
          "comidas": [
            {
              "tipo": "Desayuno",
              "nombre_plato": "Arepa con Huevo y Aguacate",
              "descripcion": "Energía para empezar el día",
              "ingredientes": [
                {"nombre": "Arepa de maíz", "cantidad": "1 unidad (80g)", "calorias": 160},
                {"nombre": "Huevo entero", "cantidad": "2 unidades", "calorias": 140},
                {"nombre": "Aguacate", "cantidad": "50g", "calorias": 80},
                {"nombre": "Queso campesino", "cantidad": "30g", "calorias": 90}
              ],
              "calorias": 470,
              "proteina": 22,
              "carbohidratos": 35,
              "grasa": 28
            }
          ],
          "consejos": [
            "Consejo basado en tu recovery y tendencia semanal",
            "Tip de hidratación o recuperación"
          ]
        }
        """
    }

    private func sendMessage(prompt: String) async throws -> String {
        var request = URLRequest(url: URL(string: apiURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body = ClaudeRequest(
            model: model,
            maxTokens: 2000,
            messages: [ClaudeMessage(role: "user", content: prompt)]
        )

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw NutritionAIError.apiError
        }

        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)

        guard let text = claudeResponse.content.first?.text else {
            throw NutritionAIError.noContent
        }

        return text
    }

    private func parseResponse(_ jsonString: String, fecha: Date) -> PlanDiario? {
        let cleanJson = jsonString
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonStart = cleanJson.firstIndex(of: "{"),
              let jsonEnd = cleanJson.lastIndex(of: "}") else {
            print("🔴 [NutritionAI] No se encontró JSON válido")
            return nil
        }

        let jsonOnly = String(cleanJson[jsonStart...jsonEnd])
        guard let data = jsonOnly.data(using: .utf8) else { return nil }

        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

            let resumen = json?["resumen"] as? String ?? ""
            let calorias = json?["calorias_ajustadas"] as? Int ?? 0
            let proteina = json?["proteina_total"] as? Int ?? 0
            let consejos = json?["consejos"] as? [String] ?? []

            var comidas: [RecomendacionComida] = []

            if let comidasJson = json?["comidas"] as? [[String: Any]] {
                for comidaJson in comidasJson {
                    // Parsear ingredientes
                    var ingredientes: [Ingrediente] = []
                    if let ingredientesJson = comidaJson["ingredientes"] as? [[String: Any]] {
                        for ingJson in ingredientesJson {
                            let ingrediente = Ingrediente(
                                nombre: ingJson["nombre"] as? String ?? "",
                                cantidad: ingJson["cantidad"] as? String ?? "",
                                calorias: ingJson["calorias"] as? Int ?? 0
                            )
                            ingredientes.append(ingrediente)
                        }
                    }

                    // Fallback: si no hay ingredientes nuevos, usar alimentos legacy
                    if ingredientes.isEmpty, let alimentosLegacy = comidaJson["alimentos"] as? [String] {
                        ingredientes = alimentosLegacy.map { Ingrediente(nombre: $0, cantidad: "", calorias: 0) }
                    }

                    let comida = RecomendacionComida(
                        tipo: comidaJson["tipo"] as? String ?? "",
                        nombrePlato: comidaJson["nombre_plato"] as? String ?? comidaJson["descripcion"] as? String ?? "",
                        descripcion: comidaJson["descripcion"] as? String ?? "",
                        ingredientes: ingredientes,
                        calorias: comidaJson["calorias"] as? Int ?? 0,
                        proteina: comidaJson["proteina"] as? Int ?? 0,
                        carbohidratos: comidaJson["carbohidratos"] as? Int ?? 0,
                        grasa: comidaJson["grasa"] as? Int ?? 0
                    )
                    comidas.append(comida)
                }
            }

            print("🟢 [NutritionAI] Plan parseado: \(comidas.count) comidas")
            return PlanDiario(
                fecha: fecha,
                resumenEstado: resumen,
                caloriasTotales: calorias,
                proteinaTotales: proteina,
                comidas: comidas,
                consejos: consejos
            )
        } catch {
            print("🔴 [NutritionAI] Error parseando JSON: \(error)")
            return nil
        }
    }
}

enum NutritionAIError: LocalizedError {
    case apiError
    case noContent

    var errorDescription: String? {
        switch self {
        case .apiError: return "Error de API"
        case .noContent: return "Sin contenido"
        }
    }
}
