# Coach AI — Chat Conversacional On-Device

El Coach es un asistente personal de salud, nutrición y rendimiento que vive dentro de la app. Conversa contigo en lenguaje natural, conoce tu Whoop, tu Apple Health, tu objetivo, tus preferencias y tu plan actual, y responde con consejos específicos basados en tus datos reales.

**Procesamiento 100% on-device con Apple Intelligence.** Cero servidores, cero costos por mensaje, cero datos saliendo del dispositivo.

## Visión

```
                       ┌─────────────────────────┐
                       │  CoachView (SwiftUI)    │
                       │  • bubbles + streaming  │
                       │  • markdown render      │
                       │  • suggestion chips     │
                       └────────────┬────────────┘
                                    │ buildContext()
                                    ▼
                       ┌─────────────────────────┐
                       │  CoachContext           │
                       │  • objetivo             │
                       │  • preferencias         │
                       │  • Whoop hoy + semanal  │
                       │  • HealthSummary        │
                       │  • plan actual          │
                       │  • últimas comidas      │
                       └────────────┬────────────┘
                                    │
                                    ▼
                       ┌─────────────────────────┐
                       │  CoachChatService       │
                       │  • ensureSession        │
                       │  • send → streamResponse│
                       │  • resetConversation    │
                       └────────────┬────────────┘
                                    │
                                    ▼
                       ┌─────────────────────────┐
                       │  LanguageModelSession   │
                       │  (FoundationModels,     │
                       │   on-device)            │
                       └────────────┬────────────┘
                                    │
                                    ▼
                       ┌─────────────────────────┐
                       │  ChatMessage[] SwiftData│
                       │  (persistido por launch)│
                       └─────────────────────────┘
```

## Arquitectura

| Pieza                    | Archivo                                      | Responsabilidad                                   |
|--------------------------|----------------------------------------------|---------------------------------------------------|
| `CoachChatService`       | `Services/CoachChatService.swift`            | Wrapper de `LanguageModelSession`, system prompt  |
| `CoachContext`           | `Services/CoachChatService.swift`            | Bundle de datos del usuario para inyectar         |
| `ChatMessage` (`@Model`) | `Models/ChatMessage.swift`                   | Persistencia de la conversación (rol + texto)     |
| `CoachView`              | `Views/Coach/CoachView.swift`                | UI: bubbles, suggestion chips, input bar          |
| `ChatBubbleView`         | `Views/Coach/ChatBubbleView.swift`           | Render de bubbles + `TypingIndicator`             |
| `MarkdownText`           | `Views/Coach/MarkdownText.swift`             | Parser y renderer markdown ligero                 |

## Contexto inyectado al LLM

Cada vez que se invoca `coach.send(text, context:)`, la view construye un `CoachContext` con todo lo siguiente:

```swift
struct CoachContext {
    var userName: String?                         // del perfil de Whoop
    var objetivo: Objetivo?                       // tipo, peso, altura, edad, actividad, metas
    var preferences: UserPreferences?             // cocinas, dietary, allergies, dislikes, extraNotes
    var recoveryScore: Double?                    // hoy (live o snapshot)
    var strainScore: Double?
    var sleepHours: Double?
    var hrv: Double?
    var weeklyAnalytics: WhoopWeeklyAnalytics?    // promedios y tendencias 7 días
    var healthSummary: HealthSummary?             // bloque de Apple Health completo
    var currentPlan: PlanDiario?                  // plan generado por NutritionAI
    var totalAlimentos: Int = 0                   // count del inventario
    var ultimasComidas: [String] = []             // últimas 3 comidas registradas
}
```

El service usa este contexto para construir el `system prompt` (las "instructions" de la sesión).

### Origen de los datos

`CoachView.buildContext()` consulta directamente:

