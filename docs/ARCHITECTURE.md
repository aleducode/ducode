# Arquitectura del Sistema

## Diagrama General

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                  iOS App                                     │
│                                                                              │
│  ┌────────────────────────────── Presentation ──────────────────────────┐   │
│  │                                                                       │   │
│  │  IntroView ──▶ OnboardingCoordinator ──▶ ContentView (TabView)        │   │
│  │                                              │                        │   │
│  │   ┌──────────┬──────────┬──────────┬──────────┬──────────┐           │   │
│  │   ▼          ▼          ▼          ▼          ▼          ▼           │   │
│  │ Dashboard  Coach    Historial  Comidas   Objetivo                     │   │
│  │           (chat)   (Whoop 7d) (prefs+inv)                             │   │
│  │   │         │                                                         │   │
│  │   ├─ Health360Card                                                    │   │
│  │   ├─ PlanDelDia (regenerar comida)                                    │   │
│  │   └─ MetricsGrid (Whoop)                                              │   │
│  └─────────────────────────────────────┬─────────────────────────────────┘   │
│                                        │                                     │
│  ┌─────────────────────────────────────┴─── Service Layer ─────────────┐    │
│  │                                                                      │    │
│  │  WhoopService          NutritionAIService       CoachChatService     │    │
│  │  • OAuth 2.0           • LanguageModelSession   • LanguageModelSession│   │
│  │  • Whoop API v2        • @Generable plan        • streamResponse     │    │
│  │  • Keychain tokens     • Plan diario + regen    • System prompt din. │    │
│  │                          una comida                                  │    │
│  │                                                                      │    │
│  │  WhoopSyncService                       HealthKitService             │    │
│  │  • Sync 7 días paralelo                 • Auth HealthKit             │    │
│  │  • Persiste WhoopDailySnapshot          • Lee 30+ tipos HK           │    │
│  │  • Calcula WhoopWeeklyAnalytics         • HealthSummary + prompt ctx │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
│                                        │                                     │
│  ┌────────────────────────── Data Layer ──────────────────────────────┐     │
│  │                                                                     │     │
│  │  SwiftData (ModelContainer)              UserDefaults / @AppStorage │     │
│  │  • Alimento                              • hasSeenIntro             │     │
│  │  • Objetivo                              • hasCompletedOnboarding   │     │
│  │  • DiaRegistro                           • selectedTab              │     │
│  │  • WhoopDailySnapshot                    • healthKitHasRequestedAuth│     │
│  │  • UserPreferences                                                  │     │
│  │  • ChatMessage                           Keychain                   │     │
│  │                                          • whoop_access_token       │     │
│  │  AppConfig (Info.plist → xcconfig)       • whoop_refresh_token      │     │
│  └─────────────────────────────────────────────────────────────────────┘     │
└──────────────────────────────────────────────────────────────────────────────┘
            │                           │                          │
            ▼                           ▼                          ▼
   ┌────────────────┐         ┌──────────────────┐       ┌──────────────────┐
   │ Whoop API v2   │         │ Foundation Models│       │   HealthKit      │
   │ api.prod.whoop │         │   on-device      │       │  (system store)  │
   └────────────────┘         └──────────────────┘       └──────────────────┘
