import Foundation

// MARK: - Data Models

struct RecomendacionComida: Identifiable {
    let id = UUID()
    let tipo: String
    let descripcion: String
    let alimentos: [String]
    let calorias: Int
    let proteina: Int
    let carbohidratos: Int
    let grasa: Int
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
        workoutPrevisto: String?
    ) async {
        isLoading = true
        error = nil

        let prompt = construirPrompt(
            objetivo: objetivo,
            alimentos: alimentosDisponibles,
            recovery: recoveryScore,
            strain: strainScore,
            sleep: sleepHours,
            workout: workoutPrevisto
        )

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
        workout: String?
    ) -> String {
        let alimentosTexto = alimentos
            .filter { $0.activo && $0.cantidadDisponible > 0 }
            .map { "\($0.nombre): \(Int($0.calorias))kcal, P:\(Int($0.proteina))g, C:\(Int($0.carbohidratos))g, G:\(Int($0.grasa))g" }
            .joined(separator: "\n")

        var contextoWhoop = ""
        if let r = recovery {
            contextoWhoop += "Recovery: \(Int(r))%\n"
        }
        if let s = strain {
            contextoWhoop += "Strain ayer: \(String(format: "%.1f", s))\n"
        }
        if let sl = sleep {
            contextoWhoop += "Sueño: \(String(format: "%.1f", sl))h\n"
        }
        if let w = workout {
            contextoWhoop += "Entreno hoy: \(w)\n"
        }

        return """
        Genera un plan de comidas para hoy en formato JSON.

        OBJETIVO: \(objetivo.tipo.rawValue)
        Peso: \(objetivo.pesoActual)kg → \(objetivo.pesoMeta)kg
        Calorías objetivo: \(Int(objetivo.caloriasObjetivo)) kcal
        Proteína objetivo: \(Int(objetivo.proteinaObjetivo))g

        ESTADO FÍSICO:
        \(contextoWhoop.isEmpty ? "Sin datos" : contextoWhoop)

        ALIMENTOS DISPONIBLES:
        \(alimentosTexto.isEmpty ? "Sin alimentos registrados" : alimentosTexto)

        REGLAS:
        - Usa SOLO los alimentos listados
        - Ajusta calorías según recovery (bajo = menos calorías)
        - Distribuye proteína en todas las comidas

        Responde SOLO con este JSON:
        {"resumen":"análisis breve","calorias_ajustadas":2200,"proteina_total":160,"comidas":[{"tipo":"Desayuno","descripcion":"desc","alimentos":["item 1","item 2"],"calorias":400,"proteina":30,"carbohidratos":40,"grasa":15}],"consejos":["consejo 1"]}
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
                    let comida = RecomendacionComida(
                        tipo: comidaJson["tipo"] as? String ?? "",
                        descripcion: comidaJson["descripcion"] as? String ?? "",
                        alimentos: comidaJson["alimentos"] as? [String] ?? [],
                        calorias: comidaJson["calorias"] as? Int ?? 0,
                        proteina: comidaJson["proteina"] as? Int ?? 0,
                        carbohidratos: comidaJson["carbohidratos"] as? Int ?? 0,
                        grasa: comidaJson["grasa"] as? Int ?? 0
                    )
                    comidas.append(comida)
                }
            }

            return PlanDiario(
                fecha: fecha,
                resumenEstado: resumen,
                caloriasTotales: calorias,
                proteinaTotales: proteina,
                comidas: comidas,
                consejos: consejos
            )
        } catch {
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
