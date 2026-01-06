import Foundation
import SwiftData
import BackgroundTasks

// MARK: - Whoop Sync Service

@MainActor
class WhoopSyncService: ObservableObject {
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var weeklyAnalytics: WhoopWeeklyAnalytics?

    private var modelContext: ModelContext?
    private weak var whoopService: WhoopService?

    // Background task identifier
    static let backgroundTaskIdentifier = "com.ducode.app.whoop.sync"

    init() {}

    func configure(modelContext: ModelContext, whoopService: WhoopService) {
        self.modelContext = modelContext
        self.whoopService = whoopService
        loadCachedAnalytics()
    }

    // MARK: - Main Sync Function

    func syncHistoricalData(days: Int = 7) async {
        guard let whoopService = whoopService, whoopService.isAuthenticated else {
            print("🔴 [Sync] No autenticado en Whoop o servicio no configurado")
            return
        }

        guard !isSyncing else {
            print("🟡 [Sync] Ya hay una sincronización en curso")
            return
        }

        print("🔄 [Sync] ========== INICIANDO SYNC HISTÓRICO ==========")
        print("🔄 [Sync] Días a sincronizar: \(days)")
        isSyncing = true

        let calendar = Calendar.current
        let endDate = Date()
        let startDate = calendar.date(byAdding: .day, value: -days, to: endDate)!

        do {
            // Fetch all data in parallel
            async let recoveries = fetchRecoveries(from: startDate, to: endDate)
            async let cycles = fetchCycles(from: startDate, to: endDate)
            async let sleeps = fetchSleeps(from: startDate, to: endDate)
            async let workouts = fetchWorkouts(from: startDate, to: endDate)

            let (recoveriesData, cyclesData, sleepsData, workoutsData) = try await (recoveries, cycles, sleeps, workouts)

            print("🟢 [Sync] Datos obtenidos:")
            print("   - Recoveries: \(recoveriesData.count)")
            print("   - Cycles: \(cyclesData.count)")
            print("   - Sleeps: \(sleepsData.count)")
            print("   - Workouts: \(workoutsData.count)")

            // Process and save snapshots
            await processAndSaveSnapshots(
                recoveries: recoveriesData,
                cycles: cyclesData,
                sleeps: sleepsData,
                workouts: workoutsData,
                days: days
            )

            lastSyncDate = Date()
            loadCachedAnalytics()

            print("✅ [Sync] Sincronización completada")
            print("🔄 [Sync] ==========================================")

        } catch {
            print("🔴 [Sync] Error: \(error.localizedDescription)")
        }

        isSyncing = false
    }

    // MARK: - Fetch Functions

    private func fetchRecoveries(from start: Date, to end: Date) async throws -> [WhoopRecovery] {
        let startStr = ISO8601DateFormatter().string(from: start)
        let endStr = ISO8601DateFormatter().string(from: end)

        return try await fetchPaginated(
            endpoint: "/recovery?start=\(startStr)&end=\(endStr)&limit=25",
            type: WhoopRecovery.self
        )
    }

    private func fetchCycles(from start: Date, to end: Date) async throws -> [WhoopCycle] {
        let startStr = ISO8601DateFormatter().string(from: start)
        let endStr = ISO8601DateFormatter().string(from: end)

        return try await fetchPaginated(
            endpoint: "/cycle?start=\(startStr)&end=\(endStr)&limit=25",
            type: WhoopCycle.self
        )
    }

    private func fetchSleeps(from start: Date, to end: Date) async throws -> [WhoopSleep] {
        let startStr = ISO8601DateFormatter().string(from: start)
        let endStr = ISO8601DateFormatter().string(from: end)

        return try await fetchPaginated(
            endpoint: "/activity/sleep?start=\(startStr)&end=\(endStr)&limit=25",
            type: WhoopSleep.self
        )
    }

    private func fetchWorkouts(from start: Date, to end: Date) async throws -> [WhoopWorkout] {
        let startStr = ISO8601DateFormatter().string(from: start)
        let endStr = ISO8601DateFormatter().string(from: end)

        return try await fetchPaginated(
            endpoint: "/activity/workout?start=\(startStr)&end=\(endStr)&limit=25",
            type: WhoopWorkout.self
        )
    }

    private func fetchPaginated<T: Codable>(endpoint: String, type: T.Type) async throws -> [T] {
        var allRecords: [T] = []
        var currentEndpoint = endpoint
        var pageCount = 0

        while true {
            pageCount += 1
            let response: WhoopPaginatedResponse<T> = try await makeAuthenticatedRequest(
                endpoint: currentEndpoint,
                type: WhoopPaginatedResponse<T>.self
            )

            allRecords.append(contentsOf: response.records)

            guard let nextToken = response.nextToken else { break }
            guard pageCount < 10 else { break } // Safety limit

            // Add nextToken to endpoint
            if currentEndpoint.contains("?") {
                currentEndpoint = "\(endpoint)&nextToken=\(nextToken)"
            } else {
                currentEndpoint = "\(endpoint)?nextToken=\(nextToken)"
            }
        }

        return allRecords
    }

