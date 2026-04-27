import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var whoopService: WhoopService
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("hasSeenIntro") private var hasSeenIntro = false

    @Query private var objetivos: [Objetivo]
    @AppStorage("selectedTab") private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tag(0)
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Inicio")
                }

            CoachView()
                .tag(1)
                .tabItem {
                    Image(systemName: "sparkles")
                    Text("Coach")
                }

            WhoopHistoryView()
                .tag(2)
                .tabItem {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                    Text("Historial")
                }

            PreferenciasComidaView()
                .tag(3)
                .tabItem {
                    Image(systemName: "fork.knife")
                    Text("Comidas")
                }

            ObjetivoView()
                .tag(4)
                .tabItem {
                    Image(systemName: "target")
                    Text("Objetivo")
                }
        }
        .tabViewStyle(.tabBarOnly)
        .tint(.orange)
        .fullScreenCover(isPresented: shouldShowIntro) {
            IntroView(hasSeenIntro: $hasSeenIntro)
        }
        .fullScreenCover(isPresented: shouldShowOnboarding) {
            OnboardingCoordinator()
        }
        .onAppear {
            // Backfill: usuarios existentes con Objetivo configurado saltan el onboarding
            if !hasCompletedOnboarding && !objetivos.isEmpty {
                hasCompletedOnboarding = true
            }
            // Backfill: si ya pasaron por el onboarding viejo, no muestres intro retroactivamente
            if !hasSeenIntro && hasCompletedOnboarding {
                hasSeenIntro = true
            }
        }
    }

    private var shouldShowIntro: Binding<Bool> {
        Binding(
            get: { !hasSeenIntro },
            set: { _ in }
        )
    }

    private var shouldShowOnboarding: Binding<Bool> {
        Binding(
            get: { hasSeenIntro && whoopService.isAuthenticated && !hasCompletedOnboarding },
            set: { _ in }
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(WhoopService())
        .environmentObject(NutritionAIService())
        .environmentObject(WhoopSyncService())
}