```

Toda la inteligencia (planes, chat, recomendaciones) corre **on-device** con Foundation Models. La app no tiene servidores propios y solo se comunica con la API pública de Whoop.

---

## TabView principal

`ContentView` define cinco tabs persistidos en `@AppStorage("selectedTab")`. El estado se expone para que vistas hijas (ej. el botón "Inicio" del Coach) puedan navegar entre tabs sin pasar por NavigationStack.

| Tag | Tab        | View                    | Función                                                  |
|-----|------------|-------------------------|----------------------------------------------------------|
| 0   | Inicio     | `DashboardView`         | Métricas Whoop, Salud 360, plan del día, regenerar comida |
| 1   | Coach      | `CoachView`             | Chat conversacional con Apple Intelligence              |
| 2   | Historial  | `WhoopHistoryView`      | Tendencias y analytics 7 días desde `WhoopDailySnapshot` |
| 3   | Comidas    | `PreferenciasComidaView`| Cocinas, restricciones, alergias, notas extra, inventario|
| 4   | Objetivo   | `ObjetivoView`          | TMB/TDEE, peso, altura, edad, nivel de actividad        |

Sobre el TabView, `ContentView` dispara dos `fullScreenCover` secuenciales:

1. **`IntroView`** si `!hasSeenIntro` (3 páginas: bienvenida, creador, privacidad).
2. **`OnboardingCoordinator`** si `hasSeenIntro && whoopService.isAuthenticated && !hasCompletedOnboarding`.

---

## Capas

### 1. Presentation Layer (SwiftUI)

Estructura de carpetas en `DucodeApp/Views/`:

```
Views/
├─ ContentView.swift                  TabView raíz + presentación de intro/onboarding
├─ DashboardView.swift                Métricas Whoop, plan, fallback a snapshot
├─ Health360Card.swift                Card expandible con HealthSummary
├─ PreferenciasComidaView.swift       Auto-save de prefs + inventario + regenerar
├─ ObjetivoView.swift                 Configuración TMB/TDEE
├─ WhoopHistoryView.swift             Charts de la última semana
├─ Coach/
│  ├─ CoachView.swift                 Chat con suggestion chips, streaming, reset
│  ├─ ChatBubbleView.swift            Bubbles + TypingIndicator
│  └─ MarkdownText.swift              Parser markdown ligero
└─ Onboarding/
   ├─ IntroView.swift                 3 páginas pre-Whoop
   ├─ OnboardingCoordinator.swift     Máquina de 6 pasos + back/progress
   ├─ OnboardingComponents.swift      Chip, button, header, stepper, progress bar
   ├─ OnboardingWelcomeView.swift     Hero post-Whoop con métricas
   ├─ OnboardingHealthStep.swift      Auth HealthKit + pre-fill peso/altura
   ├─ OnboardingObjetivoStep.swift    Tipo, antropometría, nivel actividad
   ├─ OnboardingPreferencesStep.swift Cocinas, restricciones, alergias, notas
   ├─ OnboardingInventarioStep.swift  Selección rápida sugerencias
   └─ OnboardingGeneratingStep.swift  Saving → generating → done + fallback AI
```

Patrones:

- **MVVM ligero**: las views usan `@Query` (SwiftData) y `@EnvironmentObject` para los servicios. No hay ViewModels intermedios.
- **Inyección de dependencias** vía `.environmentObject()` desde `DucodeApp.swift`.
- **Persistencia de UI** mediante `@AppStorage` (tab seleccionado, flags de intro/onboarding).
- **Auto-save reactivo**: `PreferenciasComidaView` observa los `@State` con `onChange` y persiste en SwiftData sin botón de guardar.
- **Fallback de datos**: el Dashboard lee Whoop live; si está vacío al cold start, usa el último `WhoopDailySnapshot` (continuidad entre lanzamientos).

### 2. Service Layer

Cada servicio es `@MainActor` + `ObservableObject` instanciado como `@StateObject` en `DucodeApp.swift` y compartido por toda la app vía `@EnvironmentObject`.

#### `WhoopService`

OAuth 2.0 con Whoop + cliente API v2 (`https://api.prod.whoop.com/developer/v2`).

- **Flujo OAuth**: `getAuthorizationURL()` → user navega → callback `ducode://oauth/callback` capturado en `DucodeApp.onOpenURL` → `exchangeCodeForToken(code:)`.
- **Tokens en Keychain**: `whoop_access_token` y `whoop_refresh_token` mediante `KeychainHelper`.
- **Refresh automático**: si una request retorna 401, llama `refreshAccessToken()` y reintenta.
- **Datos en memoria**: `todayRecovery`, `todayCycle`, `lastSleep`, `recentWorkouts`, `currentUser`.
- **Endpoints consumidos**: `/user/profile/basic`, `/recovery`, `/cycle`, `/activity/sleep`, `/activity/workout`.

Detalles de la API: ver [`./INTEGRATIONS.md`](./INTEGRATIONS.md).

#### `WhoopSyncService`

Sincronización histórica para alimentar el dashboard en frío y los analytics semanales.

- `syncHistoricalData(days: 7)` ejecuta los cuatro fetch en paralelo con `async let`.
- Procesa respuestas y mapea cada fecha a un `WhoopDailySnapshot` (UTC) en SwiftData. Deduplica por día.
- Calcula `WhoopWeeklyAnalytics` (computed, no persistido) sobre los snapshots: promedios, tendencias, deuda de sueño, breakdown de workouts.
- `onAppLaunch()` decide sincronizar si han pasado más de 4 horas desde el último sync.
- Stub de background tasks (registrado, sin implementación activa por ahora).

#### `NutritionAIService`

Generación de planes nutricionales **on-device** vía Foundation Models.

- `LanguageModelSession(instructions:)` con system prompt construido dinámicamente desde `UserPreferences` (cocinas + restricciones + alergias + dislikes + notas extra).
- Output estructurado garantizado por `@Generable`: `PlanGenerado` → `[ComidaGenerada]` → `[IngredienteGenerado]`.
- `generarPlanDiario(...)` crea el plan completo (4 comidas).
- `regenerarComida(at:)` regenera UNA comida específica respetando macros y evitando duplicar nombres del resto del plan. Publica `regeneratingMealIndex` para que la UI marque solo la card afectada.
- Inyecta al prompt: objetivo, Whoop hoy, `WhoopWeeklyAnalytics.generatePromptContext()`, `HealthSummary.generatePromptContext()`, alimentos disponibles del inventario.
- `availability: SystemLanguageModel.Availability` se publica para que la UI muestre un estado claro: dispositivo no elegible, Apple Intelligence apagada, modelo descargándose, o disponible.