    private func makeAuthenticatedRequest<T: Codable>(endpoint: String, type: T.Type) async throws -> T {
        guard let token = KeychainHelper.get(key: "whoop_access_token") else {
            throw WhoopError.notAuthenticated
        }

        let baseURL = AppConfig.whoopAPIBaseURL
        let url = URL(string: "\(baseURL)\(endpoint)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw WhoopError.apiError(statusCode: (response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        return try JSONDecoder().decode(type, from: data)
    }

    // MARK: - Process & Save

    private func processAndSaveSnapshots(
        recoveries: [WhoopRecovery],
        cycles: [WhoopCycle],
        sleeps: [WhoopSleep],
        workouts: [WhoopWorkout],
        days: Int
    ) async {
        guard let context = modelContext else {
            print("🔴 [Sync] No hay ModelContext configurado")
            return
        }

        // Usar calendario UTC para todo el procesamiento
        var calendar = Calendar.current
        calendar.timeZone = TimeZone(identifier: "UTC")!

        print("🔵 [Sync] Procesando snapshots para \(days) días...")

        // Debug: mostrar fechas de los datos recibidos
        if let firstRecovery = recoveries.first {
            print("🔍 [Debug] Primera recovery createdAt: \(firstRecovery.createdAt)")
            print("🔍 [Debug] Parseada: \(parseWhoopDate(firstRecovery.createdAt) ?? Date.distantPast)")
        }
        if let firstCycle = cycles.first {
            print("🔍 [Debug] Primer cycle start: \(firstCycle.start)")
            print("🔍 [Debug] Parseada: \(parseWhoopDate(firstCycle.start) ?? Date.distantPast)")
        }
        if let firstWorkout = workouts.first {
            print("🔍 [Debug] Primer workout start: \(firstWorkout.start)")
            print("🔍 [Debug] Parseada: \(parseWhoopDate(firstWorkout.start) ?? Date.distantPast)")
        }

        // Limpiar snapshots duplicados primero
        let allExisting = (try? context.fetch(FetchDescriptor<WhoopDailySnapshot>())) ?? []
        var seenDates: Set<String> = []
        let dateKey: (Date) -> String = { date in
            let components = calendar.dateComponents([.year, .month, .day], from: date)
            return "\(components.year!)-\(components.month!)-\(components.day!)"
        }

        for snapshot in allExisting {
            let key = dateKey(snapshot.date)
            if seenDates.contains(key) {
                context.delete(snapshot)
                print("🗑️ [Sync] Eliminando snapshot duplicado: \(key)")
            } else {
                seenDates.insert(key)
            }
        }

        // Create snapshots for each day
        for dayOffset in 0..<days {
            guard let targetDate = calendar.date(byAdding: .day, value: -dayOffset, to: Date()) else { continue }
            let dayStart = calendar.startOfDay(for: targetDate)
            let dayKey = dateKey(dayStart)
            print("🔵 [Sync] Procesando día: \(dayKey)")

            // Check if snapshot exists by comparing date components
            let existingSnapshots = (try? context.fetch(FetchDescriptor<WhoopDailySnapshot>())) ?? []
            let existing = existingSnapshots.first { dateKey($0.date) == dayKey }

            var snapshot: WhoopDailySnapshot
            if let existing = existing {
                snapshot = existing
            } else {
                snapshot = WhoopDailySnapshot(date: dayStart)
                context.insert(snapshot)
            }

            // Find matching recovery
            if let recovery = recoveries.first(where: { isSameDay(parseWhoopDate($0.createdAt), as: dayStart) }) {
                snapshot.recoveryScore = recovery.score?.recoveryScore
                snapshot.hrvRmssd = recovery.score?.hrvRmssd
                snapshot.restingHeartRate = recovery.score?.restingHeartRate
                snapshot.spo2Percentage = recovery.score?.spo2Percentage
                snapshot.skinTempCelsius = recovery.score?.skinTempCelsius
            }

            // Find matching cycle
            if let cycle = cycles.first(where: { isSameDay(parseWhoopDate($0.start), as: dayStart) }) {
                snapshot.strain = cycle.score?.strain
                snapshot.kilojoules = cycle.score?.kilojoule
                snapshot.averageHeartRate = cycle.score?.averageHeartRate
                snapshot.maxHeartRate = cycle.score?.maxHeartRate
            }

            // Find matching sleep (usar 'end' porque el sleep se asigna al día que despiertas)
            if let sleep = sleeps.first(where: { isSameDay(parseWhoopDate($0.end), as: dayStart) }) {
                if let score = sleep.score {
                    snapshot.sleepDurationMs = score.stageSummary.totalInBedTimeMilli - score.stageSummary.totalAwakeTimeMilli
                    snapshot.sleepPerformance = score.sleepPerformancePercentage
                    snapshot.sleepEfficiency = score.sleepEfficiencyPercentage
                    snapshot.sleepConsistency = score.sleepConsistencyPercentage
                    snapshot.remSleepMs = score.stageSummary.totalRemSleepTimeMilli
                    snapshot.deepSleepMs = score.stageSummary.totalSlowWaveSleepTimeMilli
                    snapshot.lightSleepMs = score.stageSummary.totalLightSleepTimeMilli
                    snapshot.awakeMs = score.stageSummary.totalAwakeTimeMilli
                    // Guardar deuda de sueño desde WHOOP API
                    snapshot.sleepDebtMilli = score.sleepNeeded.needFromSleepDebtMilli
                }
            }

            // Find matching workouts
            let dayWorkouts = workouts.filter { isSameDay(parseWhoopDate($0.start), as: dayStart) }
            if !dayWorkouts.isEmpty {
                let summaries = dayWorkouts.map { workout -> WorkoutSummary in
                    WorkoutSummary(
                        id: workout.id,
                        sportId: workout.sportId,
                        sportName: workout.sportName,
                        start: parseWhoopDate(workout.start) ?? Date(),
                        end: parseWhoopDate(workout.end) ?? Date(),
                        strain: workout.score?.strain,
                        kilojoules: workout.score?.kilojoule,
                        averageHeartRate: workout.score?.averageHeartRate,
                        maxHeartRate: workout.score?.maxHeartRate,
                        distanceMeters: workout.score?.distanceMeter
                    )
                }
                snapshot.setWorkouts(summaries)
            }

            snapshot.syncedAt = Date()

            // Log del snapshot
            print("   📊 Recovery: \(snapshot.recoveryScore ?? -1), Strain: \(snapshot.strain ?? -1), Sleep: \(snapshot.sleepHours)h, Workouts: \(snapshot.workouts.count)")
        }

        // Save
        do {
            try context.save()
            print("🟢 [Sync] Snapshots guardados en SwiftData")

            // Verificar que se guardaron
            let allSnapshots = try? context.fetch(FetchDescriptor<WhoopDailySnapshot>())
            print("🟢 [Sync] Total snapshots en DB: \(allSnapshots?.count ?? 0)")
        } catch {
            print("🔴 [Sync] Error guardando: \(error)")
        }
    }

    private func isSameDay(_ date1: Date?, as date2: Date) -> Bool {
        guard let date1 = date1 else { return false }
        // Usar calendario UTC para comparar, ya que Whoop usa UTC
        var calendar = Calendar.current
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar.isDate(date1, inSameDayAs: date2)
    }

    // Parser de fechas más robusto para el formato de Whoop
    private func parseWhoopDate(_ dateString: String) -> Date? {
        // Formato: "2022-04-24T11:25:44.774Z"
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        if let date = formatter.date(from: dateString) {
            return date
        }

        // Fallback sin fracciones de segundo
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: dateString)
    }

