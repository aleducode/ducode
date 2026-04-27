import SwiftUI
import SwiftData

struct CoachView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var coach: CoachChatService
    @EnvironmentObject var whoopService: WhoopService
    @EnvironmentObject var nutritionAI: NutritionAIService
    @EnvironmentObject var healthKit: HealthKitService
    @EnvironmentObject var syncService: WhoopSyncService

    @Query(sort: \ChatMessage.timestamp, order: .forward) private var messages: [ChatMessage]
    @Query(sort: \Objetivo.fechaCreacion, order: .reverse) private var objetivos: [Objetivo]
    @Query private var preferences: [UserPreferences]
    @Query private var alimentos: [Alimento]
    @Query(sort: \DiaRegistro.fecha, order: .reverse) private var registros: [DiaRegistro]
    @Query(sort: \WhoopDailySnapshot.date, order: .reverse) private var whoopSnapshots: [WhoopDailySnapshot]

    @AppStorage("selectedTab") private var selectedTab: Int = 0
    @State private var input: String = ""
    @State private var showResetAlert = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground).ignoresSafeArea()

                if !coach.isAvailable {
                    unavailableState
                } else if messages.isEmpty && !coach.isStreaming {
                    emptyState
                } else {
                    chatContent
                }
            }
            .navigationTitle("Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        inputFocused = false
                        withAnimation(.smooth(duration: 0.25)) {
                            selectedTab = 0
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.subheadline.weight(.semibold))
                            Text("Inicio")
                                .font(.subheadline)
                        }
                        .foregroundStyle(.orange)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !messages.isEmpty {
                        Button {
                            showResetAlert = true
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.subheadline)
                        }
                    }
                }
            }
            .alert("Borrar conversación", isPresented: $showResetAlert) {
                Button("Borrar", role: .destructive) { resetChat() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se eliminarán todos los mensajes. Coach empezará de nuevo con tu contexto actual.")
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button {
                        inputFocused = false
                    } label: {
                        Image(systemName: "keyboard.chevron.compact.down")
                            .font(.subheadline)
                    }
                }
            }
        }
        .onAppear {
            coach.refreshAvailability()
            coach.ensureSession(context: buildContext())
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 40)

                    ZStack {
                        Circle()
                            .fill(LinearGradient(
                                colors: [Color.orange.opacity(0.2), Color.pink.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 110, height: 110)

                        Image(systemName: "sparkles")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundStyle(LinearGradient(
                                colors: [.orange, .pink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .symbolEffect(.pulse, options: .repeat(.continuous))
                    }

                    VStack(spacing: 8) {
                        Text("Hola, soy tu Coach")
                            .font(.title.bold())
                        Text("Conozco tu Whoop, tu Apple Health, tu objetivo y tu plan. Pregúntame lo que sea.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    VStack(spacing: 8) {
                        Text("PRUEBA PREGUNTAR")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 8) {
                            ForEach(suggestions, id: \.self) { suggestion in
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    Task { await sendMessage(suggestion) }
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "sparkle")
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                        Text(suggestion)
                                            .font(.subheadline)
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                        Spacer()
                                        Image(systemName: "arrow.up.forward")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(.secondarySystemGroupedBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.top, 16)

                    Spacer(minLength: 16)
                }
            }

            inputBar
        }
    }

    private var suggestions: [String] {
        var s: [String] = ["¿Cómo estoy hoy?", "¿Qué debería comer ahora?"]
        if let r = recoveryToday(), r < 50 {
            s.append("Tengo recovery bajo, ¿qué hago?")
        } else {
            s.append("Hazme un workout para hoy")
        }
        s.append("Resumen de mi semana")
        return s
    }

    // MARK: - Chat content

    private var chatContent: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(messages) { msg in
                            ChatBubbleView(role: msg.role, content: msg.content)
                                .id(msg.id)
                        }
                        if coach.isStreaming {
                            ChatBubbleView(role: .assistant, content: coach.streamingText, isStreaming: true)
                                .id("streaming")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: messages.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: coach.streamingText) { _, _ in
                    scrollToBottom(proxy)
                }
                .onAppear { scrollToBottom(proxy, animated: false) }
            }

            inputBar
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        let target: AnyHashable
        if coach.isStreaming {
            target = "streaming"
        } else if let last = messages.last {
            target = last.id
        } else {
            return
        }
        if animated {
            withAnimation(.smooth(duration: 0.25)) {
                proxy.scrollTo(target, anchor: .bottom)
            }
        } else {
            proxy.scrollTo(target, anchor: .bottom)
        }
    }

    // MARK: - Input bar

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Pregúntame algo…", text: $input, axis: .vertical)
                .font(.subheadline)
                .lineLimit(1...5)
                .focused($inputFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 22))

            Button {
                let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                input = ""
                inputFocused = false
                Task { await sendMessage(text) }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle().fill(input.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray.opacity(0.4) : Color.orange)
                    )
            }
            .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty || coach.isStreaming)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Unavailable state

    private var unavailableState: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles.slash")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("Apple Intelligence no disponible")
                .font(.headline)
            Text(coach.availabilityMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Reintentar") { coach.refreshAvailability() }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
        }
    }

    // MARK: - Actions

    @MainActor
    private func sendMessage(_ text: String) async {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        // Persist user message
        let userMsg = ChatMessage(role: .user, content: text)
        modelContext.insert(userMsg)
        try? modelContext.save()

        do {
            let response = try await coach.send(text, context: buildContext())
            let assistantMsg = ChatMessage(role: .assistant, content: response)
            modelContext.insert(assistantMsg)
            try? modelContext.save()
        } catch {
            let errMsg = ChatMessage(role: .assistant, content: "⚠️ \(error.localizedDescription)")
            modelContext.insert(errMsg)
            try? modelContext.save()
        }
    }

    private func resetChat() {
        for m in messages { modelContext.delete(m) }
        try? modelContext.save()
        coach.resetConversation(context: buildContext())
    }

    // MARK: - Context

    private func buildContext() -> CoachContext {
        let snapshot = whoopSnapshots.first

        let ultimasComidasFlat: [String] = registros.prefix(3).flatMap { reg -> [String] in
            guard let json = reg.comidasReales,
                  let data = json.data(using: .utf8),
                  let comidas = try? JSONDecoder().decode([ComidaRegistro].self, from: data) else { return [] }
            return comidas.prefix(3).map { "\($0.tipo.rawValue): \($0.alimentoNombre) (\(Int($0.calorias))kcal)" }
        }

        let recovery = whoopService.recoveryPercentage > 0
            ? whoopService.recoveryPercentage
            : snapshot?.recoveryScore
        let strain = whoopService.strainScore > 0
            ? whoopService.strainScore
            : snapshot?.strain
        let sleep = whoopService.sleepHours > 0
            ? whoopService.sleepHours
            : snapshot?.sleepHours
        let hrv = whoopService.hrvValue > 0
            ? whoopService.hrvValue
            : snapshot?.hrvRmssd

        return CoachContext(
            userName: whoopService.currentUser?.firstName,
            objetivo: objetivos.first(where: { $0.activo }),
            preferences: preferences.first,
            recoveryScore: recovery,
            strainScore: strain,
            sleepHours: sleep,
            hrv: hrv,
            weeklyAnalytics: syncService.weeklyAnalytics,
            healthSummary: healthKit.summary.hasAnyData ? healthKit.summary : nil,
            currentPlan: nutritionAI.currentPlan,
            totalAlimentos: alimentos.count,
            ultimasComidas: ultimasComidasFlat
        )
    }

    private func recoveryToday() -> Double? {
        if whoopService.recoveryPercentage > 0 { return whoopService.recoveryPercentage }
        return whoopSnapshots.first?.recoveryScore
    }
}
