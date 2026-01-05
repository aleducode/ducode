import SwiftUI
import SwiftData

struct RegistroComidaView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Alimento.nombre) private var alimentos: [Alimento]
    @Query(sort: \DiaRegistro.fecha, order: .reverse) private var todosRegistros: [DiaRegistro]

    @State private var showingAddSheet = false
    @State private var selectedTipo: ComidaRegistro.TipoComida = .desayuno

    var registroHoy: DiaRegistro {
        let hoy = Calendar.current.startOfDay(for: Date())
        if let existente = todosRegistros.first(where: { Calendar.current.isDate($0.fecha, inSameDayAs: hoy) }) {
            return existente
        }
        let nuevo = DiaRegistro()
        modelContext.insert(nuevo)
        return nuevo
    }

    var comidasDelDia: [ComidaRegistro] {
        guard let data = registroHoy.comidasReales?.data(using: .utf8),
              let comidas = try? JSONDecoder().decode([ComidaRegistro].self, from: data) else {
            return []
        }
        return comidas.sorted { $0.hora < $1.hora }
    }

    var body: some View {
        NavigationStack {
            List {
                // Resumen del día
                Section {
                    resumenDelDia
                }

                // Comidas por tipo
                ForEach(ComidaRegistro.TipoComida.allCases, id: \.self) { tipo in
                    let comidasTipo = comidasDelDia.filter { $0.tipo == tipo }
                    if !comidasTipo.isEmpty {
                        Section(tipo.rawValue) {
                            ForEach(comidasTipo) { comida in
                                ComidaRegistradaRow(comida: comida)
                            }
                            .onDelete { indexSet in
                                deleteComidas(at: indexSet, tipo: tipo)
                            }
                        }
                    }
                }

                // Agregar comida
                Section {
                    ForEach(ComidaRegistro.TipoComida.allCases, id: \.self) { tipo in
                        Button {
                            selectedTipo = tipo
                            showingAddSheet = true
                        } label: {
                            Label("Agregar \(tipo.rawValue)", systemImage: "plus.circle")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Registro de Hoy")
            .sheet(isPresented: $showingAddSheet) {
                AddComidaSheet(tipo: selectedTipo, alimentos: alimentos.filter { $0.activo }) { comida in
                    addComida(comida)
                }
            }
        }
    }

    private var resumenDelDia: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Resumen")
                    .font(.headline)
                Spacer()
                Text(Date(), style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 20) {
                ResumenMacro(
                    label: "Calorías",
                    consumido: Int(registroHoy.caloriasConsumidas),
                    meta: Int(registroHoy.caloriasMeta),
                    color: .orange
                )

                ResumenMacro(
                    label: "Proteína",
                    consumido: Int(registroHoy.proteinaConsumida),
                    meta: Int(registroHoy.proteinaMeta),
                    unit: "g",
                    color: .red
                )
            }

            HStack(spacing: 20) {
                ResumenMacro(
                    label: "Carbos",
                    consumido: Int(registroHoy.carbohidratosConsumidos),
                    meta: nil,
                    unit: "g",
                    color: .blue
                )

                ResumenMacro(
                    label: "Grasa",
                    consumido: Int(registroHoy.grasaConsumida),
                    meta: nil,
                    unit: "g",
                    color: .yellow
                )
            }
        }
        .padding(.vertical, 8)
    }

    private func addComida(_ comida: ComidaRegistro) {
        var comidas = comidasDelDia
        comidas.append(comida)

        if let data = try? JSONEncoder().encode(comidas) {
            registroHoy.comidasReales = String(data: data, encoding: .utf8)
        }

        // Actualizar totales
        registroHoy.caloriasConsumidas += comida.calorias
        registroHoy.proteinaConsumida += comida.proteina
        registroHoy.carbohidratosConsumidos += comida.carbohidratos
        registroHoy.grasaConsumida += comida.grasa
    }

    private func deleteComidas(at offsets: IndexSet, tipo: ComidaRegistro.TipoComida) {
        var comidas = comidasDelDia
        let comidasTipo = comidas.filter { $0.tipo == tipo }

        for index in offsets {
            let comidaToDelete = comidasTipo[index]

            // Restar del total
            registroHoy.caloriasConsumidas -= comidaToDelete.calorias
            registroHoy.proteinaConsumida -= comidaToDelete.proteina
            registroHoy.carbohidratosConsumidos -= comidaToDelete.carbohidratos
            registroHoy.grasaConsumida -= comidaToDelete.grasa

            // Eliminar de la lista
            comidas.removeAll { $0.id == comidaToDelete.id }
        }

        if let data = try? JSONEncoder().encode(comidas) {
            registroHoy.comidasReales = String(data: data, encoding: .utf8)
        }
    }
}

// MARK: - Supporting Views

struct ResumenMacro: View {
    let label: String
    let consumido: Int
    let meta: Int?
    var unit: String = ""
    let color: Color

    var progress: Double? {
        guard let meta = meta, meta > 0 else { return nil }
        return Double(consumido) / Double(meta)
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)

            if let meta = meta {
                Text("\(consumido)/\(meta)\(unit)")
                    .font(.headline)
            } else {
                Text("\(consumido)\(unit)")
                    .font(.headline)
            }

            if let progress = progress {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color.opacity(0.2))

                        RoundedRectangle(cornerRadius: 4)
                            .fill(color)
                            .frame(width: geo.size.width * min(progress, 1))
                    }
                }
                .frame(height: 6)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct ComidaRegistradaRow: View {
    let comida: ComidaRegistro

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(comida.alimentoNombre)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Text("\(Int(comida.calorias)) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("\(String(format: "%.1f", comida.cantidad)) \(comida.unidad)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(comida.hora, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            HStack(spacing: 12) {
                MacroTag(label: "P", value: Int(comida.proteina), color: .red)
                MacroTag(label: "C", value: Int(comida.carbohidratos), color: .blue)
                MacroTag(label: "G", value: Int(comida.grasa), color: .yellow)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Comida Sheet

struct AddComidaSheet: View {
    @Environment(\.dismiss) private var dismiss

    let tipo: ComidaRegistro.TipoComida
    let alimentos: [Alimento]
    let onSave: (ComidaRegistro) -> Void

    @State private var selectedAlimento: Alimento?
    @State private var cantidad = "1"
    @State private var searchText = ""

    var filteredAlimentos: [Alimento] {
        if searchText.isEmpty {
            return alimentos
        }
        return alimentos.filter { $0.nombre.localizedCaseInsensitiveContains(searchText) }
    }

    var calculatedValues: (calorias: Double, proteina: Double, carbos: Double, grasa: Double) {
        guard let alimento = selectedAlimento,
              let cant = Double(cantidad) else {
            return (0, 0, 0, 0)
        }

        return (
            alimento.calorias * cant,
            alimento.proteina * cant,
            alimento.carbohidratos * cant,
            alimento.grasa * cant
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Selección de alimento
                List {
                    Section("Selecciona un alimento") {
                        ForEach(filteredAlimentos) { alimento in
                            Button {
                                selectedAlimento = alimento
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(alimento.nombre)
                                            .foregroundStyle(.primary)
                                        Text("\(Int(alimento.calorias)) kcal • P:\(Int(alimento.proteina))g")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    if selectedAlimento?.id == alimento.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.blue)
                                    }
                                }
                            }
                        }
                    }

                    if selectedAlimento != nil {
                        Section("Cantidad") {
                            HStack {
                                TextField("Cantidad", text: $cantidad)
                                    .keyboardType(.decimalPad)
                                    .frame(width: 80)

                                Text(selectedAlimento?.unidad ?? "porción")
                                    .foregroundStyle(.secondary)

                                Spacer()

                                Stepper("", value: Binding(
                                    get: { Double(cantidad) ?? 1 },
                                    set: { cantidad = String(format: "%.1f", $0) }
                                ), in: 0.5...20, step: 0.5)
                            }
                        }

                        Section("Valores calculados") {
                            HStack {
                                Text("Calorías")
                                Spacer()
                                Text("\(Int(calculatedValues.calorias)) kcal")
                                    .fontWeight(.semibold)
                            }

                            HStack {
                                Text("Proteína")
                                Spacer()
                                Text("\(Int(calculatedValues.proteina))g")
                            }

                            HStack {
                                Text("Carbohidratos")
                                Spacer()
                                Text("\(Int(calculatedValues.carbos))g")
                            }

                            HStack {
                                Text("Grasa")
                                Spacer()
                                Text("\(Int(calculatedValues.grasa))g")
                            }
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Buscar alimento")
            }
            .navigationTitle("Agregar \(tipo.rawValue)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        saveComida()
                    }
                    .disabled(selectedAlimento == nil)
                }
            }
        }
    }

    private func saveComida() {
        guard let alimento = selectedAlimento,
              let cant = Double(cantidad) else { return }

        let comida = ComidaRegistro(
            tipo: tipo,
            alimentoNombre: alimento.nombre,
            cantidad: cant,
            unidad: alimento.unidad,
            calorias: calculatedValues.calorias,
            proteina: calculatedValues.proteina,
            carbohidratos: calculatedValues.carbos,
            grasa: calculatedValues.grasa,
            hora: Date()
        )

        onSave(comida)
        dismiss()
    }
}

#Preview {
    RegistroComidaView()
}
