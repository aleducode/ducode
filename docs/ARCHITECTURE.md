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
│  │  │      WhoopService       │  │        ClaudeService            │  │  │
│  │  │  • OAuth Authentication │  │  • Plan Generation              │  │  │
│  │  │  • Fetch Recovery       │  │  • Prompt Construction          │  │  │
│  │  │  • Fetch Strain/Sleep   │  │  • Response Parsing             │  │  │
│  │  │  • Token Management     │  │                                 │  │  │
│  │  └───────────┬─────────────┘  └────────────────┬────────────────┘  │  │
│  └──────────────┼─────────────────────────────────┼──────────────────┘  │
│                 │                                 │                      │
│  ┌──────────────┼─────────────────────────────────┼──────────────────┐  │
│  │              │      Data Layer                 │                  │  │
│  │  ┌───────────▼───────────┐  ┌──────────────────▼───────────────┐  │  │
│  │  │      Keychain         │  │           SwiftData              │  │  │
│  │  │  • Access Token       │  │  • Alimento                      │  │  │
│  │  │  • Refresh Token      │  │  • Objetivo                      │  │  │
│  │  │                       │  │  • DiaRegistro                   │  │  │
│  │  └───────────────────────┘  └──────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
                    │                                 │
                    ▼                                 ▼
         ┌──────────────────┐              ┌──────────────────┐
         │    Whoop API     │              │   Claude API     │
         │  api.prod.whoop  │              │  api.anthropic   │
         └──────────────────┘              └──────────────────┘
```

## Capas de la Arquitectura

### 1. Presentation Layer (Views)

Implementada con **SwiftUI**, responsable de:
- Renderizar la interfaz de usuario
- Manejar interacciones del usuario
- Observar cambios en los servicios (@EnvironmentObject)
- Consultar datos locales (@Query)

**Componentes:**
| Vista | Responsabilidad |
|-------|-----------------|
| `ContentView` | TabView principal, navegación |
| `DashboardView` | Métricas Whoop, plan del día, progreso |
| `RegistroComidaView` | Registrar comidas consumidas |
| `InventarioView` | CRUD de alimentos disponibles |
| `ObjetivoView` | Configurar metas nutricionales |

### 2. Service Layer

Servicios **@MainActor** que manejan lógica de negocio y comunicación externa:

**WhoopService:**
```
Responsabilidades:
├── OAuth 2.0 Flow
│   ├── Generar URL de autorización
│   ├── Manejar callback con code
│   ├── Intercambiar code por tokens
│   └── Refrescar tokens expirados
├── API Calls
│   ├── Fetch user profile
│   ├── Fetch recovery data
│   ├── Fetch cycle (strain)
│   ├── Fetch sleep data
│   └── Fetch workouts
└── State Management
    ├── isAuthenticated
    ├── isLoading
    └── Published data objects
```

**ClaudeService:**
```
Responsabilidades:
├── Prompt Engineering
│   ├── Construir contexto de Whoop
│   ├── Incluir alimentos disponibles
│   └── Formatear objetivo del usuario
├── API Communication
│   ├── Enviar request a Claude
│   └── Parsear respuesta JSON
└── Plan Generation
    ├── Generar plan diario
    └── Estructurar comidas
```

### 3. Data Layer

**SwiftData (Persistencia local):**
- Modelos: `Alimento`, `Objetivo`, `DiaRegistro`
- ModelContainer configurado en `DucodeApp.swift`
- Queries reactivos con `@Query`

**Keychain (Datos sensibles):**
- `whoop_access_token`
- `whoop_refresh_token`

## Patrones de Diseño

### MVVM Simplificado
- **View**: SwiftUI Views
- **ViewModel**: Services como @StateObject/@EnvironmentObject
- **Model**: SwiftData @Model classes

### Dependency Injection
```swift
// En DucodeApp.swift
@StateObject private var whoopService = WhoopService()
@StateObject private var claudeService = ClaudeService()

// Inyectados via environment
ContentView()
    .environmentObject(whoopService)
    .environmentObject(claudeService)
```

### Repository Pattern (implícito)
- SwiftData actúa como repositorio local
- Services actúan como repositorios remotos

## Flujo de Datos

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Whoop     │────►│   Service   │────►│    View     │
│    API      │     │   (fetch)   │     │  (display)  │
└─────────────┘     └─────────────┘     └─────────────┘
                          │
                          ▼
                    ┌─────────────┐
                    │  SwiftData  │
                    │   (cache)   │
                    └─────────────┘

┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│    User     │────►│    View     │────►│  SwiftData  │
│   Input     │     │   (form)    │     │   (save)    │
└─────────────┘     └─────────────┘     └─────────────┘
```

## Consideraciones de Seguridad

1. **Tokens en Keychain**: No en UserDefaults
2. **HTTPS only**: NSAppTransportSecurity configurado
3. **Client Secret**: Almacenado en app (aceptable para uso personal)
4. **No logging de tokens**: Evitar exponer en consola

## Escalabilidad Futura

Si se quisiera escalar a múltiples usuarios:

```
Actual (Personal):
[iOS App] ──────► [Whoop API]
    │
    └──────────► [Claude API]

Futuro (Multi-usuario):
[iOS App] ──────► [Backend propio] ──────► [Whoop API]
                        │
                        └──────────────► [Claude API]
                        │
                        └──────────────► [PostgreSQL]
```