    // MARK: - Load Analytics

    func loadCachedAnalytics() {
        guard let context = modelContext else { return }

        let calendar = Calendar.current
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date())!

        let descriptor = FetchDescriptor<WhoopDailySnapshot>(
            predicate: #Predicate { $0.date >= weekAgo },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )

        if let snapshots = try? context.fetch(descriptor) {
            weeklyAnalytics = WhoopWeeklyAnalytics(snapshots: snapshots)
            print("🟢 [Sync] Analytics cargados: \(snapshots.count) días")
        }
    }

    // MARK: - Background Tasks
    // TODO: Background refresh requiere arquitectura más compleja
    // Por ahora el sync se ejecuta al abrir la app

    static func registerBackgroundTasks() {
        // Placeholder - background tasks deshabilitados temporalmente
        print("🟡 [Background] Background tasks deshabilitados (sync al abrir app)")
    }

    static func scheduleBackgroundSync() {
        // Placeholder - background tasks deshabilitados temporalmente
        print("🟡 [Background] Background sync no programado")
    }
}

// MARK: - App Lifecycle Integration

extension WhoopSyncService {
    func onAppLaunch() async {
        print("🚀 [Sync] App iniciada - verificando sync...")

        // Check last sync
        let shouldSync: Bool
        if let lastSync = lastSyncDate {
            let hoursSinceSync = Date().timeIntervalSince(lastSync) / 3600
            shouldSync = hoursSinceSync > 4 // Sync if more than 4 hours
            print("🔄 [Sync] Último sync hace \(String(format: "%.1f", hoursSinceSync))h")
        } else {
            shouldSync = true
            print("🔄 [Sync] Primera sincronización")
        }

        if shouldSync {
            await syncHistoricalData()
        } else {
            print("🟢 [Sync] Datos actualizados, no es necesario sync")
        }
    }
}
