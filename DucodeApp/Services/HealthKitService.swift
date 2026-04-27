import Foundation
import HealthKit

// MARK: - Snapshot used by AI / UI

struct HealthSummary {
    // Body composition
    var weightKg: Double?
    var heightCm: Double?
    var bodyFatPercent: Double?
    var leanMassKg: Double?
    var bmi: Double?

    // Today's activity
    var stepsToday: Int?
    var activeKcalToday: Double?
    var basalKcalToday: Double?
    var distanceKmToday: Double?
    var exerciseMinutesToday: Int?
    var standHoursToday: Int?
    var flightsClimbedToday: Int?

    // Vitals (latest)
    var restingHeartRate: Double?
    var hrvMs: Double?
    var spo2Percent: Double?
    var respiratoryRate: Double?
    var vo2Max: Double?

    // Sleep last night
    var sleepHoursLastNight: Double?
    var sleepEfficiency: Double?

    // Nutrition logged elsewhere today (cross-check)
    var loggedKcalToday: Double?
    var loggedProteinToday: Double?
    var loggedCarbsToday: Double?
    var loggedFatToday: Double?
    var waterMlToday: Double?

    // Recent workouts (last 7 days, summary)
    var workoutsLast7DaysCount: Int = 0
    var workoutsLast7DaysKcal: Double = 0
    var topWorkoutTypes: [String] = []

    // Mindfulness
    var mindfulMinutesToday: Int?

    var hasAnyData: Bool {
        weightKg != nil || stepsToday != nil || sleepHoursLastNight != nil
            || activeKcalToday != nil || workoutsLast7DaysCount > 0
    }

    func generatePromptContext() -> String {
        var lines: [String] = []

        if let w = weightKg {
            var line = "Peso actual: \(String(format: "%.1f", w))kg"
            if let bf = bodyFatPercent { line += ", grasa \(String(format: "%.1f", bf))%" }
            if let lm = leanMassKg { line += ", masa magra \(String(format: "%.1f", lm))kg" }
            lines.append(line)
        }

        var activity: [String] = []
        if let s = stepsToday { activity.append("\(s) pasos") }
        if let k = activeKcalToday { activity.append("\(Int(k)) kcal activas") }
        if let d = distanceKmToday { activity.append("\(String(format: "%.1f", d))km") }
        if let e = exerciseMinutesToday { activity.append("\(e) min ejercicio") }
        if !activity.isEmpty { lines.append("Hoy: \(activity.joined(separator: ", "))") }

        var vitals: [String] = []
        if let rhr = restingHeartRate { vitals.append("RHR \(Int(rhr))bpm") }
        if let hrv = hrvMs { vitals.append("HRV \(Int(hrv))ms") }
        if let v = vo2Max { vitals.append("VO2max \(String(format: "%.1f", v))") }
        if !vitals.isEmpty { lines.append("Vitales: \(vitals.joined(separator: ", "))") }

        if let h = sleepHoursLastNight {
            var sleep = "Sueño anoche: \(String(format: "%.1f", h))h"
            if let eff = sleepEfficiency { sleep += " (\(Int(eff))% eficiencia)" }
            lines.append(sleep)
        }

        if workoutsLast7DaysCount > 0 {
            var w = "Workouts 7 días: \(workoutsLast7DaysCount) sesiones, \(Int(workoutsLast7DaysKcal)) kcal"
            if !topWorkoutTypes.isEmpty {
                w += " (\(topWorkoutTypes.prefix(3).joined(separator: ", ")))"
            }
            lines.append(w)
        }

        if let kcal = loggedKcalToday, kcal > 0 {
            var n = "Ya consumido hoy: \(Int(kcal)) kcal"
            if let p = loggedProteinToday { n += ", P\(Int(p))g" }
            if let c = loggedCarbsToday { n += ", C\(Int(c))g" }
            if let f = loggedFatToday { n += ", G\(Int(f))g" }
            lines.append(n)
        }

        if let water = waterMlToday, water > 0 {
            lines.append("Agua hoy: \(Int(water))ml")
        }

        if lines.isEmpty { return "Sin datos de Apple Health" }
        return "DATOS DE APPLE HEALTH:\n" + lines.map { "- \($0)" }.joined(separator: "\n")
    }
}