- `@Query objetivos` (SwiftData) → `objetivo`
- `@Query preferences` (SwiftData) → `preferences`
- `@EnvironmentObject whoopService` → live data (recovery, strain, hrv, sleep)
- `@Query whoopSnapshots` (SwiftData) → fallback si no hay live data
- `@EnvironmentObject syncService.weeklyAnalytics` → tendencias semanales
- `@EnvironmentObject healthKit.summary` → HealthSummary
- `@EnvironmentObject nutritionAI.currentPlan` → plan del día
- `@Query alimentos.count` → total inventario
- `@Query registros` (DiaRegistro) → JSON-decode las últimas 3 → `ultimasComidas`

Si algún dato no está disponible (Whoop sin conectar, HealthKit denegado, sin plan), el contexto correspondiente simplemente no se incluye en el system prompt.

## Streaming

```swift
// CoachChatService.swift
let stream = session.streamResponse(to: userMessage)
var lastText = ""
for try await partial in stream {
    let text = partial.content
    streamingText = text
    lastText = text
}
return lastText
```

`partial.content` es **el texto acumulado hasta ese momento**, no un delta. La view asigna directamente `streamingText` a un `ChatBubbleView` especial con `isStreaming: true` que se renderiza al final del scroll.

Cuando el stream termina, `lastText` es la respuesta final que se persiste como `ChatMessage(role: .assistant)` y `streamingText` se limpia.

### Fallback

Si `streamResponse` lanza un error (ej. interrupción de inferencia), hay fallback a la versión no-streaming:

```swift
catch {
    print("🟡 [Coach] Stream falló, usando respond: \(error)")
    let response = try await session.respond(to: userMessage)
    streamingText = response.content
    return response.content
}
```

## System prompt

Construido en `CoachChatService.buildInstructions(context:)`. Tiene 4 secciones:

### 1. Persona y reglas de estilo

```
Eres "Coach", un asistente personal de salud, nutrición y rendimiento.
Conoces profundamente al usuario porque tienes acceso a sus datos de Whoop,
Apple Health, su objetivo, sus preferencias alimenticias y su plan de comidas
actual.

TU ESTILO DE RESPUESTA (muy importante):
- Habla como un chat conversacional, NO como un documento ni un README.
- NO uses headers de markdown (nada de ###, ##, #, ni ** para títulos).
- NO escribas secciones tipo "Resumen:", "Conclusión:", "Recomendaciones:" — solo conversa.
- Texto fluido, frases cortas, máximo 1-2 párrafos breves por respuesta.
- Usa **negritas en línea** SOLO para resaltar 1-2 datos clave.
- Si necesitas enumerar 2-3 ideas, usa guiones simples (- punto uno).
- Cero emojis salvo que aporten claridad (💪 🔥 🌙 🥑 ✅), máximo 1 por mensaje.
- Responde en español con tono cercano y directo.

REGLAS DE CONTENIDO:
- Usa los datos reales del usuario para dar consejos específicos, no genéricos.
- Si no puedes saber algo, dilo honestamente.
- Sugiere acciones concretas con cantidades, tiempos o intensidades específicas.
- Si el recovery es bajo, prioriza descanso. Si es alto, motiva entrenamiento.
- Conoces nutrición, fisiología del ejercicio, recuperación, sueño y motivación.
```

### 2. Perfil del usuario

```
PERFIL DEL USUARIO:
- Nombre: <whoop firstName>
- Objetivo: <tipo>
- Peso actual: 76.4kg → Meta 73.0kg
- Altura: 178cm, edad: 32
- Meta calórica diaria: 2400 kcal
- Meta proteína diaria: 153g
- Nivel de actividad: Moderado (3-5 días/sem)
```

### 3. Preferencias (si existen)

```
PREFERENCIAS:
- Estilos de cocina favoritos: Colombiana, Mediterránea
- Restricciones dietéticas: Sin lácteos
- Alergias (NUNCA recomendar): maní, mariscos
- No le gusta: cilantro, brócoli
```

### 4. Estado dinámico

