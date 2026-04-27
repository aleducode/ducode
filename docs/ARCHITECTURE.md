# Arquitectura del Sistema

## Diagrama General

```
┌─────────────────────────────────────────────────────────────────────────┐
│                              iOS App                                     │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                         Presentation Layer                         │  │
│  │  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐  │  │
│  │  │  Dashboard  │ │  Registro   │ │ Inventario  │ │  Objetivo   │  │  │
│  │  │    View     │ │   Comida    │ │    View     │ │    View     │  │  │
│  │  └──────┬──────┘ └──────┬──────┘ └──────┬──────┘ └──────┬──────┘  │  │
│  └─────────┼───────────────┼───────────────┼───────────────┼─────────┘  │
│            │               │               │               │            │
│  ┌─────────┴───────────────┴───────────────┴───────────────┴─────────┐  │
│  │                          Service Layer                             │  │
│  │  ┌─────────────────────────┐  ┌─────────────────────────────────┐  │  │
│  │  │      WhoopService       │  │      NutritionAIService         │  │  │
│  │  │  • OAuth 2.0            │  │  • Plan Generation              │  │  │
│  │  │  • Fetch Recovery       │  │  • Prompt Construction          │  │  │
│  │  │  • Fetch Strain/Sleep   │  │  • Response Parsing             │  │  │
│  │  │  • Fetch Workouts       │  │  • Foundation Models (on-device)│  │  │
│  │  │  • API v2               │  │  • @Generable structured output│  │  │
│  │  └───────────┬─────────────┘  └────────────────┬────────────────┘  │  │
│  └──────────────┼─────────────────────────────────┼──────────────────┘  │
│                 │                                 │                      │
│  ┌──────────────┼─────────────────────────────────┼──────────────────┐  │
│  │              │      Data Layer                 │                  │  │
│  │  ┌───────────▼───────────┐  ┌──────────────────▼───────────────┐  │  │
│  │  │      AppConfig        │  │           SwiftData              │  │  │
│  │  │  • Whoop Credentials  │  │  • Alimento                      │  │  │
│  │  │  • URLs Whoop         │  │  • Objetivo                      │  │  │
│  │  │  • Scopes             │  │  • DiaRegistro / WhoopSnapshot   │  │  │
│  │  └───────────────────────┘  └──────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
                    │                                 │
                    ▼                                 ▼
         ┌──────────────────┐              ┌──────────────────┐
         │   Whoop API v2   │              │ Foundation Models│
         │  api.prod.whoop  │              │   (on-device)    │
         └──────────────────┘              └──────────────────┘
```

## Capas de la Arquitectura

### 1. Presentation Layer (Views)

Implementada con **SwiftUI**, responsable de:
- Renderizar la interfaz de usuario
- Manejar interacciones del usuario
- Observar cambios en los servicios (@EnvironmentObject)
- Consultar datos locales (@Query)
- Soporte para Light/Dark Mode

**Componentes:**
| Vista | Responsabilidad |
|-------|-----------------|
| `ContentView` | TabView principal con estilo clasico |
| `DashboardView` | Metricas Whoop, plan del dia, progreso, boton refresh |
| `RegistroComidaView` | Registrar comidas consumidas |
| `InventarioView` | CRUD de alimentos disponibles |
| `ObjetivoView` | Configurar metas nutricionales |

**Subcomponentes de Dashboard:**
- `MetricCard` - Card individual para metrica
- `ComidaRow` - Fila de comida en el plan
- `MacroTag` - Tag de macronutriente (P/C/G)
- `ProgressCircle` - Circulo de progreso

### 2. Service Layer

Servicios **@MainActor** que manejan logica de negocio y comunicacion externa:

**WhoopService:**
```
Responsabilidades:
├── OAuth 2.0 Flow
│   ├── Generar URL de autorizacion
│   ├── Manejar callback con code
│   ├── Intercambiar code por tokens
│   └── Refrescar tokens expirados
├── API Calls (v2)
│   ├── GET /v2/user/profile/basic
│   ├── GET /v2/recovery
│   ├── GET /v2/cycle
│   ├── GET /v2/activity/sleep
│   └── GET /v2/activity/workout
└── State Management
    ├── isAuthenticated
    ├── isLoading
    ├── currentUser
    ├── todayRecovery
    ├── todayCycle
    ├── lastSleep
    └── recentWorkouts
```

**NutritionAIService:**
```
Responsabilidades:
├── Prompt Engineering
│   ├── Construir contexto de Whoop (hoy + histórico semanal)
│   ├── Incluir alimentos disponibles
│   └── Formatear objetivo del usuario
├── Foundation Models (on-device)
│   ├── Verificar SystemLanguageModel.availability
│   ├── LanguageModelSession con instructions
│   └── Generación tipada con @Generable structs
└── Plan Generation
    ├── Generar PlanGenerado on-device
    └── Mapear a RecomendacionComida[] para vistas
```