// MARK: - Service

@MainActor
final class HealthKitService: ObservableObject {
    private let store = HKHealthStore()

    @Published var isAvailable: Bool = HKHealthStore.isHealthDataAvailable()
    @Published var hasRequestedAuthorization: Bool {
        didSet { UserDefaults.standard.set(hasRequestedAuthorization, forKey: Self.authKey) }
    }
    @Published var summary = HealthSummary()
    @Published var isLoading: Bool = false
    @Published var error: String?

    private static let authKey = "healthKitHasRequestedAuthorization"

    init() {
        self.hasRequestedAuthorization = UserDefaults.standard.bool(forKey: Self.authKey)
    }

    // Read types — pedimos todo lo útil
    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = []

        // Body composition
        types.insert(HKQuantityType(.bodyMass))
        types.insert(HKQuantityType(.bodyMassIndex))
        types.insert(HKQuantityType(.bodyFatPercentage))
        types.insert(HKQuantityType(.leanBodyMass))
        types.insert(HKQuantityType(.height))

        // Activity
        types.insert(HKQuantityType(.stepCount))
        types.insert(HKQuantityType(.distanceWalkingRunning))
        types.insert(HKQuantityType(.activeEnergyBurned))
        types.insert(HKQuantityType(.basalEnergyBurned))
        types.insert(HKQuantityType(.flightsClimbed))
        types.insert(HKQuantityType(.appleExerciseTime))
        types.insert(HKQuantityType(.appleStandTime))
        types.insert(HKQuantityType(.vo2Max))

        // Vitals
        types.insert(HKQuantityType(.heartRate))
        types.insert(HKQuantityType(.restingHeartRate))
        types.insert(HKQuantityType(.heartRateVariabilitySDNN))
        types.insert(HKQuantityType(.oxygenSaturation))
        types.insert(HKQuantityType(.respiratoryRate))

        // Nutrition
        types.insert(HKQuantityType(.dietaryEnergyConsumed))
        types.insert(HKQuantityType(.dietaryProtein))
        types.insert(HKQuantityType(.dietaryCarbohydrates))
        types.insert(HKQuantityType(.dietaryFatTotal))
        types.insert(HKQuantityType(.dietaryWater))

        // Sleep & workouts
        types.insert(HKCategoryType(.sleepAnalysis))
        types.insert(HKCategoryType(.mindfulSession))
        types.insert(HKObjectType.workoutType())