```
ESTADO ACTUAL (Whoop):
- Recovery: 72% (verde)
- Strain del día: 9.4
- Sueño anoche: 7.8h
- HRV: 68ms

HISTÓRICO 7 DÍAS:
- Promedio kcal quemadas: 2840 kcal/día
- Recovery promedio: 65% (➡️ estable)
- Strain promedio: 11.2 (📈 subiendo)
- Sueño promedio: 7.4h (➡️ estable)
- Entrenamientos: 4 en 4 de 7 días
- Tipos: Strength x2, Running x1, Cycling x1

DATOS DE APPLE HEALTH:
- Peso actual: 76.4kg, grasa 18.2%, masa magra 62.5kg
- Hoy: 8421 pasos, 412 kcal activas, 6.1km
- Vitales: RHR 54bpm, HRV 68ms, VO2max 48.1
- Workouts 7 días: 5 sesiones, 2840 kcal (Strength, Running, Cycling)

PLAN DE HOY:
- Resumen: Día de mantenimiento con buena recuperación
- 2400 kcal, 153g proteína
- Desayuno: Arepa con huevos y aguacate (520kcal, P28g)
- Almuerzo: Bandeja paisa light (780kcal, P55g)
- Snack: Yogurt griego con frutos rojos (200kcal, P18g)
- Cena: Pollo a la plancha con quinoa y verduras (650kcal, P52g)

INVENTARIO: el usuario tiene 12 alimentos registrados.

ÚLTIMAS COMIDAS REGISTRADAS:
- Desayuno: Avena con plátano (320kcal)
- Almuerzo: Arroz con pollo (640kcal)
- Snack: Whey protein (200kcal)
```

El bloque entero se envía como `instructions` al crear la `LanguageModelSession`. La conversación viene después como mensajes regulares (`session.streamResponse(to: userMessage)`).

## Multi-turn y refresh de sesión

```swift
func ensureSession(context: CoachContext) {
    let instructions = buildInstructions(context: context)
    if instructions != lastInstructions || session == nil {
        session = LanguageModelSession(instructions: instructions)
        lastInstructions = instructions
        print("🤖 [Coach] Nueva sesión con contexto fresco")
    }
}
```

La sesión se mantiene viva entre mensajes (Apple Intelligence trackea internamente el historial de turnos). Solo se recrea cuando las instructions cambian — es decir, cuando cambió algún dato del contexto del usuario (peso, recovery actualizado, plan nuevo, etc).

Ventajas:

- El usuario puede tener una conversación larga sin perder el hilo.
- Si pasan horas y los datos cambian, la próxima pregunta se contesta con contexto fresco automáticamente.
- No se duplica el costo de inferencia: el system prompt va solo una vez por sesión.

## Persistencia: ChatMessage SwiftData

Cada mensaje (de usuario o del asistente) se persiste con SwiftData:

```swift
@Model
final class ChatMessage {
    var id: UUID
    var roleRaw: String       // "user" / "assistant" / "system"
    var content: String
    var timestamp: Date
}
```

`CoachView` los lee con `@Query(sort: \ChatMessage.timestamp, order: .forward)` para renderizarlos en el orden correcto.

### Reset

Tap en el botón superior derecho (`arrow.counterclockwise`) → alert de confirmación → al confirmar:

```swift
private func resetChat() {
    for m in messages { modelContext.delete(m) }
    try? modelContext.save()
    coach.resetConversation(context: buildContext())
}
```

Se borran todos los mensajes y se crea una `LanguageModelSession` nueva con el contexto actual.

## Markdown rendering

`MarkdownText` es un parser y renderer markdown ligero hecho a mano (no usa la API de `AttributedString` para todo, solo para inline). Soporta:

| Sintaxis            | Render                                                                |
|---------------------|-----------------------------------------------------------------------|
| `# Título`          | `Font.title3.bold()` con padding superior                             |
| `## Subtítulo`      | `Font.headline`                                                       |
| `### Sección`       | `Font.subheadline.weight(.bold)`                                      |
| `**negrita**`       | Inline bold (vía `AttributedString` markdown)                         |
| `*itálica*`         | Inline italic                                                         |
| `` `código` ``      | Inline mono                                                           |
| ` ```code blocks``` ` | `ScrollView horizontal` con `Font.system(.caption, design: .monospaced)` |
| `> quote`           | Barra vertical + texto en italic.opacity(0.85)                        |
| `- bullet` / `• `   | Bullets con `•` bold                                                  |
| `1. numbered`       | Lista numerada con prefijo                                            |
| `[texto](url)`      | Link clickeable (vía AttributedString markdown)                       |
| Línea en blanco     | Separador de párrafo                                                  |

