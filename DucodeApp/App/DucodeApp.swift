import SwiftUI
import SwiftData
import BackgroundTasks

@main
struct DucodeApp: App {
    @StateObject private var whoopService = WhoopService()
    @StateObject private var nutritionAI = NutritionAIService()
    @StateObject private var syncService = WhoopSyncService()
    @StateObject private var healthKit = HealthKitService()
    @StateObject private var coach = CoachChatService()

    @Environment(\.scenePhase) private var scenePhase

    // Container compartido para toda la app
    let modelContainer: ModelContainer

    init() {
        // Registrar background tasks
        WhoopSyncService.registerBackgroundTasks()

        // Crear el container una sola vez
        do {
            modelContainer = try ModelContainer(for: Alimento.self, Objetivo.self, DiaRegistro.self, WhoopDailySnapshot.self, UserPreferences.self, ChatMessage.self)
            print("🟢 [App] ModelContainer creado exitosamente")
        } catch {
            fatalError("Error creando ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(whoopService)
                .environmentObject(nutritionAI)
                .environmentObject(syncService)
                .environmentObject(healthKit)
                .environmentObject(coach)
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
                .task {
                    // Configurar sync service con el contexto del container compartido
                    await configureAndSync()
                }
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { oldPhase, newPhase in
            if newPhase == .background {
                // Programar sync cuando la app va a background
                WhoopSyncService.scheduleBackgroundSync()
            }
        }
    }

    @MainActor
    private func configureAndSync() async {
        // Usar el context del container compartido
        let context = modelContainer.mainContext
        syncService.configure(modelContext: context, whoopService: whoopService)

        // Sync si está autenticado
        if whoopService.isAuthenticated {
            await syncService.onAppLaunch()
        }

        // Refresh HealthKit si ya pidió autorización
        if healthKit.hasRequestedAuthorization {
            await healthKit.refreshAll()
        }
    }
}
