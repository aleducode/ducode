import Foundation
import AuthenticationServices

// MARK: - Whoop API Models

struct WhoopTokenResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int
    let tokenType: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
    }
}

struct WhoopUser: Codable {
    let userId: Int
    let email: String
    let firstName: String
    let lastName: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case email
        case firstName = "first_name"
        case lastName = "last_name"
    }
}

struct WhoopRecovery: Codable {
    let cycleId: Int
    let sleepId: Int
    let userId: Int
    let createdAt: String
    let updatedAt: String
    let score: RecoveryScore

    enum CodingKeys: String, CodingKey {
        case cycleId = "cycle_id"
        case sleepId = "sleep_id"
        case userId = "user_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case score
    }

    struct RecoveryScore: Codable {
        let userCalibrating: Bool
        let recoveryScore: Double
        let restingHeartRate: Double
        let hrvRmssd: Double
        let spo2Percentage: Double?
        let skinTempCelsius: Double?

        enum CodingKeys: String, CodingKey {
            case userCalibrating = "user_calibrating"
            case recoveryScore = "recovery_score"
            case restingHeartRate = "resting_heart_rate"
            case hrvRmssd = "hrv_rmssd_milli"
            case spo2Percentage = "spo2_percentage"
            case skinTempCelsius = "skin_temp_celsius"
        }
    }
}

struct WhoopCycle: Codable {
    let id: Int
    let userId: Int
    let createdAt: String
    let updatedAt: String
    let start: String
    let end: String?
    let score: CycleScore?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case start
        case end
        case score
    }

    struct CycleScore: Codable {
        let strain: Double
        let kilojoule: Double
        let averageHeartRate: Int
        let maxHeartRate: Int

        enum CodingKeys: String, CodingKey {
            case strain
            case kilojoule
            case averageHeartRate = "average_heart_rate"
            case maxHeartRate = "max_heart_rate"
        }
    }
}

struct WhoopSleep: Codable {
    let id: Int
    let userId: Int
    let createdAt: String
    let start: String
    let end: String
    let score: SleepScore?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case createdAt = "created_at"
        case start
        case end
        case score
    }

    struct SleepScore: Codable {
        let stageSummary: StageSummary
        let sleepNeeded: SleepNeeded
        let respiratoryRate: Double?
        let sleepPerformancePercentage: Double?
        let sleepConsistencyPercentage: Double?
        let sleepEfficiencyPercentage: Double?

        enum CodingKeys: String, CodingKey {
            case stageSummary = "stage_summary"
            case sleepNeeded = "sleep_needed"
            case respiratoryRate = "respiratory_rate"
            case sleepPerformancePercentage = "sleep_performance_percentage"
            case sleepConsistencyPercentage = "sleep_consistency_percentage"
            case sleepEfficiencyPercentage = "sleep_efficiency_percentage"
        }

        struct StageSummary: Codable {
            let totalInBedTimeMilli: Int
            let totalAwakeTimeMilli: Int
            let totalNoDataTimeMilli: Int
            let totalLightSleepTimeMilli: Int
            let totalSlowWaveSleepTimeMilli: Int
            let totalRemSleepTimeMilli: Int
            let sleepCycleCount: Int
            let disturbanceCount: Int

            enum CodingKeys: String, CodingKey {
                case totalInBedTimeMilli = "total_in_bed_time_milli"
                case totalAwakeTimeMilli = "total_awake_time_milli"
                case totalNoDataTimeMilli = "total_no_data_time_milli"
                case totalLightSleepTimeMilli = "total_light_sleep_time_milli"
                case totalSlowWaveSleepTimeMilli = "total_slow_wave_sleep_time_milli"
                case totalRemSleepTimeMilli = "total_rem_sleep_time_milli"
                case sleepCycleCount = "sleep_cycle_count"
                case disturbanceCount = "disturbance_count"
            }
        }

        struct SleepNeeded: Codable {
            let baselineMilli: Int
            let needFromSleepDebtMilli: Int
            let needFromRecentStrainMilli: Int
            let needFromRecentNapMilli: Int

            enum CodingKeys: String, CodingKey {
                case baselineMilli = "baseline_milli"
                case needFromSleepDebtMilli = "need_from_sleep_debt_milli"
                case needFromRecentStrainMilli = "need_from_recent_strain_milli"
                case needFromRecentNapMilli = "need_from_recent_nap_milli"
            }
        }
    }
}