El parser produce un array de `MDBlock` (`heading`, `paragraph`, `bullet`, `numbered`, `codeBlock`, `quote`) que se renderiza en un `VStack` con `spacing: 6`.

> Nota: aunque el system prompt explícitamente le pide al modelo NO usar headers ni listas formales, MarkdownText los soporta por si el modelo se desvía en algún momento.

## UX detallada

### Empty state

Cuando `messages.isEmpty && !isStreaming`:

- Hero: ícono `sparkles` de 48pt en círculo gradient orange/pink, con `symbolEffect(.pulse, options: .repeat(.continuous))`.
- Título: "Hola, soy tu Coach"
- Subtítulo: "Conozco tu Whoop, tu Apple Health, tu objetivo y tu plan. Pregúntame lo que sea."
- 4 suggestion chips dinámicos:
  - "¿Cómo estoy hoy?"
  - "¿Qué debería comer ahora?"
  - "Tengo recovery bajo, ¿qué hago?" (si recovery < 50) o "Hazme un workout para hoy"
  - "Resumen de mi semana"

Tap en cualquier chip envía la pregunta como mensaje del usuario.

### Chat content

- ScrollView con `LazyVStack(spacing: 12)`.
- `scrollDismissesKeyboard(.interactively)` permite cerrar el teclado arrastrando.
- Auto-scroll al último mensaje cuando llega uno nuevo o cuando cambia `streamingText`.
- Mientras la respuesta del modelo aún no llega, se muestra un `TypingIndicator` (3 puntos animados) en una bubble del asistente.

### Bubbles

| Rol           | Estilo                                                                             |
|---------------|------------------------------------------------------------------------------------|
| `user`        | Gradient orange linear, texto blanco, alineado a la derecha, esquina inferior derecha cortada |
| `assistant`   | `Color(.secondarySystemGroupedBackground)`, texto primary con markdown, alineado a la izquierda con avatar circular gradient |
| `streaming`   | Igual que assistant. Si el contenido aún está vacío, muestra `TypingIndicator`     |

Avatar del asistente: círculo de 28pt con gradient orange→pink y un ícono `sparkles` blanco.

### Toolbar

| Posición          | Acción                                                                          |
|-------------------|---------------------------------------------------------------------------------|
| topBarLeading     | Botón "Inicio" (chevron.left + texto) → `selectedTab = 0` con animación smooth |
| topBarTrailing    | Botón reset (`arrow.counterclockwise`), solo si hay mensajes → alert de confirmación |
| keyboard          | Botón cerrar teclado (`keyboard.chevron.compact.down`)                          |

### Input bar

- TextField multi-línea (1...5 líneas) con placeholder "Pregúntame algo…"
- Botón send circular (orange si hay texto, gris si vacío) — disabled mientras `isStreaming`
- Background `.ultraThinMaterial`

### Estado "no disponible"

Si `coach.isAvailable == false`:

- Pantalla completa con `sparkles.slash` y el `availabilityMessage` apropiado.
- Botón "Reintentar" → `coach.refreshAvailability()`.

---

## Documentos relacionados

- [ARCHITECTURE.md](./ARCHITECTURE.md) — capas y servicios
- [DATA_MODELS.md](./DATA_MODELS.md) — `ChatMessage`, `CoachContext`, `HealthSummary`
- [INTEGRATIONS.md](./INTEGRATIONS.md) — Foundation Models y disponibilidad
- [USER_FLOWS.md](./USER_FLOWS.md#4-coach-chat) — flujo de usuario completo
