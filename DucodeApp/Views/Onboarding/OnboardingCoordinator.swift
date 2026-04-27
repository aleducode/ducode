import SwiftUI
import SwiftData

enum OnboardingStep: Int, CaseIterable {
    case welcome
    case health
    case objetivo
    case preferences
    case inventario
    case generating

    var label: String {
        switch self {
        case .welcome: return "Bienvenida"
        case .health: return "Apple Health"
        case .objetivo: return "Tu objetivo"
        case .preferences: return "Tus preferencias"
        case .inventario: return "Tu nevera"
        case .generating: return "Tu primer plan"
        }
    }

    var stepNumber: Int { rawValue + 1 }
    var totalSteps: Int { OnboardingStep.allCases.count }
    var progress: Double { Double(stepNumber) / Double(totalSteps) }
    var stepLabel: String { "Paso \(stepNumber) de \(totalSteps) · \(label)" }
}

@MainActor
final class OnboardingState: ObservableObject {
    @Published var step: OnboardingStep = .welcome

    // Objetivo
    @Published var tipoObjetivo: TipoObjetivo = .mantenimiento
    @Published var pesoActual: Double = 75
    @Published var pesoMeta: Double = 75
    @Published var altura: Double = 175
    @Published var edad: Double = 30
    @Published var nivelActividad: Double = 1.55

    // Preferences
    @Published var cuisines: Set<Cuisine> = [.sinPreferencia]
    @Published var dietary: Set<DietaryRestriction> = []
    @Published var allergies: String = ""
    @Published var dislikes: String = ""
    @Published var extraNotes: String = ""

    // Inventory
    @Published var alimentosSeleccionados: Set<String> = []

    func advance() {
        guard let next = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        withAnimation(.smooth(duration: 0.4)) {
            step = next
        }
    }

    func back() {
        guard let prev = OnboardingStep(rawValue: step.rawValue - 1) else { return }
        withAnimation(.smooth(duration: 0.4)) {
            step = prev
        }
    }
}

struct OnboardingCoordinator: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var whoopService: WhoopService
    @EnvironmentObject var nutritionAI: NutritionAIService
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @StateObject private var state = OnboardingState()

    var body: some View {
        VStack(spacing: 0) {
            if state.step != .welcome && state.step != .generating {
                HStack {
                    if state.step.rawValue > 1 {
                        Button {
                            state.back()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                        }
                    } else {
                        Color.clear.frame(width: 36, height: 36)
                    }
                    Spacer()
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    Spacer()
                    Color.clear.frame(width: 36, height: 36)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                OnboardingProgressBar(progress: state.step.progress, stepLabel: state.step.stepLabel)
                    .padding(.horizontal, 24)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
            }

            ZStack {
                switch state.step {
                case .welcome:
                    OnboardingWelcomeView(state: state)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.95)),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                case .health:
                    OnboardingHealthStep(state: state)
                        .transition(slideTransition())
                case .objetivo:
                    OnboardingObjetivoStep(state: state)
                        .transition(slideTransition())
                case .preferences:
                    OnboardingPreferencesStep(state: state)
                        .transition(slideTransition())
                case .inventario:
                    OnboardingInventarioStep(state: state)
                        .transition(slideTransition())
                case .generating:
                    OnboardingGeneratingStep(
                        state: state,
                        onComplete: { complete() }
                    )
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.95)),
                        removal: .opacity
                    ))
                }
            }
        }
        .background(Color(.systemBackground))
    }

    private func slideTransition() -> AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }

    private func complete() {
        hasCompletedOnboarding = true
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: Alimento.self, Objetivo.self, DiaRegistro.self, WhoopDailySnapshot.self, UserPreferences.self,
        configurations: config
    )
    return OnboardingCoordinator()
        .modelContainer(container)
        .environmentObject(WhoopService())
        .environmentObject(NutritionAIService())
}