struct WhoopWorkout: Codable {
    let id: Int
    let userId: Int
    let createdAt: String
    let start: String
    let end: String
    let sportId: Int
    let score: WorkoutScore?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case createdAt = "created_at"
        case start
        case end
        case sportId = "sport_id"
        case score
    }

    struct WorkoutScore: Codable {
        let strain: Double
        let averageHeartRate: Int
        let maxHeartRate: Int
        let kilojoule: Double
        let percentRecorded: Double
        let zoneDuration: ZoneDuration?

        enum CodingKeys: String, CodingKey {
            case strain
            case averageHeartRate = "average_heart_rate"
            case maxHeartRate = "max_heart_rate"
            case kilojoule
            case percentRecorded = "percent_recorded"
            case zoneDuration = "zone_duration"
        }

        struct ZoneDuration: Codable {
            let zoneZeroMilli: Int?
            let zoneOneMilli: Int?
            let zoneTwoMilli: Int?
            let zoneThreeMilli: Int?
            let zoneFourMilli: Int?
            let zoneFiveMilli: Int?

            enum CodingKeys: String, CodingKey {
                case zoneZeroMilli = "zone_zero_milli"
                case zoneOneMilli = "zone_one_milli"
                case zoneTwoMilli = "zone_two_milli"
                case zoneThreeMilli = "zone_three_milli"
                case zoneFourMilli = "zone_four_milli"
                case zoneFiveMilli = "zone_five_milli"
            }
        }
    }
}

struct WhoopPaginatedResponse<T: Codable>: Codable {
    let records: [T]
    let nextToken: String?

    enum CodingKeys: String, CodingKey {
        case records
        case nextToken = "next_token"
    }
}

// MARK: - Whoop Service

@MainActor
class WhoopService: ObservableObject {
    // MARK: - Configuration (from AppConfig)
    private let clientId = AppConfig.whoopClientId
    private let clientSecret = AppConfig.whoopClientSecret
    private let redirectUri = AppConfig.whoopRedirectUri
    private let authURL = AppConfig.whoopAuthURL
    private let tokenURL = AppConfig.whoopTokenURL
    private let apiBaseURL = AppConfig.whoopAPIBaseURL
    private let scopes = AppConfig.whoopScopes

    // MARK: - Published State
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var error: String?
    @Published var currentUser: WhoopUser?
    @Published var todayRecovery: WhoopRecovery?
    @Published var todayCycle: WhoopCycle?
    @Published var recentWorkouts: [WhoopWorkout] = []
    @Published var lastSleep: WhoopSleep?

    // MARK: - Token Storage
    private var accessToken: String? {
        get { KeychainHelper.get(key: "whoop_access_token") }
        set {
            if let value = newValue {
                KeychainHelper.save(key: "whoop_access_token", value: value)
            } else {
                KeychainHelper.delete(key: "whoop_access_token")
            }
        }
    }

    private var refreshToken: String? {
        get { KeychainHelper.get(key: "whoop_refresh_token") }
        set {
            if let value = newValue {
                KeychainHelper.save(key: "whoop_refresh_token", value: value)
            } else {
                KeychainHelper.delete(key: "whoop_refresh_token")
            }
        }
    }

    init() {
        // Check if we have a valid token
        isAuthenticated = accessToken != nil
    }

    // MARK: - OAuth Flow

