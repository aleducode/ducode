import SwiftUI

struct IntroView: View {
    @Binding var hasSeenIntro: Bool
    @State private var page: Int = 0
    @State private var animateBackground = false

    var body: some View {
        ZStack {
            animatedBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $page) {
                    WelcomePage().tag(0)
                    CreatorPage().tag(1)
                    PrivacyPage().tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .indexViewStyle(.page(backgroundDisplayMode: .never))

                pageIndicators
                    .padding(.bottom, 16)

                bottomButton
                    .padding(.bottom, 16)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                animateBackground.toggle()
            }
        }
    }

    private var animatedBackground: some View {
        LinearGradient(
            colors: [
                Color.orange.opacity(animateBackground ? 0.18 : 0.10),
                Color.pink.opacity(animateBackground ? 0.10 : 0.18),
                Color.purple.opacity(animateBackground ? 0.14 : 0.06)
            ],
            startPoint: animateBackground ? .topLeading : .bottomTrailing,
            endPoint: animateBackground ? .bottomTrailing : .topLeading
        )
    }

    private var pageIndicators: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(page == i ? Color.orange : Color.gray.opacity(0.3))
                    .frame(width: page == i ? 24 : 8, height: 8)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
            }
        }
    }

    private var bottomButton: some View {
        HStack(spacing: 12) {
            if page < 2 {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    finish()
                } label: {
                    Text("Saltar")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                }

                Spacer()

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    withAnimation(.smooth(duration: 0.4)) {
                        page = min(page + 1, 2)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text("Siguiente")
                            .font(.subheadline.weight(.semibold))
                        Image(systemName: "arrow.right")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Color.orange))
                }
            } else {
                Button {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    finish()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "sparkles")
                            .font(.subheadline.weight(.bold))
                        Text("Comenzar")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        Capsule().fill(
                            LinearGradient(
                                colors: [.orange, .pink],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    )
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private func finish() {
        withAnimation(.smooth(duration: 0.3)) {
            hasSeenIntro = true
        }
    }
}

// MARK: - Page 1: Welcome

private struct WelcomePage: View {
    @State private var heroVisible = false
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [.orange.opacity(0.5 - Double(i) * 0.13), .pink.opacity(0.4 - Double(i) * 0.13)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: 140 + CGFloat(i * 50), height: 140 + CGFloat(i * 50))
                        .scaleEffect(pulse ? 1.06 : 1)
                        .opacity(pulse ? 0.5 : 1)
                        .animation(
                            .easeInOut(duration: 2.0)
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.25),
                            value: pulse
                        )
                }

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.orange, .pink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 130, height: 130)
                    .shadow(color: .orange.opacity(0.4), radius: 20, y: 8)
                    .scaleEffect(heroVisible ? 1 : 0.6)

                Image(systemName: "sparkles")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white)
                    .symbolEffect(.bounce, options: .repeat(.continuous), value: heroVisible)
                    .scaleEffect(heroVisible ? 1 : 0.4)
            }

            Spacer().frame(height: 20)

            VStack(spacing: 12) {
                Text("Bienvenido a")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .opacity(heroVisible ? 1 : 0)

                Text("Ducode")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .pink],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .opacity(heroVisible ? 1 : 0)
                    .offset(y: heroVisible ? 0 : 12)

                Text("Tu coach de salud y nutrición personal")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 6)
                    .opacity(heroVisible ? 1 : 0)
                    .offset(y: heroVisible ? 0 : 16)
            }

            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.65).delay(0.1)) {
                heroVisible = true
            }
            pulse = true
        }
    }
}

// MARK: - Page 2: Creator

private struct CreatorPage: View {
    @State private var avatarVisible = false
    @State private var wave = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.purple.opacity(0.25), .blue.opacity(0.20)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 180, height: 180)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 130, height: 130)
                    .shadow(color: .purple.opacity(0.4), radius: 18, y: 8)
                    .scaleEffect(avatarVisible ? 1 : 0.6)

                Text("AD")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .scaleEffect(avatarVisible ? 1 : 0.5)

                // Floating wave emoji
                Text("👋")
                    .font(.system(size: 44))
                    .offset(x: 70, y: -65)
                    .rotationEffect(.degrees(wave ? -15 : 15))
                    .scaleEffect(avatarVisible ? 1 : 0.3)
                    .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: wave)
            }

            Spacer().frame(height: 20)

            VStack(spacing: 12) {
                Text("Hola, soy Alejandro Duque")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                    .opacity(avatarVisible ? 1 : 0)
                    .offset(y: avatarVisible ? 0 : 12)

                Text("Esta es una app **personal**, no comercial.")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .opacity(avatarVisible ? 1 : 0)
                    .offset(y: avatarVisible ? 0 : 16)

                Text("La construí porque la necesitaba — un coach inteligente que combine Whoop, Apple Health y comida real, sin servidores intermediarios.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 4)
                    .opacity(avatarVisible ? 1 : 0)
            }

            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.65).delay(0.1)) {
                avatarVisible = true
            }
            wave = true
        }
    }
}

// MARK: - Page 3: Privacy

private struct PrivacyPage: View {
    @State private var shieldVisible = false
    @State private var bulletsVisible = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.green.opacity(0.25), .mint.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 180, height: 180)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.green, .mint],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 130, height: 130)
                    .shadow(color: .green.opacity(0.35), radius: 18, y: 8)
                    .scaleEffect(shieldVisible ? 1 : 0.6)

                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white)
                    .symbolEffect(.bounce, value: shieldVisible)
                    .scaleEffect(shieldVisible ? 1 : 0.4)
            }

            Spacer().frame(height: 12)

            VStack(spacing: 16) {
                Text("Tus datos nunca salen de tu iPhone")
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .opacity(shieldVisible ? 1 : 0)
                    .offset(y: shieldVisible ? 0 : 16)

                VStack(alignment: .leading, spacing: 14) {
                    privacyBullet(
                        icon: "apple.terminal.fill",
                        color: .blue,
                        title: "Procesamiento local",
                        desc: "Apple Intelligence corre 100% on-device"
                    )
                    privacyBullet(
                        icon: "server.rack",
                        color: .red,
                        title: "Cero servidores propios",
                        desc: "No subimos nada a la nube"
                    )
                    privacyBullet(
                        icon: "eye.slash.fill",
                        color: .indigo,
                        title: "Sin analítica ni terceros",
                        desc: "Whoop y Apple Health solo se usan localmente"
                    )
                }
                .padding(.horizontal, 28)
                .opacity(bulletsVisible ? 1 : 0)
                .offset(y: bulletsVisible ? 0 : 20)
            }

            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.65).delay(0.1)) {
                shieldVisible = true
            }
            withAnimation(.smooth(duration: 0.6).delay(0.5)) {
                bulletsVisible = true
            }
        }
    }

    private func privacyBullet(icon: String, color: Color, title: String, desc: String) -> some View {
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
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}

#Preview {
    IntroView(hasSeenIntro: .constant(false))
}