Esquema completo de los `@Generable`: ver [`./DATA_MODELS.md`](./DATA_MODELS.md).

#### `CoachChatService`

Chat conversacional multi-turn con Apple Intelligence.

- Mantiene una `LanguageModelSession` viva. La sesión se reconstruye cuando el contexto cambia significativamente (`buildInstructions()` cambia) o cuando se resetea la conversación.
- `streamResponse(to:)` produce `AsyncSequence` de `partial.content`; la UI actualiza `streamingText` en tiempo real. Si el stream falla, hace fallback a `respond(to:)` no-streaming.
- System prompt incluye: persona "Coach", reglas de tono (sin headers, negritas inline ocasionales, máximo 1 emoji), perfil del usuario, preferencias, Whoop hoy, histórico semanal, `HealthSummary`, plan actual, últimas comidas registradas.
- `CoachContext` agrupa los inputs y se construye en `CoachView.buildContext()` desde los `@Query` y los servicios.

Detalles del Coach: ver [`./COACH.md`](./COACH.md).

#### `HealthKitService`

Lectura de Apple Health y empaquetado para el LLM.

- `requestAuthorization()` pide acceso de lectura sobre todos los tipos relevantes en una sola llamada.
- `hasRequestedAuthorization` se persiste en `UserDefaults` para no volver a presentar la pantalla de auth en cold starts.
- `refreshAll()` ejecuta queries en paralelo (`async let`) sobre composición corporal, actividad de hoy, vitales, sueño de anoche, workouts de los últimos 7 días, nutrición ya consumida y mindfulness.
- Resultado: struct `HealthSummary` con todas las métricas opcionales y `generatePromptContext()` para inyectar al prompt del LLM y del Coach.