    func getAuthorizationURL() -> URL? {
        var components = URLComponents(string: authURL)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectUri),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
            URLQueryItem(name: "state", value: UUID().uuidString)
        ]
        return components?.url
    }

    func handleOAuthCallback(url: URL) async {
        print("🟡 [Whoop] handleOAuthCallback llamado con URL: \(url)")

        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            print("🔴 [Whoop] No se pudo parsear la URL")
            self.error = "No se pudo parsear la URL"
            return
        }

        print("🟡 [Whoop] Query items: \(components.queryItems ?? [])")

        guard let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
            print("🔴 [Whoop] No authorization code en la URL")
            self.error = "No authorization code received"
            return
        }

        print("🟢 [Whoop] Code recibido: \(code.prefix(20))...")
        await exchangeCodeForToken(code: code)
    }

    private func exchangeCodeForToken(code: String) async {
        print("🟡 [Whoop] Intercambiando code por token...")
        isLoading = true
        error = nil

        var request = URLRequest(url: URL(string: tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "grant_type": "authorization_code",
            "code": code,
            "client_id": clientId,
            "client_secret": clientSecret,
            "redirect_uri": redirectUri
        ]

        print("🟡 [Whoop] Token URL: \(tokenURL)")
        print("🟡 [Whoop] Redirect URI: \(redirectUri)")

        request.httpBody = body
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                print("🔴 [Whoop] Response no es HTTP")
                throw WhoopError.authenticationFailed
            }

            print("🟡 [Whoop] Status code: \(httpResponse.statusCode)")

            if httpResponse.statusCode != 200 {
                let errorBody = String(data: data, encoding: .utf8) ?? "No body"
                print("🔴 [Whoop] Error response: \(errorBody)")
                throw WhoopError.authenticationFailed
            }

            let tokenResponse = try JSONDecoder().decode(WhoopTokenResponse.self, from: data)
            print("🟢 [Whoop] Token recibido correctamente!")

            self.accessToken = tokenResponse.accessToken
            self.refreshToken = tokenResponse.refreshToken
            self.isAuthenticated = true
            self.isLoading = false

            print("🟢 [Whoop] Autenticación exitosa, cargando datos...")
            await fetchAllData()

        } catch {
            print("🔴 [Whoop] Error: \(error.localizedDescription)")
            self.error = error.localizedDescription
            self.isLoading = false
        }
    }

    func refreshAccessToken() async -> Bool {
        guard let refresh = refreshToken else { return false }

        var request = URLRequest(url: URL(string: tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "grant_type": "refresh_token",
            "refresh_token": refresh,
            "client_id": clientId,
            "client_secret": clientSecret
        ]

        request.httpBody = body
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return false
            }

            let tokenResponse = try JSONDecoder().decode(WhoopTokenResponse.self, from: data)
            self.accessToken = tokenResponse.accessToken
            self.refreshToken = tokenResponse.refreshToken
            return true
        } catch {
            return false
        }
    }

    func logout() {
        accessToken = nil
        refreshToken = nil
        isAuthenticated = false
        currentUser = nil
        todayRecovery = nil
        todayCycle = nil
        recentWorkouts = []
        lastSleep = nil
    }

    // MARK: - API Calls

    private func makeAuthenticatedRequest<T: Codable>(endpoint: String, type: T.Type) async throws -> T {
        guard let token = accessToken else {
            throw WhoopError.notAuthenticated
        }

        var request = URLRequest(url: URL(string: "\(apiBaseURL)\(endpoint)")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw WhoopError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            // Token expired, try to refresh
            if await refreshAccessToken() {
                return try await makeAuthenticatedRequest(endpoint: endpoint, type: type)
            } else {
                throw WhoopError.notAuthenticated
            }
        }

        guard httpResponse.statusCode == 200 else {
            throw WhoopError.apiError(statusCode: httpResponse.statusCode)
        }

        return try JSONDecoder().decode(type, from: data)
    }

    func fetchAllData() async {
        isLoading = true
        error = nil

        do {
            // Fetch user profile
            currentUser = try await makeAuthenticatedRequest(
                endpoint: "/user/profile/basic",
                type: WhoopUser.self
            )

            // Fetch recovery (most recent)
            let recoveryResponse = try await makeAuthenticatedRequest(
                endpoint: "/recovery?limit=1",
                type: WhoopPaginatedResponse<WhoopRecovery>.self
            )
            todayRecovery = recoveryResponse.records.first

            // Fetch current cycle
            let cycleResponse = try await makeAuthenticatedRequest(
                endpoint: "/cycle?limit=1",
                type: WhoopPaginatedResponse<WhoopCycle>.self
            )
            todayCycle = cycleResponse.records.first

            // Fetch recent workouts
            let workoutResponse = try await makeAuthenticatedRequest(
                endpoint: "/activity/workout?limit=5",
                type: WhoopPaginatedResponse<WhoopWorkout>.self
            )
            recentWorkouts = workoutResponse.records

            // Fetch last sleep
            let sleepResponse = try await makeAuthenticatedRequest(
                endpoint: "/activity/sleep?limit=1",
                type: WhoopPaginatedResponse<WhoopSleep>.self
            )
            lastSleep = sleepResponse.records.first

            isLoading = false
        } catch {
            self.error = error.localizedDescription
            isLoading = false
        }
    }

    // MARK: - Computed Properties for UI

    var recoveryPercentage: Double {
        todayRecovery?.score.recoveryScore ?? 0
    }

    var strainScore: Double {
        todayCycle?.score?.strain ?? 0
    }

    var hrvValue: Double {
        todayRecovery?.score.hrvRmssd ?? 0
    }

    var restingHeartRate: Double {
        todayRecovery?.score.restingHeartRate ?? 0
    }

    var kilojoulesSpent: Double {
        todayCycle?.score?.kilojoule ?? 0
    }

    var caloriesSpent: Double {
        kilojoulesSpent / 4.184
    }

    var sleepHours: Double {
        guard let sleep = lastSleep?.score?.stageSummary else { return 0 }
        let totalMillis = sleep.totalInBedTimeMilli - sleep.totalAwakeTimeMilli
        return Double(totalMillis) / 1000 / 60 / 60
    }

    var sleepPerformance: Double {
        lastSleep?.score?.sleepPerformancePercentage ?? 0
    }
}

// MARK: - Errors

enum WhoopError: LocalizedError {
    case notAuthenticated
    case authenticationFailed
    case invalidResponse
    case apiError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated. Please log in."
        case .authenticationFailed:
            return "Authentication failed. Please try again."
        case .invalidResponse:
            return "Invalid response from server."
        case .apiError(let statusCode):
            return "API error with status code: \(statusCode)"
        }
    }
}

// MARK: - Keychain Helper

class KeychainHelper {
    static func save(key: String, value: String) {
        let data = value.data(using: .utf8)!

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func get(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }

        return value
    }

    static func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}