### 3. Configuration Layer

**AppConfig (Config.swift):**
```
Responsabilidades:
├── Leer credenciales de Info.plist
│   ├── whoopClientId
│   └── whoopClientSecret
├── URLs constantes
│   ├── whoopAuthURL
│   ├── whoopTokenURL
│   └── whoopAPIBaseURL (v2)
└── Configuraciones
    ├── whoopScopes
    └── whoopRedirectUri
```

**Flujo de configuracion:**
```
Secrets.xcconfig → project.yml → Info.plist → AppConfig → Services
```

### 4. Data Layer

**SwiftData (Persistencia local):**
- Modelos: `Alimento`, `Objetivo`, `DiaRegistro`
- ModelContainer configurado en `DucodeApp.swift`
- Queries reactivos con `@Query`

**Modelos Whoop (en WhoopService.swift):**
- `WhoopTokenResponse`
- `WhoopUser`
- `WhoopRecovery` + `RecoveryScore`
- `WhoopCycle` + `CycleScore`
- `WhoopSleep` + `SleepScore` + `StageSummary`
- `WhoopWorkout` + `WorkoutScore` + `ZoneDurations`
- `WhoopPaginatedResponse<T>`

## Patrones de Diseno

### MVVM Simplificado
- **View**: SwiftUI Views
- **ViewModel**: Services como @StateObject/@EnvironmentObject
- **Model**: SwiftData @Model classes + API Response structs

### Dependency Injection
```swift
// En DucodeApp.swift
@StateObject private var whoopService = WhoopService()
@StateObject private var nutritionAI = NutritionAIService()

// Inyectados via environment
ContentView()
    .environmentObject(whoopService)
    .environmentObject(nutritionAI)
```

### Configuracion Centralizada
```swift
// En cualquier servicio
private let clientId = AppConfig.whoopClientId
```

## Flujo de Datos

### Whoop Data Flow
```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Whoop     │────►│   Whoop     │────►│  Dashboard  │
│   API v2    │     │  Service    │     │    View     │
└─────────────┘     └─────────────┘     └─────────────┘
                          │
                          ▼
                    ┌─────────────┐
                    │ @Published  │
                    │   State     │
                    └─────────────┘
```

### Plan Generation Flow
```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐
│  Whoop +    │────►│ NutritionAI  │────►│  Dashboard  │
│  Objetivo + │     │  Service     │     │    View     │
│  Alimentos  │     │ (Foundation  │     │             │
│             │     │   Models)    │     │             │
└─────────────┘     └──────────────┘     └─────────────┘
```

### User Input Flow
```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│    User     │────►│    View     │────►│  SwiftData  │
│   Input     │     │   (form)    │     │   (save)    │
└─────────────┘     └─────────────┘     └─────────────┘
```

## Consideraciones de Seguridad

1. **Credenciales en xcconfig**: No hardcodeadas en codigo
2. **xcconfig en .gitignore**: No se sube al repositorio
3. **Info.plist como puente**: Variables accesibles en runtime
4. **HTTPS only**: Todas las comunicaciones cifradas
5. **OAuth 2.0**: Flujo estandar para Whoop
6. **IA on-device**: Foundation Models procesa todo localmente, sin enviar datos a la nube

## Manejo de Errores

### WhoopService
```swift
enum WhoopError: LocalizedError {
    case notAuthenticated
    case authenticationFailed
    case tokenRefreshFailed
    case invalidResponse
    case apiError(statusCode: Int)
}
```

### NutritionAIService
Errores reportados via `error: String?` y la propiedad `availability`:
- Modelo no disponible (dispositivo no compatible, AI no activa, modelo descargándose)
- Error en la sesión de generación (capturado de `LanguageModelSession.respond`)

## Logging

Sistema de logs con emojis para debugging:
- 🔵 OAuth events
- 🟡 API requests in progress
- 🟢 Success
- 🔴 Errors
- 🔄 Refresh/reload
- ✅ Complete

## Escalabilidad Futura

Si se quisiera escalar a multiples usuarios:

```
Actual (Personal):
[iOS App] ──────► [Whoop API v2]
    │
    └──────────► [Foundation Models (on-device)]

Futuro (Multi-usuario):
[iOS App] ──────► [Backend propio] ──────► [Whoop API]
                        │
                        └──────────────► [Foundation Models on-device]
                        │
                        └──────────────► [PostgreSQL]
```
