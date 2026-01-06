import SwiftUI
import SwiftData

struct WhoopHistoryView: View {
    @Query(sort: \WhoopDailySnapshot.date, order: .reverse) private var snapshots: [WhoopDailySnapshot]
    @EnvironmentObject var syncService: WhoopSyncService

    // Deduplicar snapshots por fecha (quedarse con el que tiene más datos)
    private var uniqueSnapshots: [WhoopDailySnapshot] {
        var seen: [String: WhoopDailySnapshot] = [:]
        let calendar = Calendar.current

        for snapshot in snapshots {
            let components = calendar.dateComponents([.year, .month, .day], from: snapshot.date)
            let key = "\(components.year!)-\(components.month!)-\(components.day!)"

            if let existing = seen[key] {
                // Mantener el que tenga más datos (recovery score no es nil)
                if existing.recoveryScore == nil && snapshot.recoveryScore != nil {
                    seen[key] = snapshot
                }
            } else {
                seen[key] = snapshot
            }
        }

        return seen.values.sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            Group {
                if uniqueSnapshots.isEmpty {
                    emptyState
                } else {
                    snapshotList
                }
            }
            .navigationTitle("Historial Whoop")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task {
                            await syncService.syncHistoricalData()
                        }
                    } label: {
                        if syncService.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(syncService.isSyncing)
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "Sin datos históricos",
            systemImage: "chart.line.downtrend.xyaxis",
            description: Text("Conecta tu Whoop y sincroniza para ver tu historial")
        )
    }

    private var snapshotList: some View {
        List {
            // Resumen semanal
            if let analytics = syncService.weeklyAnalytics {
                Section("Resumen 7 días") {
                    WeeklySummaryCard(analytics: analytics)
                }
            }

            // Días individuales
            Section("Por día") {
                ForEach(uniqueSnapshots) { snapshot in
                    NavigationLink {
                        DayDetailView(snapshot: snapshot)
                    } label: {
                        DayRowView(snapshot: snapshot)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - Weekly Summary Card

struct WeeklySummaryCard: View {
    let analytics: WhoopWeeklyAnalytics

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                SummaryMetric(
                    title: "Recovery",
                    value: analytics.avgRecovery.map { "\(Int($0))%" } ?? "--",
                    trend: analytics.recoveryTrend,
                    color: recoveryColor(analytics.avgRecovery)
                )

                SummaryMetric(
                    title: "Strain",
                    value: analytics.avgStrain.map { String(format: "%.1f", $0) } ?? "--",
                    trend: analytics.strainTrend,
                    color: .blue
                )

                SummaryMetric(
                    title: "Sueño",
                    value: analytics.avgSleepHours.map { String(format: "%.1f", $0) + "h" } ?? "--",
                    trend: analytics.sleepTrend,
                    color: .purple
                )
            }

            Divider()

            HStack {
                Label("\(analytics.totalWorkouts) workouts", systemImage: "figure.run")
                Spacer()
                Label("\(Int(analytics.totalCaloriesBurned)) kcal", systemImage: "flame.fill")
            }
            .font(.caption)
            .foregroundColor(.secondary)

            if analytics.sleepDebtHours > 2 {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Deuda de sueño: \(String(format: "%.1f", analytics.sleepDebtHours))h")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding(.vertical, 8)
    }

    private func recoveryColor(_ value: Double?) -> Color {
        guard let v = value else { return .gray }
        if v >= 67 { return .green }
        if v >= 34 { return .yellow }
        return .red
    }
}

struct SummaryMetric: View {
    let title: String
    let value: String
    let trend: WhoopWeeklyAnalytics.Trend
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)

            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)

            Text(trend.emoji)
                .font(.caption)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Day Row View

struct DayRowView: View {
    let snapshot: WhoopDailySnapshot

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "EEE d MMM"
        f.locale = Locale(identifier: "es_CO")
        return f
    }

    private var isToday: Bool {
        Calendar.current.isDateInToday(snapshot.date)
    }

    var body: some View {
        HStack(spacing: 12) {
            // Fecha
            VStack(alignment: .leading) {
                Text(isToday ? "Hoy" : dateFormatter.string(from: snapshot.date))
                    .font(.subheadline)
                    .fontWeight(isToday ? .bold : .regular)

                if !snapshot.workouts.isEmpty {
                    Text("\(snapshot.workouts.count) workout\(snapshot.workouts.count > 1 ? "s" : "")")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Métricas
            HStack(spacing: 16) {
                // Recovery
                MetricBadge(
                    value: snapshot.recoveryScore.map { "\(Int($0))" } ?? "--",
                    unit: "%",
                    color: recoveryColor(snapshot.recoveryScore)
                )

                // Strain
                MetricBadge(
                    value: snapshot.strain.map { String(format: "%.1f", $0) } ?? "--",
                    unit: "",
                    color: .blue
                )

                // Sleep
                MetricBadge(
                    value: snapshot.sleepHours > 0 ? String(format: "%.1f", snapshot.sleepHours) : "--",
                    unit: "h",
                    color: .purple
                )
            }
        }
        .padding(.vertical, 4)
    }

    private func recoveryColor(_ value: Double?) -> Color {
        guard let v = value else { return .gray }
        if v >= 67 { return .green }
        if v >= 34 { return .yellow }
        return .red
    }
}

struct MetricBadge: View {
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        HStack(spacing: 1) {
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
            Text(unit)
                .font(.caption2)
        }
        .foregroundColor(color)
        .frame(width: 45, alignment: .trailing)
    }
}

// MARK: - Day Detail View

struct DayDetailView: View {
    let snapshot: WhoopDailySnapshot

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "EEEE d 'de' MMMM"
        f.locale = Locale(identifier: "es_CO")
        return f
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header con fecha
                Text(dateFormatter.string(from: snapshot.date).capitalized)
                    .font(.headline)
                    .foregroundColor(.secondary)

                // Recovery Card
                DetailCard(title: "Recovery", icon: "heart.fill", color: recoveryColor(snapshot.recoveryScore)) {
                    VStack(spacing: 12) {
                        Text("\(Int(snapshot.recoveryScore ?? 0))%")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(recoveryColor(snapshot.recoveryScore))

                        HStack(spacing: 20) {
                            DetailMetric(label: "HRV", value: String(format: "%.0f", snapshot.hrvRmssd ?? 0), unit: "ms")
                            DetailMetric(label: "RHR", value: String(format: "%.0f", snapshot.restingHeartRate ?? 0), unit: "bpm")
                            if let spo2 = snapshot.spo2Percentage {
                                DetailMetric(label: "SpO2", value: String(format: "%.0f", spo2), unit: "%")
                            }
                        }
                    }
                }

                // Strain Card
                DetailCard(title: "Strain", icon: "flame.fill", color: .blue) {
                    VStack(spacing: 12) {
                        Text(String(format: "%.1f", snapshot.strain ?? 0))
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.blue)

                        HStack(spacing: 20) {
                            DetailMetric(label: "Calorías", value: "\(Int(snapshot.caloriesBurned))", unit: "kcal")
                            if let avg = snapshot.averageHeartRate {
                                DetailMetric(label: "FC Prom", value: "\(avg)", unit: "bpm")
                            }
                            if let max = snapshot.maxHeartRate {
                                DetailMetric(label: "FC Max", value: "\(max)", unit: "bpm")
                            }
                        }
                    }
                }

                // Sleep Card
                DetailCard(title: "Sueño", icon: "moon.fill", color: .purple) {
                    VStack(spacing: 12) {
                        Text(String(format: "%.1f h", snapshot.sleepHours))
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.purple)

                        if let performance = snapshot.sleepPerformance {
                            Text("Performance: \(Int(performance))%")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        // Sleep stages
                        if snapshot.sleepDurationMs ?? 0 > 0 {
                            SleepStagesBar(snapshot: snapshot)
                        }
                    }
                }

                // Workouts Card
                if !snapshot.workouts.isEmpty {
                    DetailCard(title: "Workouts", icon: "figure.run", color: .orange) {
                        VStack(spacing: 8) {
                            ForEach(snapshot.workouts) { workout in
                                WorkoutRow(workout: workout)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func recoveryColor(_ value: Double?) -> Color {
        guard let v = value else { return .gray }
        if v >= 67 { return .green }
        if v >= 34 { return .yellow }
        return .red
    }
}

// MARK: - Supporting Views

struct DetailCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundColor(color)

            content
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct DetailMetric: View {
    let label: String
    let value: String
    let unit: String

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            HStack(spacing: 2) {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(unit)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct SleepStagesBar: View {
    let snapshot: WhoopDailySnapshot

    private var totalSleep: Double {
        Double(snapshot.sleepDurationMs ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    // Deep
                    Rectangle()
                        .fill(Color.indigo)
                        .frame(width: geo.size.width * proportion(snapshot.deepSleepMs))

                    // REM
                    Rectangle()
                        .fill(Color.cyan)
                        .frame(width: geo.size.width * proportion(snapshot.remSleepMs))

                    // Light
                    Rectangle()
                        .fill(Color.purple.opacity(0.5))
                        .frame(width: geo.size.width * proportion(snapshot.lightSleepMs))

                    // Awake
                    Rectangle()
                        .fill(Color.orange.opacity(0.5))
                        .frame(width: geo.size.width * proportion(snapshot.awakeMs))
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(height: 12)

            HStack(spacing: 12) {
                SleepLegend(color: .indigo, label: "Profundo", hours: hoursFrom(snapshot.deepSleepMs))
                SleepLegend(color: .cyan, label: "REM", hours: hoursFrom(snapshot.remSleepMs))
                SleepLegend(color: .purple.opacity(0.5), label: "Ligero", hours: hoursFrom(snapshot.lightSleepMs))
            }
            .font(.caption2)
        }
    }

    private func proportion(_ ms: Int?) -> CGFloat {
        guard totalSleep > 0, let ms = ms else { return 0 }
        return CGFloat(ms) / CGFloat(totalSleep + Double(snapshot.awakeMs ?? 0))
    }

    private func hoursFrom(_ ms: Int?) -> String {
        guard let ms = ms else { return "0h" }
        let hours = Double(ms) / 1000 / 60 / 60
        return String(format: "%.1fh", hours)
    }
}

struct SleepLegend: View {
    let color: Color
    let label: String
    let hours: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text("\(label): \(hours)")
                .foregroundColor(.secondary)
        }
    }
}

struct WorkoutRow: View {
    let workout: WorkoutSummary

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.sportName ?? "Workout")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(timeFormatter.string(from: workout.start))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if let strain = workout.strain {
                    Text(String(format: "%.1f strain", strain))
                        .font(.caption)
                        .foregroundColor(.blue)
                }

                Text("\(Int(workout.durationMinutes)) min • \(Int(workout.caloriesBurned)) kcal")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    WhoopHistoryView()
        .environmentObject(WhoopSyncService())
}
