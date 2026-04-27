import SwiftUI

struct OnboardingWelcomeView: View {
    @ObservedObject var state: OnboardingState
    @EnvironmentObject var whoopService: WhoopService
    @State private var heroVisible = false
    @State private var contentVisible = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Hero
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.12))
                        .frame(width: 160, height: 160)
                        .scaleEffect(heroVisible ? 1 : 0.8)

                    Circle()
                        .fill(Color.orange.opacity(0.18))
                        .frame(width: 120, height: 120)
                        .scaleEffect(heroVisible ? 1 : 0.6)

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 80, weight: .bold))
                        .foregroundStyle(.white, .orange)
                        .symbolEffect(.bounce, value: heroVisible)
                        .scaleEffect(heroVisible ? 1 : 0.3)
                }
                .opacity(heroVisible ? 1 : 0)

                VStack(spacing: 8) {
                    if let user = whoopService.currentUser {
                        Text("¡Hola, \(user.firstName)!")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                    } else {
                        Text("¡Bienvenido!")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                    }
                    Text("Tu Whoop está conectado")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .opacity(contentVisible ? 1 : 0)
                .offset(y: contentVisible ? 0 : 12)
            }

            Spacer()

            // Metrics card
            if whoopService.isAuthenticated && whoopService.recoveryPercentage > 0 {
                metricsCard
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                    .opacity(contentVisible ? 1 : 0)
                    .offset(y: contentVisible ? 0 : 16)
            }

            // Description
            Text("En 3 pasos rápidos vamos a personalizar tu app: tu objetivo, tus preferencias de comida y tu nevera. Después generamos tu primer plan.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
                .opacity(contentVisible ? 1 : 0)

            OnboardingPrimaryButton(title: "Empecemos") {
                state.advance()
            }
            .opacity(contentVisible ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.1)) {
                heroVisible = true
            }
            withAnimation(.smooth(duration: 0.5).delay(0.4)) {
                contentVisible = true
            }
        }
    }

    private var metricsCard: some View {
        HStack(spacing: 16) {
            metricItem(
                value: "\(Int(whoopService.recoveryPercentage))%",
                label: "Recovery",
                color: recoveryColor
            )
            Divider().frame(height: 36)
            metricItem(
                value: String(format: "%.1f", whoopService.strainScore),
                label: "Strain",
                color: .orange
            )
            Divider().frame(height: 36)
            metricItem(
                value: String(format: "%.1fh", whoopService.sleepHours),
                label: "Sueño",
                color: .indigo
            )
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func metricItem(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var recoveryColor: Color {
        let r = whoopService.recoveryPercentage
        if r >= 67 { return .green }
        if r >= 34 { return .yellow }
        return .red
    }
}
