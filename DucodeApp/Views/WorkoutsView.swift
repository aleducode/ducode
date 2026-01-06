import SwiftUI
import SwiftData

struct WorkoutsView: View {
    @Query(sort: \WhoopDailySnapshot.date, order: .reverse) private var snapshots: [WhoopDailySnapshot]
    @State private var selectedFilter: String? = nil

    // Todos los workouts ordenados por fecha (deduplicados por ID)
    private var allWorkouts: [(workout: WorkoutSummary, date: Date)] {
        var seen: Set<String> = []
        return snapshots.flatMap { snapshot in
            snapshot.workouts.map { (workout: $0, date: snapshot.date) }
        }
        .sorted { $0.workout.start > $1.workout.start }
        .filter { item in
            if seen.contains(item.workout.id) {
                return false
            }
            seen.insert(item.workout.id)
            return true
        }
    }

    // Workouts filtrados
    private var filteredWorkouts: [(workout: WorkoutSummary, date: Date)] {
        guard let filter = selectedFilter else { return allWorkouts }
        return allWorkouts.filter { $0.workout.sportName == filter }
    }

    // Tipos únicos de workout
    private var workoutTypes: [String] {
        Array(Set(allWorkouts.compactMap { $0.workout.sportName })).sorted()
    }

    // Estadísticas
    private var stats: WorkoutStats {
        let workouts = filteredWorkouts.map { $0.workout }
        return WorkoutStats(
            totalWorkouts: workouts.count,
            totalCalories: workouts.reduce(0) { $0 + $1.caloriesBurned },
            totalMinutes: workouts.reduce(0) { $0 + $1.durationMinutes },
            avgStrain: workouts.compactMap { $0.strain }.average,
            avgHeartRate: workouts.compactMap { $0.averageHeartRate }.average
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                if allWorkouts.isEmpty {
                    emptyState
                } else {
                    workoutList
                }
            }
            .navigationTitle("Workouts")
        }
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "Sin workouts",
            systemImage: "figure.run",
            description: Text("No hay workouts registrados en los últimos 7 días")
        )
    }

    private var workoutList: some View {
        List {
            // Stats Section
            Section {
                StatsCard(stats: stats)
            }

            // Filter Section
            if workoutTypes.count > 1 {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(
                                title: "Todos",
                                isSelected: selectedFilter == nil,
                                count: allWorkouts.count
                            ) {
                                selectedFilter = nil
                            }

                            ForEach(workoutTypes, id: \.self) { type in
                                FilterChip(
                                    title: type,
                                    isSelected: selectedFilter == type,
                                    count: allWorkouts.filter { $0.workout.sportName == type }.count
                                ) {
                                    selectedFilter = type
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            // Workouts List
            Section("Últimos 7 días") {
                ForEach(Array(filteredWorkouts.enumerated()), id: \.offset) { index, item in
                    NavigationLink {
                        WorkoutDetailView(workout: item.workout, date: item.date)
                    } label: {
                        WorkoutListRow(workout: item.workout, date: item.date)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - Stats

struct WorkoutStats {
    let totalWorkouts: Int
    let totalCalories: Double
    let totalMinutes: Double
    let avgStrain: Double?
    let avgHeartRate: Double?
}

struct StatsCard: View {
    let stats: WorkoutStats

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 20) {
                StatItem(
                    icon: "flame.fill",
                    value: "\(Int(stats.totalCalories))",
                    label: "kcal",
                    color: .orange
                )

                StatItem(
                    icon: "clock.fill",
                    value: formatDuration(stats.totalMinutes),
                    label: "total",
                    color: .blue
                )

                StatItem(
                    icon: "bolt.fill",
                    value: stats.avgStrain.map { String(format: "%.1f", $0) } ?? "--",
                    label: "strain prom",
                    color: .purple
                )

                StatItem(
                    icon: "heart.fill",
                    value: stats.avgHeartRate.map { "\(Int($0))" } ?? "--",
                    label: "bpm prom",
                    color: .red
                )
            }
        }
        .padding(.vertical, 8)
    }

    private func formatDuration(_ minutes: Double) -> String {
        let hours = Int(minutes) / 60
        let mins = Int(minutes) % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins)m"
    }
}

struct StatItem: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.title3)

            Text(value)
                .font(.headline)
                .fontWeight(.bold)

            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title)
                Text("(\(count))")
                    .font(.caption2)
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.orange : Color(.tertiarySystemGroupedBackground))
            .foregroundColor(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Workout List Row

struct WorkoutListRow: View {
    let workout: WorkoutSummary
    let date: Date

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "EEE d MMM"
        f.locale = Locale(identifier: "es_CO")
        return f
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }

    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(sportColor.opacity(0.15))
                    .frame(width: 44, height: 44)

                Image(systemName: sportIcon)
                    .foregroundColor(sportColor)
                    .font(.title3)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.sportName ?? "Workout")
                    .font(.headline)

                HStack(spacing: 8) {
                    Text(isToday ? "Hoy" : dateFormatter.string(from: date))
                    Text("•")
                    Text(timeFormatter.string(from: workout.start))
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            // Stats
            VStack(alignment: .trailing, spacing: 4) {
                if let strain = workout.strain {
                    HStack(spacing: 2) {
                        Image(systemName: "bolt.fill")
                            .font(.caption2)
                        Text(String(format: "%.1f", strain))
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.purple)
                }

                Text("\(Int(workout.durationMinutes))min")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var sportIcon: String {
        guard let name = workout.sportName?.lowercased() else { return "figure.mixed.cardio" }

        if name.contains("run") { return "figure.run" }
        if name.contains("cycling") || name.contains("bike") { return "figure.outdoor.cycle" }
        if name.contains("swim") { return "figure.pool.swim" }
        if name.contains("strength") || name.contains("weight") { return "dumbbell.fill" }
        if name.contains("yoga") { return "figure.yoga" }
        if name.contains("hiit") { return "bolt.heart.fill" }
        if name.contains("walk") { return "figure.walk" }
        if name.contains("hike") { return "figure.hiking" }
        if name.contains("tennis") { return "figure.tennis" }
        if name.contains("basketball") { return "figure.basketball" }
        if name.contains("soccer") || name.contains("football") { return "figure.soccer" }

        return "figure.mixed.cardio"
    }

    private var sportColor: Color {
        guard let name = workout.sportName?.lowercased() else { return .orange }

        if name.contains("run") { return .green }
        if name.contains("cycling") || name.contains("bike") { return .orange }
        if name.contains("swim") { return .cyan }
        if name.contains("strength") || name.contains("weight") { return .purple }
        if name.contains("yoga") { return .pink }
        if name.contains("hiit") { return .red }

        return .blue
    }
}

// MARK: - Workout Detail View

struct WorkoutDetailView: View {
    let workout: WorkoutSummary
    let date: Date

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "EEEE d 'de' MMMM"
        f.locale = Locale(identifier: "es_CO")
        return f
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: sportIcon)
                        .font(.system(size: 50))
                        .foregroundColor(sportColor)

                    Text(workout.sportName ?? "Workout")
                        .font(.title)
                        .fontWeight(.bold)

                    Text(dateFormatter.string(from: date).capitalized)
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text("\(timeFormatter.string(from: workout.start)) - \(timeFormatter.string(from: workout.end))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.top)

                // Main Stats
                HStack(spacing: 0) {
                    MainStat(
                        value: String(format: "%.1f", workout.strain ?? 0),
                        label: "Strain",
                        color: .purple
                    )

                    Divider()
                        .frame(height: 50)

                    MainStat(
                        value: "\(Int(workout.durationMinutes))",
                        label: "Minutos",
                        color: .blue
                    )

                    Divider()
                        .frame(height: 50)

                    MainStat(
                        value: "\(Int(workout.caloriesBurned))",
                        label: "Calorías",
                        color: .orange
                    )
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                // Heart Rate
                if workout.averageHeartRate != nil || workout.maxHeartRate != nil {
                    DetailSection(title: "Frecuencia Cardíaca", icon: "heart.fill", color: .red) {
                        HStack(spacing: 30) {
                            if let avg = workout.averageHeartRate {
                                VStack {
                                    Text("\(avg)")
                                        .font(.title)
                                        .fontWeight(.bold)
                                    Text("Promedio")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }

                            if let max = workout.maxHeartRate {
                                VStack {
                                    Text("\(max)")
                                        .font(.title)
                                        .fontWeight(.bold)
                                        .foregroundColor(.red)
                                    Text("Máximo")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }

                // Distance (if available)
                if let distance = workout.distanceMeters, distance > 0 {
                    DetailSection(title: "Distancia", icon: "location.fill", color: .green) {
                        VStack {
                            Text(String(format: "%.2f", distance / 1000))
                                .font(.title)
                                .fontWeight(.bold)
                            Text("kilómetros")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            // Pace
                            let paceMinPerKm = workout.durationMinutes / (distance / 1000)
                            let paceMin = Int(paceMinPerKm)
                            let paceSec = Int((paceMinPerKm - Double(paceMin)) * 60)
                            Text("Ritmo: \(paceMin):\(String(format: "%02d", paceSec)) /km")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.top, 4)
                        }
                    }
                }

                Spacer(minLength: 40)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sportIcon: String {
        guard let name = workout.sportName?.lowercased() else { return "figure.mixed.cardio" }

        if name.contains("run") { return "figure.run" }
        if name.contains("cycling") || name.contains("bike") { return "figure.outdoor.cycle" }
        if name.contains("swim") { return "figure.pool.swim" }
        if name.contains("strength") || name.contains("weight") { return "dumbbell.fill" }
        if name.contains("yoga") { return "figure.yoga" }
        if name.contains("hiit") { return "bolt.heart.fill" }
        if name.contains("walk") { return "figure.walk" }

        return "figure.mixed.cardio"
    }

    private var sportColor: Color {
        guard let name = workout.sportName?.lowercased() else { return .orange }

        if name.contains("run") { return .green }
        if name.contains("cycling") || name.contains("bike") { return .orange }
        if name.contains("swim") { return .cyan }
        if name.contains("strength") || name.contains("weight") { return .purple }
        if name.contains("yoga") { return .pink }
        if name.contains("hiit") { return .red }

        return .blue
    }
}

struct MainStat: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct DetailSection<Content: View>: View {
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
                .frame(maxWidth: .infinity)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Array Extension

extension Array where Element == Int {
    var average: Double? {
        guard !isEmpty else { return nil }
        return Double(reduce(0, +)) / Double(count)
    }
}

extension Array where Element == Double {
    var average: Double? {
        guard !isEmpty else { return nil }
        return reduce(0, +) / Double(count)
    }
}

#Preview {
    WorkoutsView()
}