Lista exhaustiva de tipos de HealthKit leídos: ver [`./INTEGRATIONS.md`](./INTEGRATIONS.md#healthkit).

### 3. Data Layer

#### SwiftData

`ModelContainer` declarado en `DucodeApp.init` con todos los `@Model`:

```swift
ModelContainer(
    for: Alimento.self,
         Objetivo.self,
         DiaRegistro.self,
         WhoopDailySnapshot.self,
         UserPreferences.self,
         ChatMessage.self
)
```

Las views consumen los datos vía `@Query`. El sync de Whoop usa el `mainContext` del container compartido (configurado desde `DucodeApp.configureAndSync()`).

#### UserDefaults / `@AppStorage`

- `hasSeenIntro` — controla `IntroView`.
- `hasCompletedOnboarding` — controla `OnboardingCoordinator`.
- `selectedTab` — tab actual del `TabView`, manipulable desde subviews.
- `healthKitHasRequestedAuthorization` — gestiona si el banner de "Conectar Apple Health" aparece o no.

#### Keychain

Tokens OAuth de Whoop almacenados con `KeychainHelper.save/get/delete` (nivel `kSecClassGenericPassword`).

#### `AppConfig` (Info.plist → xcconfig)

`AppConfig` lee `WHOOP_CLIENT_ID` y `WHOOP_CLIENT_SECRET` desde `Bundle.main.infoDictionary`. Estos valores se inyectan en build time vía `Secrets.xcconfig` → `project.yml` → `Info.plist`. Si faltan, la app hace `fatalError` en arranque (fallo explícito mejor que silencioso).

---

## Foundation Models (Apple Intelligence)

### `LanguageModelSession`

Toda la inteligencia generativa usa el framework `FoundationModels`:

```swift
let session = LanguageModelSession(instructions: systemPrompt)
let response = try await session.respond(to: prompt, generating: PlanGenerado.self)
let stream  = session.streamResponse(to: userMessage)
```

### `@Generable`

Macro de Swift que garantiza la estructura del output. La app define tres tipos generables (privados de `NutritionAIService`):

```swift
@Generable
private struct PlanGenerado {
    @Guide(description: "Análisis personalizado en 1-2 frases")
    let resumen: String
    let caloriasTotales: Int
    let proteinaTotal: Int
    let comidas: [ComidaGenerada]
    let consejos: [String]
}
```

`@Guide` documenta la intención de cada campo para mejorar la fidelidad del modelo.

### Streaming

`CoachChatService.send(...)` consume `streamResponse(to:)` y actualiza `streamingText` en cada `partial`. La view enlaza esa propiedad para renderizar caracter por caracter en el bubble del asistente.

### Availability

`SystemLanguageModel.default.availability` se chequea siempre antes de llamar al modelo. Cuatro estados:

| Estado                                 | Descripción                                                       |
|----------------------------------------|-------------------------------------------------------------------|
| `.available`                           | Listo para usar.                                                  |
| `.unavailable(.deviceNotEligible)`     | Hardware no soporta Apple Intelligence (pre-iPhone 15 Pro).      |
| `.unavailable(.appleIntelligenceNotEnabled)` | Usuario no activó Apple Intelligence en Ajustes.            |
| `.unavailable(.modelNotReady)`         | Modelo descargándose en background.                              |

La UI presenta mensajes específicos para cada caso (ver `availabilityMessage` en ambos servicios).

### System instructions builder dinámico

Tanto `NutritionAIService.buildInstructions(preferences:)` como `CoachChatService.buildInstructions(context:)` construyen el system prompt en runtime concatenando bloques opcionales según los datos disponibles. El Coach reconstruye la sesión cuando el prompt cambia (`lastInstructions != instructions`), garantizando que el modelo siempre tenga el contexto fresco sin perder la conversación entre turnos del mismo contexto.

---

## HealthKit

Capability declarada en `DucodeApp/DucodeApp.entitlements`:

```xml
<key>com.apple.developer.healthkit</key><true/>
<key>com.apple.developer.healthkit.access</key><array/>
```

Y los strings de uso en `Info.plist`: `NSHealthShareUsageDescription` y `NSHealthUpdateUsageDescription`.

Flujo:

1. Usuario pulsa "Conectar Apple Health" en el onboarding o en el banner del Dashboard.
2. `requestAuthorization()` pide acceso de lectura sobre el set completo de tipos.
3. `hasRequestedAuthorization` se vuelve `true` y queda persistido — la app no vuelve a mostrar la propuesta.
4. `refreshAll()` corre en cold start y al volver del background; alimenta `HealthSummary`.
5. `generatePromptContext()` produce el bloque de texto que se inyecta tanto al plan como al Coach.

Lista completa de tipos leídos y tabla por categoría: ver [`./INTEGRATIONS.md`](./INTEGRATIONS.md#healthkit).

---

## Persistencia profesional

| Capa            | Almacén           | Qué guarda                                                          |
|-----------------|-------------------|---------------------------------------------------------------------|
| Datos de dominio| SwiftData         | Alimentos, Objetivo, registros diarios, snapshots Whoop, preferences, mensajes del Coach |
| Histórico Whoop | `WhoopDailySnapshot` | 7 días de recovery/strain/sleep/workouts; el Dashboard hace fallback a este snapshot si la API live tarda en responder |
| Tokens OAuth    | Keychain          | `whoop_access_token`, `whoop_refresh_token`                         |
| Flags de UI     | UserDefaults      | `hasSeenIntro`, `hasCompletedOnboarding`, `selectedTab`, `healthKitHasRequestedAuthorization` |
| Secrets         | xcconfig (build-time) | `WHOOP_CLIENT_ID`, `WHOOP_CLIENT_SECRET` (gitignored)         |

---

## Manejo de errores

### Whoop

`WhoopError` enum con `notAuthenticated`, `authenticationFailed`, `invalidResponse`, `apiError(statusCode:)`. Los servicios publican `error: String?` que la UI puede mostrar. En 401, el cliente intenta `refreshAccessToken()` automáticamente antes de propagar el error.

### Foundation Models

`SystemLanguageModel.Availability` se chequea antes de cada llamada. Si no está disponible, los servicios setean `error` con un mensaje localizado y devuelven temprano. La UI presenta:

- `appleIntelligenceUnavailableCard` en el Dashboard.
- `unavailableState` en el Coach con botón "Reintentar".
- `aiUnavailable` en el `OnboardingGeneratingStep` con CTA "Continuar al inicio".

### HealthKit

Si el usuario deniega permisos, `HealthSummary.hasAnyData` queda `false` y las cards desaparecen sin error visible. El banner "Conectar Apple Health" reaparece solo si `!hasRequestedAuthorization`.

---

## Distribución

```
Desarrollo local                     TestFlight (Internal Testing)
─────────────────────              ────────────────────────────────
xcodegen generate                    fastlane beta
   │                                    │
   ▼                                    ▼  (auto-bump build, archive,
Xcode build/run         ────────►        gym, upload pilot)
   │
   ▼
./scripts/archive.sh                 App Store Connect
   │  (fallback CLI)                    │
   ▼                                    ▼
build_output/DucodeApp.ipa           Internal Testers (hasta 100,
                                      sin Beta App Review)
```

Stack: Fastlane + App Store Connect API key (`.p8`). Detalles, lanes y troubleshooting: ver [`./DISTRIBUTION.md`](./DISTRIBUTION.md).
