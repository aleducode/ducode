import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var whoopService: WhoopService
    @EnvironmentObject var nutritionAI: NutritionAIService
    @EnvironmentObject var healthKit: HealthKitService

    @Query(sort: \Objetivo.fechaCreacion, order: .reverse) private var objetivos: [Objetivo]
    @Query(sort: \DiaRegistro.fecha, order: .reverse) private var todosRegistros: [DiaRegistro]
    @Query private var preferences: [UserPreferences]
    @Query(sort: \WhoopDailySnapshot.date, order: .reverse) private var whoopSnapshots: [WhoopDailySnapshot]

    // Última fuente conocida para cada métrica: prioriza datos en vivo, falls back a SwiftData
    private var latestSnapshot: WhoopDailySnapshot? { whoopSnapshots.first }

    private var dashboardRecovery: Double {
        whoopService.recoveryPercentage > 0
            ? whoopService.recoveryPercentage
            : (latestSnapshot?.recoveryScore ?? 0)
    }
    private var dashboardStrain: Double {
        whoopService.strainScore > 0
            ? whoopService.strainScore
            : (latestSnapshot?.strain ?? 0)
    }
    private var dashboardHRV: Double {
        whoopService.hrvValue > 0
            ? whoopService.hrvValue
            : (latestSnapshot?.hrvRmssd ?? 0)
    }
    private var dashboardSleepHours: Double {
        whoopService.sleepHours > 0
            ? whoopService.sleepHours
            : (latestSnapshot?.sleepHours ?? 0)
    }

    var objetivoActual: Objetivo? {
        objetivos.first { $0.activo }
    }

    var registroHoy: DiaRegistro? {
        let hoy = Calendar.current.startOfDay(for: Date())
        return todosRegistros.first { Calendar.current.isDate($0.fecha, inSameDayAs: hoy) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    whoopStatusCard

                    if whoopService.isAuthenticated {
                        metricsGrid
                    }

                    if healthKit.summary.hasAnyData {
                        Health360Card(summary: healthKit.summary)
                            .padding(.horizontal, 16)
                    } else if healthKit.isAvailable && !healthKit.hasRequestedAuthorization {
                        connectHealthBanner
                            .padding(.horizontal, 16)
                    }

                    if let plan = nutritionAI.currentPlan {
                        planDelDiaCard(plan: plan)
                    } else if objetivoActual != nil {
                        if nutritionAI.isAvailable {
                            generarPlanButton
                        } else {
                            appleIntelligenceUnavailableCard
                        }
                    }

                    if let registro = registroHoy {
                        progresoCard(registro: registro)
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .navigationTitle("Ducode")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                nutritionAI.refreshAvailability()
                Task {
                    if healthKit.hasRequestedAuthorization {
                        await healthKit.refreshAll()
                    }
                }
            }
            .toolbar {
                if whoopService.isAuthenticated {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            print("🔴 [UI] Boton logout presionado")
                            whoopService.logout()
                        } label: {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                        }
                    }

                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            Task {
                                print("🔄 [UI] Boton refresh presionado")
                                await whoopService.fetchAllData()
                            }
                        } label: {
                            Image(systemName: whoopService.isLoading ? "arrow.trianglehead.2.clockwise.rotate.90" : "arrow.clockwise")
                        }
                        .disabled(whoopService.isLoading)
                    }
                }
            }
        }
    }

    // MARK: - Whoop Status Card

    private var whoopStatusCard: some View {
        VStack(spacing: 16) {
            if whoopService.isAuthenticated {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Whoop conectado")
                            .font(.headline)
                        if let user = whoopService.currentUser {
                            Text("\(user.firstName) \(user.lastName)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Circle()
                        .fill(.green)
                        .frame(width: 12, height: 12)
                }

                if whoopService.isLoading {
                    ProgressView()
                        .tint(.orange)
                }
            } else {
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.orange)

                Text("Conecta tu Whoop")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Sincroniza tus métricas de recovery, strain y sueño")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                Button {
                    authenticateWithWhoop()
                } label: {
                    Text("Conectar Whoop")
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(Color.orange)
                        .clipShape(Capsule())
                }
                .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Metrics Grid

    private var metricsGrid: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 12) {
            MetricCard(
                title: "Recovery",
                value: "\(Int(dashboardRecovery))%",
                icon: "heart.fill",
                color: recoveryColor
            )

            MetricCard(
                title: "Strain",
                value: String(format: "%.1f", dashboardStrain),
                icon: "flame.fill",
                color: .orange
            )

            MetricCard(
                title: "HRV",
                value: "\(Int(dashboardHRV)) ms",
                icon: "waveform.path.ecg",
                color: .purple
            )

            MetricCard(
                title: "Sueño",
                value: String(format: "%.1fh", dashboardSleepHours),
                icon: "moon.fill",
                color: .indigo
            )
        }
        .padding(.horizontal, 16)
    }

    private var recoveryColor: Color {
        let recovery = dashboardRecovery
        if recovery >= 67 { return .green }
        if recovery >= 34 { return .yellow }
        return .red
    }

    // MARK: - Plan del Día

    private func planDelDiaCard(plan: PlanDiario) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Plan del día")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                Text("\(plan.caloriasTotales) kcal")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Text(plan.resumenEstado)
                .font(.caption)
                .foregroundColor(.secondary)

            Divider()

            ForEach(Array(plan.comidas.enumerated()), id: \.element.id) { idx, comida in
                ComidaRow(comida: comida, index: idx) {
                    Task { await regenerateMeal(at: idx) }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 16)
    }

    private var connectHealthBanner: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            Task {
                let granted = await healthKit.requestAuthorization()
                if granted { await healthKit.refreshAll() }
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: [.pink.opacity(0.25), .red.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 48, height: 48)
                    Image(systemName: "heart.text.square.fill")
                        .font(.title3)
                        .foregroundStyle(.white, .pink)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Conecta Apple Health")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Peso, pasos, sueño, vitales y workouts en tus planes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private var appleIntelligenceUnavailableCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "apple.intelligence")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Apple Intelligence no disponible")
                .font(.headline)
                .foregroundColor(.primary)

            Text(nutritionAI.availabilityMessage)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            Button {
                nutritionAI.refreshAvailability()
            } label: {
                Text("Reintentar")
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Color.gray)
                    .clipShape(Capsule())
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 16)
    }

    private var generarPlanButton: some View {
        VStack(spacing: 16) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)

            Text("Genera tu plan del día")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text("Basado en tus métricas y alimentos disponibles")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            Button {
                Task { await generatePlan() }
            } label: {
                Text("Generar Plan")
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color.green)
                    .clipShape(Capsule())
            }
            .disabled(nutritionAI.isLoading)
            .padding(.top, 4)

            if nutritionAI.isLoading {
                ProgressView()
                    .tint(.green)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 16)
    }

    // MARK: - Progreso Card

    private func progresoCard(registro: DiaRegistro) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Progreso de hoy")
                .font(.headline)
                .foregroundColor(.primary)

            HStack(spacing: 20) {
                ProgressCircle(
                    progress: registro.cumplimientoCalorias / 100,
                    label: "Calorías",
                    value: "\(Int(registro.caloriasConsumidas))/\(Int(registro.caloriasMeta))"
                )

                ProgressCircle(
                    progress: registro.cumplimientoProteina / 100,
                    label: "Proteína",
                    value: "\(Int(registro.proteinaConsumida))/\(Int(registro.proteinaMeta))g"
                )
            }
            .frame(maxWidth: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 16)
    }

    // MARK: - Actions

    private func authenticateWithWhoop() {
        guard let url = whoopService.getAuthorizationURL() else { return }
        UIApplication.shared.open(url)
    }

    private func generatePlan() async {
        guard let objetivo = objetivoActual else { return }

        let alimentosQuery = FetchDescriptor<Alimento>(
            predicate: #Predicate { $0.activo }
        )

        let alimentos = (try? modelContext.fetch(alimentosQuery)) ?? []

        await nutritionAI.generarPlanDiario(
            objetivo: objetivo,
            alimentosDisponibles: alimentos,
            preferences: preferences.first,
            recoveryScore: dashboardRecovery,
            strainScore: dashboardStrain,
            sleepHours: dashboardSleepHours,
            workoutPrevisto: nil,
            healthSummary: healthKit.summary.hasAnyData ? healthKit.summary : nil
        )
    }

    @MainActor
    private func regenerateMeal(at index: Int) async {
        guard let objetivo = objetivoActual else { return }
        let alimentosQuery = FetchDescriptor<Alimento>(predicate: #Predicate { $0.activo })
        let alimentos = (try? modelContext.fetch(alimentosQuery)) ?? []

        await nutritionAI.regenerarComida(
            at: index,
            objetivo: objetivo,
            alimentosDisponibles: alimentos,
            preferences: preferences.first,
            recoveryScore: dashboardRecovery,
            strainScore: dashboardStrain,
            sleepHours: dashboardSleepHours,
            healthSummary: healthKit.summary.hasAnyData ? healthKit.summary : nil
        )
    }
}

