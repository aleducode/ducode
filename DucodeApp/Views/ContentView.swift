import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tag(0)
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Inicio")
                }

            WhoopHistoryView()
                .tag(1)
                .tabItem {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                    Text("Historial")
                }

            WorkoutsView()
                .tag(2)
                .tabItem {
                    Image(systemName: "figure.run")
                    Text("Workouts")
                }

            RegistroComidaView()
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
    }
}

#Preview {
    ContentView()
        .environmentObject(WhoopService())
        .environmentObject(NutritionAIService())
        .environmentObject(WhoopSyncService())
}
