import SwiftUI
import SwiftData

struct PreferenciasComidaView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var whoopService: WhoopService
    @EnvironmentObject var nutritionAI: NutritionAIService
    @EnvironmentObject var healthKit: HealthKitService

    @Query private var preferencesQuery: [UserPreferences]
    @Query(sort: \Alimento.fechaAgregado, order: .reverse) private var alimentos: [Alimento]
    @Query(sort: \Objetivo.fechaCreacion, order: .reverse) private var objetivos: [Objetivo]
    @Query(sort: \WhoopDailySnapshot.date, order: .reverse) private var snapshots: [WhoopDailySnapshot]

    // Form state (hidratado desde SwiftData)
    @State private var cuisines: Set<Cuisine> = [.sinPreferencia]
    @State private var dietary: Set<DietaryRestriction> = []
    @State private var allergies: String = ""
    @State private var dislikes: String = ""
    @State private var extraNotes: String = ""

    // UX state
    @State private var hydrated = false
    @State private var regenerating = false
    @State private var showRegenSuccess = false
    @State private var showAddCustomFood = false
    @FocusState private var focusedField: Field?

    enum Field: Hashable { case allergies, dislikes, notes }

    private var prefs: UserPreferences? { preferencesQuery.first }
    private var objetivoActivo: Objetivo? { objetivos.first { $0.activo } }

    private var hasChanges: Bool {
        guard let p = prefs else { return true }
        return Set(p.cuisines) != cuisines
            || Set(p.dietary) != dietary
            || p.allergies != allergies
            || p.dislikes != dislikes
            || (p.extraNotes ?? "") != extraNotes
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    headerCard
                    cuisineSection
                    dietarySection
                    allergiesSection
                    dislikesSection
                    extraNotesSection
                    inventorySection

                    Color.clear.frame(height: 100)
                }
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Mi cocina")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") { focusedField = nil }
                        .font(.subheadline.weight(.semibold))
                }
            }
            .safeAreaInset(edge: .bottom) {
                bottomBar
            }
            .onAppear {
                if !hydrated { hydrate() }
            }
            .onChange(of: cuisines) { _, _ in autosave() }
            .onChange(of: dietary) { _, _ in autosave() }
            .alert("Plan regenerado", isPresented: $showRegenSuccess) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Tu nuevo plan está listo en Inicio.")
            }
            .sheet(isPresented: $showAddCustomFood) {
                AddCustomFoodSheet { nombre, unidad, kcal, p, c, g in
                    let nuevo = Alimento(
                        nombre: nombre,
                        proteina: p,
                        carbohidratos: c,
                        grasa: g,
                        calorias: kcal,
                        cantidadDisponible: 100,
                        unidad: unidad
                    )
                    modelContext.insert(nuevo)
                    try? modelContext.save()
                }
            }
        }
    }

    // MARK: - Sections

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "fork.knife.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.orange)
                Text("Personaliza tu plan")
                    .font(.headline)
            }
            Text("Estas preferencias alimentan al Coach y a la generación de tu plan diario. Cambia lo que quieras y regenera.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .padding(.horizontal, 16)
    }

    private var cuisineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("ESTILO DE COCINA")
            FlowLayout(spacing: 8) {
                ForEach(Cuisine.allCases) { c in
                    SelectionChip(title: c.rawValue, emoji: c.emoji, isSelected: cuisines.contains(c)) {
                        toggleCuisine(c)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var dietarySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("RESTRICCIONES")
            FlowLayout(spacing: 8) {
                ForEach(DietaryRestriction.allCases) { d in
                    SelectionChip(title: d.rawValue, icon: d.icon, isSelected: dietary.contains(d)) {
                        if dietary.contains(d) { dietary.remove(d) } else { dietary.insert(d) }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var allergiesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("ALERGIAS")
            TextField("Ej: maní, mariscos, fresas…", text: $allergies, axis: .vertical)
                .lineLimit(1...3)
                .focused($focusedField, equals: .allergies)
                .submitLabel(.done)
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 16)
                .onChange(of: allergies) { _, _ in autosaveDebounced() }
        }
    }

    private var dislikesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("NO ME GUSTA")
            TextField("Ej: cilantro, hígado, brócoli…", text: $dislikes, axis: .vertical)
                .lineLimit(1...3)
                .focused($focusedField, equals: .dislikes)
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 16)
                .onChange(of: dislikes) { _, _ in autosaveDebounced() }
        }
    }

    private var extraNotesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionLabel("CUÉNTAME MÁS")
                Spacer()
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .padding(.trailing, 16)
            }
            VStack(alignment: .leading, spacing: 6) {
                TextField(
                    "Ej: prefiero comidas rápidas en la noche, me gusta el picante, evito frituras, soy vegetariano los lunes…",
                    text: $extraNotes,
                    axis: .vertical
                )
                .lineLimit(3...8)
                .focused($focusedField, equals: .notes)
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .onChange(of: extraNotes) { _, _ in autosaveDebounced() }

                Text("Lo que escribas aquí va directo al prompt. Sé específico.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, 16)
        }
    }

    private var inventorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionLabel("EN MI NEVERA")
                Spacer()
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showAddCustomFood = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                        Text("Agregar")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
                }
                .padding(.trailing, 16)
            }

            VStack(spacing: 8) {
                if alimentos.isEmpty {
                    emptyInventory
                } else {
                    activeInventory
                }

                suggestedFoodsRow
            }
            .padding(.horizontal, 16)
        }
    }

    private var emptyInventory: some View {
        VStack(spacing: 4) {
            Text("Tu nevera está vacía")
                .font(.subheadline.weight(.medium))
            Text("Agrega lo que tengas para que prioricemos esos ingredientes.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var activeInventory: some View {
        VStack(spacing: 8) {
            ForEach(alimentos) { a in
                HStack(spacing: 12) {
                    Image(systemName: a.activo ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(a.activo ? Color.orange : Color.gray)
                        .font(.title3)
                        .onTapGesture {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            a.activo.toggle()
                            try? modelContext.save()
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(a.nombre)
                            .font(.subheadline.weight(.semibold))
                            .strikethrough(!a.activo, color: .secondary)
                            .foregroundStyle(a.activo ? .primary : .secondary)
                        Text("\(Int(a.calorias))kcal · P\(Int(a.proteina))g C\(Int(a.carbohidratos))g G\(Int(a.grasa))g")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        modelContext.delete(a)
                        try? modelContext.save()
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(.red.opacity(0.7))
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var suggestedFoodsRow: some View {
        let existingNames = Set(alimentos.map { $0.nombre.lowercased() })
        let sugerencias = Alimento.ejemplos.filter { !existingNames.contains($0.0.lowercased()) }

        return Group {
            if !sugerencias.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sugerencias rápidas")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(sugerencias, id: \.0) { (nombre, p, c, g, kcal) in
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    let nuevo = Alimento(
                                        nombre: nombre, proteina: p, carbohidratos: c, grasa: g, calorias: kcal,
                                        cantidadDisponible: 100, unidad: "g"
                                    )
                                    modelContext.insert(nuevo)
                                    try? modelContext.save()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "plus")
                                            .font(.caption2.weight(.bold))
                                        Text(nombre)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.orange.opacity(0.12))
                                    .foregroundStyle(.orange)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Divider()
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                Task { await regenerate() }
            } label: {
                HStack(spacing: 10) {
                    if regenerating {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.subheadline.weight(.bold))
                    }
                    Text(regenerating ? "Generando…" : "Regenerar plan")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .foregroundStyle(.white)
                .background(
                    Capsule().fill(canRegenerate ? Color.orange : Color.gray.opacity(0.4))
                )
            }
            .disabled(!canRegenerate || regenerating)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
    }

    private var canRegenerate: Bool { objetivoActivo != nil && nutritionAI.isAvailable }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
    }

    private func toggleCuisine(_ c: Cuisine) {
        if c == .sinPreferencia {
            cuisines = [.sinPreferencia]
            return
        }
        cuisines.remove(.sinPreferencia)
        if cuisines.contains(c) {
            cuisines.remove(c)
            if cuisines.isEmpty { cuisines = [.sinPreferencia] }
        } else {
            cuisines.insert(c)
        }
    }

    private func hydrate() {
        if let p = prefs {
            cuisines = Set(p.cuisines)
            dietary = Set(p.dietary)
            allergies = p.allergies
            dislikes = p.dislikes
            extraNotes = p.extraNotes ?? ""
        }
        hydrated = true
    }

    private func autosave() {
        guard hydrated else { return }
        if let p = prefs {
            p.update(
                cuisines: Array(cuisines),
                dietary: Array(dietary),
                allergies: allergies,
                dislikes: dislikes,
                extraNotes: extraNotes
            )
        } else {
            let new = UserPreferences(
                cuisines: Array(cuisines),
                dietary: Array(dietary),
                allergies: allergies,
                dislikes: dislikes,
                extraNotes: extraNotes
            )
            modelContext.insert(new)
        }
        try? modelContext.save()
    }

    /// Para campos de texto: guardar al perder foco o al cambiar
    @State private var saveTask: Task<Void, Never>?
    private func autosaveDebounced() {
        guard hydrated else { return }
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)
            if !Task.isCancelled { autosave() }
        }
    }

    @MainActor
    private func regenerate() async {
        guard let objetivo = objetivoActivo else { return }
        autosave()  // asegura que prefs estén guardadas

        regenerating = true
        defer { regenerating = false }

        let activeAlimentos = alimentos.filter { $0.activo }
        let snapshot = snapshots.first

        let recovery = whoopService.recoveryPercentage > 0 ? whoopService.recoveryPercentage : snapshot?.recoveryScore
        let strain = whoopService.strainScore > 0 ? whoopService.strainScore : snapshot?.strain
        let sleep = whoopService.sleepHours > 0 ? whoopService.sleepHours : snapshot?.sleepHours

        if healthKit.hasRequestedAuthorization {
            await healthKit.refreshAll()
        }

        await nutritionAI.generarPlanDiario(
            objetivo: objetivo,
            alimentosDisponibles: activeAlimentos,
            preferences: prefs,
            recoveryScore: recovery,
            strainScore: strain,
            sleepHours: sleep,
            workoutPrevisto: nil,
            healthSummary: healthKit.summary.hasAnyData ? healthKit.summary : nil
        )

        if nutritionAI.error == nil {
            showRegenSuccess = true
        }
    }
}

// MARK: - Add Custom Food sheet

struct AddCustomFoodSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (_ nombre: String, _ unidad: String, _ kcal: Double, _ p: Double, _ c: Double, _ g: Double) -> Void

    @State private var nombre = ""
    @State private var unidad = "g"
    @State private var kcal: Double = 0
    @State private var proteina: Double = 0
    @State private var carbos: Double = 0
    @State private var grasa: Double = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("Alimento") {
                    TextField("Nombre", text: $nombre)
                    Picker("Unidad", selection: $unidad) {
                        Text("gramos").tag("g")
                        Text("ml").tag("ml")
                        Text("unidad").tag("unidad")
                        Text("porción").tag("porción")
                    }
                }
                Section("Macros (por 100g/100ml/unidad)") {
                    HStack {
                        Text("Calorías")
                        Spacer()
                        TextField("0", value: $kcal, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        Text("kcal").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Proteína")
                        Spacer()
                        TextField("0", value: $proteina, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        Text("g").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Carbos")
                        Spacer()
                        TextField("0", value: $carbos, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        Text("g").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Grasa")
                        Spacer()
                        TextField("0", value: $grasa, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        Text("g").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Agregar alimento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        onSave(nombre.trimmingCharacters(in: .whitespacesAndNewlines), unidad, kcal, proteina, carbos, grasa)
                        dismiss()
                    }
                    .disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