// MARK: - Supporting Views

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                Spacer()
            }

            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ComidaRow: View {
    let comida: RecomendacionComida
    let index: Int
    let onRegenerate: () -> Void
    @EnvironmentObject var nutritionAI: NutritionAIService
    @State private var isExpanded = false

    private var isRegenerating: Bool {
        nutritionAI.regeneratingMealIndex == index
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header: Tipo de comida y calorías
            HStack {
                Text(comida.tipo)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                Spacer()

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onRegenerate()
                } label: {
                    if isRegenerating {
                        ProgressView()
                            .scaleEffect(0.65)
                            .frame(width: 24, height: 24)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.orange)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.orange.opacity(0.12)))
                    }
                }
                .buttonStyle(.plain)
                .disabled(isRegenerating || nutritionAI.regeneratingMealIndex != nil)

                Text("\(comida.calorias) kcal")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.orange)
            }

            // Nombre del plato
            Text(comida.nombrePlato)
                .font(.headline)
                .foregroundColor(.primary)

            // Descripción breve
            if !comida.descripcion.isEmpty {
                Text(comida.descripcion)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Macros
            HStack(spacing: 12) {
                MacroTag(label: "P", value: comida.proteina, color: .red)
                MacroTag(label: "C", value: comida.carbohidratos, color: .blue)
                MacroTag(label: "G", value: comida.grasa, color: .yellow)
            }

            // Ingredientes expandibles
            if !comida.ingredientes.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack {
                        Text(isExpanded ? "Ocultar ingredientes" : "Ver ingredientes")
                            .font(.caption)
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                    }
                    .foregroundColor(.accentColor)
                }

                if isExpanded {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(comida.ingredientes) { ingrediente in
                            HStack {
                                Text("•")
                                    .foregroundColor(.secondary)
                                Text(ingrediente.nombre)
                                    .font(.caption)
                                if !ingrediente.cantidad.isEmpty {
                                    Spacer()
                                    Text(ingrediente.cantidad)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .padding(.leading, 8)
                    .padding(.top, 4)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

struct MacroTag: View {
    let label: String
    let value: Int
    let color: Color

    var body: some View {
        HStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .fontWeight(.bold)
            Text("\(value)g")
                .font(.caption2)
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
    }
}

struct ProgressCircle: View {
    let progress: Double
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 8)

                Circle()
                    .trim(from: 0, to: min(progress, 1))
                    .stroke(progressColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }
            .frame(width: 60, height: 60)

            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text(value)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var progressColor: Color {
        if progress >= 0.9 && progress <= 1.1 { return .green }
        if progress >= 0.7 { return .yellow }
        return .orange
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Alimento.self, Objetivo.self, DiaRegistro.self, configurations: config)
    
    return NavigationStack {
        DashboardView()
            .modelContainer(container)
            .environmentObject(WhoopService())
            .environmentObject(NutritionAIService())
    }
}
