import SwiftUI
import SwiftData

struct InventarioView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Alimento.nombre) private var alimentos: [Alimento]

    @State private var showingAddSheet = false
    @State private var searchText = ""
    @State private var showingOnlyActive = true

    var filteredAlimentos: [Alimento] {
        var result = alimentos

        if showingOnlyActive {
            result = result.filter { $0.activo }
        }

        if !searchText.isEmpty {
            result = result.filter { $0.nombre.localizedCaseInsensitiveContains(searchText) }
        }

        return result
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Solo disponibles", isOn: $showingOnlyActive)
                }

                Section("Mis alimentos (\(filteredAlimentos.count))") {
                    ForEach(filteredAlimentos) { alimento in
                        AlimentoRow(alimento: alimento)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    deleteAlimento(alimento)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }

                                Button {
                                    alimento.activo.toggle()
                                } label: {
                                    Label(
                                        alimento.activo ? "Desactivar" : "Activar",
                                        systemImage: alimento.activo ? "eye.slash" : "eye"
                                    )
                                }
                                .tint(alimento.activo ? .orange : .green)
                            }
                    }
                }

                if alimentos.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            Image(systemName: "carrot")
                                .font(.system(size: 40))
                                .foregroundStyle(.orange)

                            Text("Sin alimentos")
                                .font(.headline)

                            Text("Agrega los alimentos que tienes en casa para recibir recomendaciones personalizadas")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)

                            Button("Agregar alimentos comunes") {
                                addCommonFoods()
                            }
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Inventario")
            .searchable(text: $searchText, prompt: "Buscar alimento")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddAlimentoSheet()
            }
        }
    }

    private func deleteAlimento(_ alimento: Alimento) {
        modelContext.delete(alimento)
    }

    private func addCommonFoods() {
        for (nombre, proteina, carbos, grasa, calorias) in Alimento.ejemplos {
            let alimento = Alimento(
                nombre: nombre,
                proteina: proteina,
                carbohidratos: carbos,
                grasa: grasa,
                calorias: calorias,
                cantidadDisponible: 1,
                unidad: "porción"
            )
            modelContext.insert(alimento)
        }
    }
}

// MARK: - Alimento Row

struct AlimentoRow: View {
    @Bindable var alimento: Alimento

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(alimento.nombre)
                    .font(.headline)
                    .foregroundStyle(alimento.activo ? .primary : .secondary)

                Spacer()

                if !alimento.activo {
                    Text("Inactivo")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.gray.opacity(0.3))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 16) {
                Label("\(Int(alimento.calorias)) kcal", systemImage: "flame")
                Label("P: \(Int(alimento.proteina))g", systemImage: "p.circle")
                Label("C: \(Int(alimento.carbohidratos))g", systemImage: "c.circle")
                Label("G: \(Int(alimento.grasa))g", systemImage: "g.circle")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            HStack {
                Text("Disponible:")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Stepper(
                    "\(Int(alimento.cantidadDisponible)) \(alimento.unidad)",
                    value: $alimento.cantidadDisponible,
                    in: 0...100
                )
                .font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Alimento Sheet

struct AddAlimentoSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var nombre = ""
    @State private var proteina = ""
    @State private var carbohidratos = ""
    @State private var grasa = ""
    @State private var calorias = ""
    @State private var cantidad = "1"
    @State private var unidad = "porción"

    let unidades = ["porción", "g", "ml", "unidad", "taza", "cucharada"]

    var isValid: Bool {
        !nombre.isEmpty && Double(calorias) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Información básica") {
                    TextField("Nombre", text: $nombre)

                    TextField("Calorías", text: $calorias)
                        .keyboardType(.decimalPad)
                }

                Section("Macros (por porción)") {
                    TextField("Proteína (g)", text: $proteina)
                        .keyboardType(.decimalPad)

                    TextField("Carbohidratos (g)", text: $carbohidratos)
                        .keyboardType(.decimalPad)

                    TextField("Grasa (g)", text: $grasa)
                        .keyboardType(.decimalPad)
                }

                Section("Cantidad disponible") {
                    TextField("Cantidad", text: $cantidad)
                        .keyboardType(.decimalPad)

                    Picker("Unidad", selection: $unidad) {
                        ForEach(unidades, id: \.self) { u in
                            Text(u).tag(u)
                        }
                    }
                }

                Section {
                    Button("Calcular calorías automáticamente") {
                        calculateCalories()
                    }
                    .disabled(proteina.isEmpty && carbohidratos.isEmpty && grasa.isEmpty)
                }
            }
            .navigationTitle("Nuevo Alimento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        saveAlimento()
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private func calculateCalories() {
        let p = Double(proteina) ?? 0
        let c = Double(carbohidratos) ?? 0
        let g = Double(grasa) ?? 0

        // 4 cal/g proteína, 4 cal/g carbos, 9 cal/g grasa
        let total = (p * 4) + (c * 4) + (g * 9)
        calorias = String(Int(total))
    }

    private func saveAlimento() {
        let alimento = Alimento(
            nombre: nombre,
            proteina: Double(proteina) ?? 0,
            carbohidratos: Double(carbohidratos) ?? 0,
            grasa: Double(grasa) ?? 0,
            calorias: Double(calorias) ?? 0,
            cantidadDisponible: Double(cantidad) ?? 1,
            unidad: unidad
        )

        modelContext.insert(alimento)
        dismiss()
    }
}

#Preview {
    InventarioView()
}
