import SwiftUI

struct OnboardingObjetivoStep: View {
    @ObservedObject var state: OnboardingState

    private let actividades: [(Double, String, String)] = [
        (1.2, "Sedentario", "Poco o nada de ejercicio"),
        (1.375, "Ligero", "1-3 días por semana"),
        (1.55, "Moderado", "3-5 días por semana"),
        (1.725, "Activo", "6-7 días por semana"),
        (1.9, "Muy activo", "Atleta, doble entreno")
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    OnboardingStepHeader(
                        title: "¿Cuál es tu objetivo?",
                        subtitle: "Esto nos ayuda a calcular tus calorías y macros diarios."
                    )

                    // Tipo de objetivo
                    VStack(alignment: .leading, spacing: 12) {
                        Text("OBJETIVO")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        VStack(spacing: 8) {
                            ForEach(TipoObjetivo.allCases, id: \.self) { tipo in
                                objetivoRow(tipo)
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    // Antropometría
                    VStack(alignment: .leading, spacing: 12) {
                        Text("TUS DATOS")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        VStack(spacing: 12) {
                            OnboardingStepperField(title: "Peso actual", unit: "kg", value: $state.pesoActual, range: 30...200, step: 0.5)
                            OnboardingStepperField(title: "Peso meta", unit: "kg", value: $state.pesoMeta, range: 30...200, step: 0.5)
                            OnboardingStepperField(title: "Altura", unit: "cm", value: $state.altura, range: 120...220, step: 1)
                            OnboardingStepperField(title: "Edad", unit: "años", value: $state.edad, range: 14...90, step: 1)
                        }
                        .padding(.horizontal, 24)
                    }

                    // Nivel de actividad
                    VStack(alignment: .leading, spacing: 12) {
                        Text("NIVEL DE ACTIVIDAD")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        VStack(spacing: 8) {
                            ForEach(actividades, id: \.0) { (value, name, desc) in
                                actividadRow(value: value, name: name, desc: desc)
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    // Resumen calculado
                    resumenCard
                        .padding(.horizontal, 24)

                    Color.clear.frame(height: 12)
                }
                .padding(.top, 16)
            }

            OnboardingPrimaryButton(title: "Siguiente") {
                state.advance()
            }
        }
    }

    private func objetivoRow(_ tipo: TipoObjetivo) -> some View {
        let selected = state.tipoObjetivo == tipo
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.smooth(duration: 0.25)) {
                state.tipoObjetivo = tipo
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: iconFor(tipo))
                    .font(.title3)
                    .foregroundStyle(selected ? .white : .orange)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(tipo.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected ? .white : .primary)
                    Text(tipo.descripcion)
                        .font(.caption)
                        .foregroundStyle(selected ? .white.opacity(0.9) : .secondary)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.white)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(selected ? Color.orange : Color(.secondarySystemGroupedBackground))
            )
        }
        .buttonStyle(.plain)
    }

    private func iconFor(_ tipo: TipoObjetivo) -> String {
        switch tipo {
        case .perdida: return "arrow.down.circle.fill"
        case .mantenimiento: return "equal.circle.fill"
        case .ganancia: return "arrow.up.circle.fill"
        }
    }

    private func actividadRow(value: Double, name: String, desc: String) -> some View {
        let selected = abs(state.nivelActividad - value) < 0.01
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.smooth(duration: 0.25)) {
                state.nivelActividad = value
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected ? .white : .primary)
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(selected ? .white.opacity(0.9) : .secondary)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(selected ? Color.orange : Color(.secondarySystemGroupedBackground))
            )
        }
        .buttonStyle(.plain)
    }

    private var resumenCard: some View {
        let tmb = (10 * state.pesoActual) + (6.25 * state.altura) - (5 * state.edad) + 5
        let tdee = tmb * state.nivelActividad
        let calorias = tdee + state.tipoObjetivo.ajusteCaloricoBase
        let proteina = state.pesoActual * 2.0

        return HStack(spacing: 12) {
            VStack(spacing: 4) {
                Text("\(Int(calorias))")
                    .font(.title2.bold())
                    .contentTransition(.numericText())
                    .foregroundStyle(.orange)
                Text("kcal/día")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            Divider().frame(height: 36)

            VStack(spacing: 4) {
                Text("\(Int(proteina))g")
                    .font(.title2.bold())
                    .contentTransition(.numericText())
                    .foregroundStyle(.red)
                Text("proteína")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .animation(.smooth, value: calorias)
        .animation(.smooth, value: proteina)
    }
}
