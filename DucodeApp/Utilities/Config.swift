import Foundation

/// Configuracion centralizada de la app
/// Las credenciales se leen desde Info.plist (que las obtiene de Secrets.xcconfig)
enum AppConfig {
    // MARK: - Info.plist Bundle

    private static let infoDictionary: [String: Any] = {
        guard let dict = Bundle.main.infoDictionary else {
            fatalError("Info.plist no encontrado")
        }
        return dict
    }()

    // MARK: - Whoop API

    static let whoopClientId: String = {
        guard let value = infoDictionary["WHOOP_CLIENT_ID"] as? String, !value.isEmpty, value != "$(WHOOP_CLIENT_ID)" else {
            fatalError("WHOOP_CLIENT_ID no configurado en Secrets.xcconfig")
        }
        return value
    }()

    static let whoopClientSecret: String = {
        guard let value = infoDictionary["WHOOP_CLIENT_SECRET"] as? String, !value.isEmpty, value != "$(WHOOP_CLIENT_SECRET)" else {
            fatalError("WHOOP_CLIENT_SECRET no configurado en Secrets.xcconfig")
        }
        return value
    }()

    static let whoopRedirectUri = "ducode://oauth/callback"

    // MARK: - Claude API

    static let claudeApiKey: String = {
        guard let value = infoDictionary["CLAUDE_API_KEY"] as? String, !value.isEmpty, value != "$(CLAUDE_API_KEY)" else {
            fatalError("CLAUDE_API_KEY no configurado en Secrets.xcconfig")
        }
        return value
    }()

    static let claudeModel = "claude-sonnet-4-20250514"

    // MARK: - Whoop URLs

    static let whoopAuthURL = "https://api.prod.whoop.com/oauth/oauth2/auth"
    static let whoopTokenURL = "https://api.prod.whoop.com/oauth/oauth2/token"
    static let whoopAPIBaseURL = "https://api.prod.whoop.com/developer/v2"

    // MARK: - Scopes
    // "offline" es necesario para obtener refresh_token

    static let whoopScopes = [
        "offline",
        "read:recovery",
        "read:cycles",
        "read:workout",
        "read:sleep",
        "read:profile",
        "read:body_measurement"
    ]
}

/// Helper para formatear fechas
extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var endOfDay: Date {
        var components = DateComponents()
        components.day = 1
        components.second = -1
        return Calendar.current.date(byAdding: components, to: startOfDay)!
    }

    func isToday() -> Bool {
        Calendar.current.isDateInToday(self)
    }
}

/// Helper para colores basados en valores
extension Double {
    var recoveryColor: String {
        if self >= 67 { return "green" }
        if self >= 34 { return "yellow" }
        return "red"
    }
}
