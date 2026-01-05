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

            RegistroComidaView()
                .tag(1)
                .tabItem {
                    Image(systemName: "fork.knife")
                    Text("Registro")
                }

            InventarioView()
                .tag(2)
                .tabItem {
                    Image(systemName: "carrot")
                    Text("Alimentos")
                }

            ObjetivoView()
                .tag(3)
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
}
