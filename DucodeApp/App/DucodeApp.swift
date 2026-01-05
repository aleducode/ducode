import SwiftUI
import SwiftData

@main
struct DucodeApp: App {
    @StateObject private var whoopService = WhoopService()
    @StateObject private var nutritionAI = NutritionAIService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(whoopService)
                .environmentObject(nutritionAI)
                .onOpenURL { url in
                    print("🔵 [OAuth] URL recibida: \(url)")
                    print("🔵 [OAuth] Scheme: \(url.scheme ?? "nil")")
                    print("🔵 [OAuth] Host: \(url.host ?? "nil")")
                    print("🔵 [OAuth] Path: \(url.path)")
                    print("🔵 [OAuth] Query: \(url.query ?? "nil")")

                    if url.scheme == "ducode" {
                        Task {
                            print("🟢 [OAuth] Procesando callback...")
                            await whoopService.handleOAuthCallback(url: url)
                        }
                    } else {
                        print("🔴 [OAuth] Scheme no coincide")
                    }
                }
        }
        .modelContainer(for: [Alimento.self, Objetivo.self, DiaRegistro.self])
    }
}