        return types
    }

    // MARK: - Authorization

    func requestAuthorization() async -> Bool {
        guard isAvailable else {
            print("🟡 [Health] HealthKit no disponible en este dispositivo")
            return false
        }
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            hasRequestedAuthorization = true
            print("🟢 [Health] Autorización solicitada")
            return true
        } catch {
            self.error = error.localizedDescription
            print("🔴 [Health] Error solicitando auth: \(error)")
            return false
        }
    }

    // MARK: - Refresh all

    func refreshAll() async {
        guard isAvailable else { return }
        isLoading = true
        defer { isLoading = false }

        var snapshot = HealthSummary()

        async let weight = latestQuantity(.bodyMass, unit: .gramUnit(with: .kilo))
        async let height = latestQuantity(.height, unit: .meterUnit(with: .centi))
        async let bodyFat = latestQuantity(.bodyFatPercentage, unit: .percent())
        async let leanMass = latestQuantity(.leanBodyMass, unit: .gramUnit(with: .kilo))
        async let bmi = latestQuantity(.bodyMassIndex, unit: .count())

        async let steps = sumToday(.stepCount, unit: .count())
        async let activeKcal = sumToday(.activeEnergyBurned, unit: .kilocalorie())
        async let basalKcal = sumToday(.basalEnergyBurned, unit: .kilocalorie())
        async let distM = sumToday(.distanceWalkingRunning, unit: .meter())
        async let exMin = sumToday(.appleExerciseTime, unit: .minute())
        async let standH = sumToday(.appleStandTime, unit: .hour())
        async let flights = sumToday(.flightsClimbed, unit: .count())

        async let rhr = latestQuantity(.restingHeartRate, unit: HKUnit(from: "count/min"))
        async let hrv = latestQuantity(.heartRateVariabilitySDNN, unit: .secondUnit(with: .milli))
        async let spo2 = latestQuantity(.oxygenSaturation, unit: .percent())
        async let resp = latestQuantity(.respiratoryRate, unit: HKUnit(from: "count/min"))
        async let vo2 = latestQuantity(.vo2Max, unit: HKUnit(from: "ml/kg*min"))

        async let dietKcal = sumToday(.dietaryEnergyConsumed, unit: .kilocalorie())
        async let dietP = sumToday(.dietaryProtein, unit: .gram())
        async let dietC = sumToday(.dietaryCarbohydrates, unit: .gram())
        async let dietF = sumToday(.dietaryFatTotal, unit: .gram())
        async let water = sumToday(.dietaryWater, unit: .literUnit(with: .milli))

        async let sleep = sleepLastNight()
        async let workouts = workoutsLast(days: 7)
        async let mindful = mindfulMinutesToday()

        snapshot.weightKg = await weight
        snapshot.heightCm = await height
        snapshot.bodyFatPercent = (await bodyFat).map { $0 * 100 }
        snapshot.leanMassKg = await leanMass
        snapshot.bmi = await bmi

        snapshot.stepsToday = (await steps).map { Int($0) }
        snapshot.activeKcalToday = await activeKcal
        snapshot.basalKcalToday = await basalKcal
        snapshot.distanceKmToday = (await distM).map { $0 / 1000.0 }
        snapshot.exerciseMinutesToday = (await exMin).map { Int($0) }
        snapshot.standHoursToday = (await standH).map { Int($0) }
        snapshot.flightsClimbedToday = (await flights).map { Int($0) }

        snapshot.restingHeartRate = await rhr
        snapshot.hrvMs = await hrv
        snapshot.spo2Percent = (await spo2).map { $0 * 100 }
        snapshot.respiratoryRate = await resp
        snapshot.vo2Max = await vo2

        snapshot.loggedKcalToday = await dietKcal
        snapshot.loggedProteinToday = await dietP
        snapshot.loggedCarbsToday = await dietC
        snapshot.loggedFatToday = await dietF
        snapshot.waterMlToday = await water

        let s = await sleep
        snapshot.sleepHoursLastNight = s?.hours
        snapshot.sleepEfficiency = s?.efficiency

        let w = await workouts
        snapshot.workoutsLast7DaysCount = w.count
        snapshot.workoutsLast7DaysKcal = w.totalKcal
        snapshot.topWorkoutTypes = w.topTypes

        snapshot.mindfulMinutesToday = await mindful

        self.summary = snapshot
        print("🟢 [Health] Refresh completo. Datos: \(snapshot.hasAnyData ? "sí" : "no")")
    }

    // MARK: - Generic helpers

    private func latestQuantity(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        let type = HKQuantityType(id)
        return await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: sample.quantity.doubleValue(for: unit))
            }
            store.execute(query)
        }
    }

    private func sumToday(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        let type = HKQuantityType(id)
        let start = Calendar.current.startOfDay(for: Date())
        let end = Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, stats, _ in
                let value = stats?.sumQuantity()?.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }

    // MARK: - Sleep

    private struct SleepResult {
        let hours: Double
        let efficiency: Double
    }

    private func sleepLastNight() async -> SleepResult? {
        let type = HKCategoryType(.sleepAnalysis)
        // Buscar última sesión de sueño en las últimas 24 horas
        let now = Date()
        let dayAgo = now.addingTimeInterval(-24 * 3600)
        let predicate = HKQuery.predicateForSamples(withStart: dayAgo, end: now)

        return await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: 100, sortDescriptors: [sort]) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample], !samples.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }
                var asleepSeconds: Double = 0
                var inBedSeconds: Double = 0
                for sample in samples {
                    let duration = sample.endDate.timeIntervalSince(sample.startDate)
                    switch sample.value {
                    case HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                         HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                         HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                         HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue:
                        asleepSeconds += duration
                        inBedSeconds += duration
                    case HKCategoryValueSleepAnalysis.inBed.rawValue:
                        inBedSeconds += duration
                    case HKCategoryValueSleepAnalysis.awake.rawValue:
                        inBedSeconds += duration
                    default: break
                    }
                }
                guard asleepSeconds > 0 else {
                    continuation.resume(returning: nil)
                    return
                }
                let hours = asleepSeconds / 3600
                let efficiency = inBedSeconds > 0 ? (asleepSeconds / inBedSeconds) * 100 : 100
                continuation.resume(returning: SleepResult(hours: hours, efficiency: efficiency))
            }
            store.execute(query)
        }
    }

    // MARK: - Workouts

    private struct WorkoutsResult {
        let count: Int
        let totalKcal: Double
        let topTypes: [String]
    }

    private func workoutsLast(days: Int) async -> WorkoutsResult {
        let start = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())

        return await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                let workouts = (samples as? [HKWorkout]) ?? []
                var totalKcal: Double = 0
                var typeCounts: [String: Int] = [:]
                for w in workouts {
                    if let stats = w.statistics(for: HKQuantityType(.activeEnergyBurned)),
                       let sum = stats.sumQuantity()?.doubleValue(for: .kilocalorie()) {
                        totalKcal += sum
                    }
                    let name = w.workoutActivityType.displayName
                    typeCounts[name, default: 0] += 1
                }
                let topTypes = typeCounts.sorted { $0.value > $1.value }.map { $0.key }
                continuation.resume(returning: WorkoutsResult(count: workouts.count, totalKcal: totalKcal, topTypes: topTypes))
            }
            store.execute(query)
        }
    }

    // MARK: - Mindfulness

    private func mindfulMinutesToday() async -> Int? {
        let type = HKCategoryType(.mindfulSession)
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date())
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples else {
                    continuation.resume(returning: nil)
                    return
                }
                let totalSec = samples.reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }
                continuation.resume(returning: Int(totalSec / 60))
            }
            store.execute(query)
        }
    }
}

// MARK: - HKWorkoutActivityType display name

extension HKWorkoutActivityType {
    var displayName: String {
        switch self {
        case .running: return "Running"
        case .cycling: return "Cycling"
        case .walking: return "Walking"
        case .swimming: return "Swimming"
        case .functionalStrengthTraining, .traditionalStrengthTraining: return "Strength"
        case .highIntensityIntervalTraining: return "HIIT"
        case .yoga: return "Yoga"
        case .pilates: return "Pilates"
        case .dance: return "Dance"
        case .crossTraining: return "Cross Training"
        case .elliptical: return "Elliptical"
        case .rowing: return "Rowing"
        case .hiking: return "Hiking"
        case .soccer: return "Soccer"
        case .basketball: return "Basketball"
        case .tennis: return "Tennis"
        case .golf: return "Golf"
        case .boxing: return "Boxing"
        case .climbing: return "Climbing"
        case .coreTraining: return "Core"
        case .flexibility: return "Stretching"
        case .mixedCardio: return "Cardio"
        default: return "Workout"
        }
    }
}
