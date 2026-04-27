import SwiftUI

struct OnboardingHealthStep: View {
    @ObservedObject var state: OnboardingState
    @EnvironmentObject var healthKit: HealthKitService

    @State private var iconPulse = false
    @State private var requestInFlight = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 8)

                    ZStack {
                        Circle()
                            .fill(LinearGradient(
                                colors: [.pink.opacity(0.2), .red.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 140, height: 140)
                            .scaleEffect(iconPulse ? 1.05 : 1)

                        Image(systemName: "heart.text.square.fill")
                            .font(.system(size: 64, weight: .bold))
                            .foregroundStyle(.white, .pink)
                            .symbolEffect(.bounce, options: .repeat(.continuous), value: iconPulse)
                    }
                    .padding(.top, 16)

                    VStack(spacing: 8) {
                        Text("Conecta Apple Health")
                            .font(.title.bold())
                            .multilineTextAlignment(.center)

                        Text("Tu vista 360° de salud. Combinamos lo que ya tienes en tu iPhone y Apple Watch con tus datos de Whoop.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    VStack(spacing: 12) {
                        benefitRow(icon: "scalemass.fill", color: .blue, title: "Peso y composición corporal", desc: "Auto-actualiza tu objetivo cuando te peses")
                        benefitRow(icon: "figure.walk", color: .green, title: "Pasos y calorías activas", desc: "Para ajustar tu plan según tu día real")
                        benefitRow(icon: "bed.double.fill", color: .indigo, title: "Sueño y vitales", desc: "Sueño anoche, HRV, ritmo cardíaco en reposo")
                        benefitRow(icon: "figure.strengthtraining.traditional", color: .orange, title: "Entrenamientos", desc: "De Apple Watch o cualquier app fitness")
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)

                    Text("iOS te pedirá permiso para cada categoría. Puedes elegir qué compartir.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 8)

                    Color.clear.frame(height: 24)
                }
            }

            VStack(spacing: 8) {
                OnboardingPrimaryButton(
                    title: requestInFlight ? "Solicitando…" : "Conectar Apple Health",
                    icon: "checkmark.shield.fill",
                    isLoading: requestInFlight
                ) {
                    Task { await connect() }
                }

                OnboardingSecondaryButton(title: "Saltar este paso") {
                    state.advance()
                }
                .padding(.bottom, 16)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                iconPulse = true
            }
        }
    }

    private func benefitRow(icon: String, color: Color, title: String, desc: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    @MainActor
    private func connect() async {
        requestInFlight = true
        let granted = await healthKit.requestAuthorization()
        if granted {
            await healthKit.refreshAll()
            // Pre-fill objetivo si tenemos peso/altura
            if let kg = healthKit.summary.weightKg, kg > 30 {
                state.pesoActual = kg
                state.pesoMeta = kg
            }
            if let cm = healthKit.summary.heightCm, cm > 100 {
                state.altura = cm
            }
        }
        requestInFlight = false
        state.advance()
    }
}
