import SwiftUI
import SwiftData

struct ObjetivoView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Objetivo.fechaCreacion, order: .reverse) private var objetivos: [Objetivo]

    @State private var showingEditSheet = false

    var objetivoActual: Objetivo? {
        objetivos.first { $0.activo }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let objetivo = objetivoActual {
                        objetivoCard(objetivo)
                        calculosCard(objetivo)
                    } else {
                        emptyState
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .navigationTitle("Mi Objetivo")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Image(systemName: objetivoActual == nil ? "plus" : "pencil")
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                EditObjetivoSheet(objetivo: objetivoActual)
            }
        }
    }

    private func objetivoCard(_ objetivo: Objetivo) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(objetivo.tipo.rawValue)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(objetivo.tipo.descripcion)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                tipoIcon(objetivo.tipo)
            }

            Divider()

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                DataRow(label: "Peso actual", value: "\(String(format: "%.1f", objetivo.pesoActual)) kg")
                DataRow(label: "Peso meta", value: "\(String(format: "%.1f", objetivo.pesoMeta)) kg")
                DataRow(label: "Altura", value: "\(Int(objetivo.altura)) cm")
                DataRow(label: "Edad", value: "\(objetivo.edad) años")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func calculosCard(_ objetivo: Objetivo) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Cálculos")
                .font(.headline)

            VStack(spacing: 12) {
                CalculoRow(
                    label: "TMB (Metabolismo Basal)",
                    value: "\(Int(objetivo.tmb)) kcal",
                    info: "Calorías que quema tu cuerpo en reposo"
                )

                CalculoRow(
                    label: "TDEE (Gasto Total)",
                    value: "\(Int(objetivo.tdee)) kcal",
                    info: "TMB × nivel de actividad (\(String(format: "%.2f", objetivo.nivelActividad)))"
                )

                Divider()

                CalculoRow(
                    label: "Calorías Objetivo",
                    value: "\(Int(objetivo.caloriasObjetivo)) kcal",
                    info: "TDEE \(objetivo.tipo.ajusteCaloricoBase >= 0 ? "+" : "")\(Int(objetivo.tipo.ajusteCaloricoBase)) kcal",
                    highlight: true
                )

                CalculoRow(
                    label: "Proteína Objetivo",
                    value: "\(Int(objetivo.proteinaObjetivo))g",
                    info: "\(String(format: "%.1f", objetivo.proteinaPorKg))g × \(String(format: "%.1f", objetivo.pesoActual))kg",
                    highlight: true
                )
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "target")
                .font(.system(size: 50))
                .foregroundStyle(.blue)

            Text("Configura tu objetivo")
                .font(.headline)

            Text("Define tu meta para recibir recomendaciones personalizadas de nutrición")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Configurar") {
                showingEditSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    @ViewBuilder
    private func tipoIcon(_ tipo: TipoObjetivo) -> some View {
        let (icon, color): (String, Color) = {
            switch tipo {
            case .perdida: return ("arrow.down.circle.fill", .red)
            case .mantenimiento: return ("equal.circle.fill", .blue)
            case .ganancia: return ("arrow.up.circle.fill", .green)
            }
        }()

        Image(systemName: icon)
            .font(.system(size: 40))
            .foregroundStyle(color)
    }
}

// MARK: - Supporting Views

struct DataRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
        }
    }
}

struct CalculoRow: View {
    let label: String
    let value: String
    let info: String
    var highlight: Bool = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)
                    .fontWeight(highlight ? .semibold : .regular)
                Text(info)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(value)
                .font(.headline)
                .foregroundStyle(highlight ? .blue : .primary)
        }
    }
}

// MARK: - Edit Sheet

struct EditObjetivoSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let objetivo: Objetivo?

    @State private var tipo: TipoObjetivo = .mantenimiento
    @State private var pesoActual = "75"
    @State private var pesoMeta = "75"
    @State private var altura = "175"
    @State private var edad = "30"
    @State private var nivelActividad = 1.55
    @State private var proteinaPorKg = 2.0

    let nivelesActividad: [(String, Double)] = [
        ("Sedentario (poco ejercicio)", 1.2),
        ("Ligero (1-3 días/semana)", 1.375),
        ("Moderado (3-5 días/semana)", 1.55),
        ("Activo (6-7 días/semana)", 1.725),
        ("Muy activo (2x día)", 1.9)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Objetivo") {
                    Picker("Tipo", selection: $tipo) {
                        ForEach(TipoObjetivo.allCases, id: \.self) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                }

                Section("Medidas") {
                    HStack {
                        Text("Peso actual")
                        Spacer()
                        TextField("kg", text: $pesoActual)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("kg")
                    }

                    HStack {
                        Text("Peso meta")
                        Spacer()
                        TextField("kg", text: $pesoMeta)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("kg")
                    }

                    HStack {
                        Text("Altura")
                        Spacer()
                        TextField("cm", text: $altura)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("cm")
                    }

                    HStack {
                        Text("Edad")
                        Spacer()
                        TextField("años", text: $edad)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("años")
                    }
                }

                Section("Actividad") {
                    Picker("Nivel de actividad", selection: $nivelActividad) {
                        ForEach(nivelesActividad, id: \.1) { nivel in
                            Text(nivel.0).tag(nivel.1)
                        }
                    }
                }

                Section("Proteína") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Proteína por kg")
                            Spacer()
                            Text("\(String(format: "%.1f", proteinaPorKg)) g/kg")
                        }
                        Slider(value: $proteinaPorKg, in: 1.0...3.0, step: 0.1)

                        Text("Recomendado: 1.6-2.2g/kg para ganancia muscular")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(objetivo == nil ? "Nuevo Objetivo" : "Editar Objetivo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                }
            }
            .onAppear {
                if let obj = objetivo {
                    tipo = obj.tipo
                    pesoActual = String(obj.pesoActual)
                    pesoMeta = String(obj.pesoMeta)
                    altura = String(Int(obj.altura))
                    edad = String(obj.edad)
                    nivelActividad = obj.nivelActividad
                    proteinaPorKg = obj.proteinaPorKg
                }
            }
        }
    }

    private func save() {
        if let obj = objetivo {
            // Update existing
            obj.tipo = tipo
            obj.pesoActual = Double(pesoActual) ?? 75
            obj.pesoMeta = Double(pesoMeta) ?? 75
            obj.altura = Double(altura) ?? 175
            obj.edad = Int(edad) ?? 30
            obj.nivelActividad = nivelActividad
            obj.proteinaPorKg = proteinaPorKg
        } else {
            // Create new
            let nuevo = Objetivo(
                tipo: tipo,
                pesoActual: Double(pesoActual) ?? 75,
                pesoMeta: Double(pesoMeta) ?? 75,
                altura: Double(altura) ?? 175,
                edad: Int(edad) ?? 30,
                nivelActividad: nivelActividad,
                proteinaPorKg: proteinaPorKg
            )
            modelContext.insert(nuevo)
        }
        dismiss()
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Alimento.self, Objetivo.self, DiaRegistro.self, configurations: config)
    
    return ObjetivoView()
        .modelContainer(container)
}
