import SwiftUI

struct OnboardingInventarioStep: View {
    @ObservedObject var state: OnboardingState

    private var sugerencias: [(String, Double, Double, Double, Double, String)] {
        Alimento.ejemplos.map { ($0.0, $0.1, $0.2, $0.3, $0.4, emojiFor($0.0)) }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    OnboardingStepHeader(
                        title: "¿Qué tienes en tu nevera?",
                        subtitle: "Opcional. Selecciona los que tengas para que prioricemos esos ingredientes."
                    )

                    VStack(spacing: 8) {
                        ForEach(sugerencias, id: \.0) { (nombre, p, c, g, kcal, emoji) in
                            alimentoRow(nombre: nombre, emoji: emoji, kcal: kcal, p: p, c: c, g: g)
                        }
                    }
                    .padding(.horizontal, 24)

                    HStack(spacing: 12) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.secondary)
                        Text("Si saltas este paso, generamos un plan con comida casera común.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)

                    Color.clear.frame(height: 16)
                }
                .padding(.top, 16)
            }

            VStack(spacing: 8) {
                OnboardingPrimaryButton(
                    title: state.alimentosSeleccionados.isEmpty ? "Saltar este paso" : "Listo, generar plan",
                    icon: state.alimentosSeleccionados.isEmpty ? nil : "sparkles"
                ) {
                    state.advance()
                }

                if !state.alimentosSeleccionados.isEmpty {
                    Text("\(state.alimentosSeleccionados.count) seleccionados")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)
                }
            }
        }
    }

    private func alimentoRow(nombre: String, emoji: String, kcal: Double, p: Double, c: Double, g: Double) -> some View {
        let selected = state.alimentosSeleccionados.contains(nombre)
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                if selected { state.alimentosSeleccionados.remove(nombre) }
                else { state.alimentosSeleccionados.insert(nombre) }
            }
        } label: {
            HStack(spacing: 14) {
                Text(emoji)
                    .font(.title2)
                    .frame(width: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(nombre)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected ? .white : .primary)
                    Text("\(Int(kcal)) kcal · P\(Int(p)) C\(Int(c)) G\(Int(g)) (por 100g)")
                        .font(.caption)
                        .foregroundStyle(selected ? .white.opacity(0.85) : .secondary)
                }

                Spacer()

                Image(systemName: selected ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title3)
                    .foregroundStyle(selected ? .white : .orange)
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

    private func emojiFor(_ nombre: String) -> String {
        let lower = nombre.lowercased()
        if lower.contains("pollo") { return "🍗" }
        if lower.contains("arroz") { return "🍚" }
        if lower.contains("huevo") { return "🥚" }
        if lower.contains("avena") { return "🥣" }
        if lower.contains("plátano") || lower.contains("platano") { return "🍌" }
        if lower.contains("aguacate") { return "🥑" }
        if lower.contains("atún") || lower.contains("atun") { return "🐟" }
        if lower.contains("pan") { return "🍞" }
        if lower.contains("leche") { return "🥛" }
        if lower.contains("whey") { return "💪" }
        return "🥗"
    }
}
