# Ducode

Una aplicación iOS personal que combina datos de **Whoop** y **Apple Health** con un coach nutricional impulsado por **Apple Intelligence**, ejecutándose 100% en el dispositivo.

---

## Visión

Los planes nutricionales tradicionales son estáticos. Ducode los hace **adaptativos** según tu estado fisiológico real y tus preferencias personales:

- Combina recovery, strain, sueño y HRV de Whoop con peso, pasos, kcal activas, vitales y workouts de Apple Health.
- Usa **Foundation Models** (modelo de lenguaje on-device de iOS 26) para generar planes de comida diarios contextualizados.
- Incluye un **chat-coach** conversacional que conoce todo tu perfil y responde preguntas sobre nutrición, recuperación, entreno y motivación.
- Cero servidores propios, cero analítica, cero terceros: tu información nunca abandona tu iPhone.

---

## Características principales

| Área              | Detalle                                                                                       |
|-------------------|-----------------------------------------------------------------------------------------------|
| Onboarding        | Intro de 3 páginas con autoría y privacidad, después flujo guiado de 6 pasos.                |
| Whoop             | OAuth 2.0, sync histórico de 7 días, métricas live + snapshot persistente.                    |
| Apple Health      | Lectura de composición corporal, actividad, vitales, sueño, workouts, nutrición consumida.   |
| Plan diario       | Generado por Foundation Models con `@Generable`, sensible a recovery, sueño y deuda.         |
| Coach AI          | Chat con `LanguageModelSession` streaming. Conoce tu objetivo, preferencias y datos del día.  |
| Preferencias      | Cocinas (8 estilos), restricciones dietéticas, alergias, dislikes y notas libres al prompt.   |
| Per-meal regen    | Botón circular ↻ por comida en el plan: regenera solo esa con un prompt focalizado.           |
| Distribución      | Fastlane + App Store Connect API → un comando para subir a TestFlight.                        |

---

## Stack

| Capa             | Tecnología                                          |
|------------------|-----------------------------------------------------|
| Plataforma       | iOS 26.0+                                           |
| UI               | SwiftUI                                             |
| Persistencia     | SwiftData (`@Model` reactivo con `@Query`)          |
| IA               | Foundation Models on-device (Apple Intelligence)    |
| Networking       | URLSession + async/await                            |
| Salud            | HealthKit (`HKHealthStore`)                         |
| Auth             | OAuth 2.0 con URL Scheme                            |
| Build            | XcodeGen + xcconfig                                 |
| Distribución     | Fastlane + App Store Connect API + TestFlight       |
| Lenguaje         | Swift 5.9                                           |

---

## Estructura del proyecto

```
ducode_app/
├── DucodeApp/
│   ├── App/
│   │   └── DucodeApp.swift              Entry point, ModelContainer, scene phase
│   ├── Models/
│   │   ├── Alimento.swift               Inventario de alimentos
│   │   ├── Objetivo.swift               Meta del usuario (TMB Mifflin-St Jeor)
│   │   ├── DiaRegistro.swift            Registro diario + ComidaRegistro
│   │   ├── WhoopHistory.swift           Snapshot diario + analytics semanales
│   │   ├── UserPreferences.swift        Cocinas, restricciones, alergias, notas
│   │   └── ChatMessage.swift            Persistencia de mensajes del Coach
│   ├── Services/
│   │   ├── WhoopService.swift           OAuth + Whoop API v2
│   │   ├── WhoopSyncService.swift       Sync histórico → SwiftData snapshots
│   │   ├── NutritionAIService.swift     Foundation Models + @Generable
│   │   ├── HealthKitService.swift       Lecturas de Apple Health
│   │   └── CoachChatService.swift       LanguageModelSession con contexto rico
│   ├── Utilities/
│   │   └── Config.swift                 AppConfig central
│   ├── Views/
│   │   ├── ContentView.swift            TabView + onboarding fullScreenCover
│   │   ├── DashboardView.swift          Métricas + plan + Health360Card
│   │   ├── Health360Card.swift          Resumen Apple Health expandible
│   │   ├── PreferenciasComidaView.swift Tab Comidas (auto-save + regenerar)
│   │   ├── ObjetivoView.swift           Editor de objetivo
│   │   ├── WhoopHistoryView.swift       Histórico semanal
│   │   ├── Coach/
│   │   │   ├── CoachView.swift
│   │   │   ├── ChatBubbleView.swift
│   │   │   └── MarkdownText.swift
│   │   └── Onboarding/
│   │       ├── IntroView.swift          3 páginas: bienvenida / autor / privacidad
│   │       ├── OnboardingCoordinator.swift
│   │       ├── OnboardingComponents.swift
│   │       ├── OnboardingWelcomeView.swift
│   │       ├── OnboardingHealthStep.swift
│   │       ├── OnboardingObjetivoStep.swift
│   │       ├── OnboardingPreferencesStep.swift
│   │       ├── OnboardingInventarioStep.swift
│   │       └── OnboardingGeneratingStep.swift
│   ├── Assets.xcassets/                 Iconos
│   ├── DucodeApp.entitlements           HealthKit
│   └── Info.plist
├── docs/                                Documentación (este archivo)
├── envs/                                .p8 keys (gitignored)
├── fastlane/                            Fastfile, Appfile, .env (gitignored)
├── scripts/                             archive.sh, upload.sh
├── Secrets.xcconfig                     Whoop credentials (gitignored)
├── Secrets.xcconfig.template            Template público
├── project.yml                          XcodeGen
└── .gitignore
```

---

## Quick start

### Requisitos
- macOS con Xcode 26+ instalado
- iPhone con Apple Intelligence habilitada (iPhone 15 Pro o superior, iOS 26+)
- Cuenta Whoop con membresía activa
- (Opcional, para distribuir) Apple Developer Program activo
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

### Setup

```bash
# 1. Clonar
git clone <repo> ducode_app && cd ducode_app

# 2. Credenciales Whoop
cp Secrets.xcconfig.template Secrets.xcconfig
# Editar Secrets.xcconfig con tu WHOOP_CLIENT_ID y WHOOP_CLIENT_SECRET
# (developer.whoop.com → Create App → Redirect URI: ducode://oauth/callback)

# 3. Generar proyecto Xcode
xcodegen generate

# 4. Abrir en Xcode y correr
open DucodeApp.xcodeproj
# Cmd+R con un device físico (HealthKit no funciona en simulador)
```

Para el flujo completo paso a paso (incluyendo Apple Developer Portal, App Store Connect, TestFlight, capabilities, troubleshooting): ver [SETUP.md](./SETUP.md).

---

## Distribución

```bash
# Subir un nuevo build a TestFlight (auto-bump del build number)
fastlane beta

# Con changelog custom
fastlane beta changelog:"Mejoras en el Coach y nuevo modo nocturno"

# Solo build local sin subir
fastlane build

# Ver último build en TestFlight
fastlane latest
```

Distribución a amigos vía **TestFlight Internal Testing**: hasta 100 testers, sin Beta App Review, instantáneo. Ver [DISTRIBUTION.md](./DISTRIBUTION.md) para el flujo completo.

---

## Privacidad

| Dato                    | Dónde vive                         | Sale del dispositivo |
|-------------------------|------------------------------------|----------------------|
| Tokens Whoop            | iOS Keychain                       | No                   |
| Métricas Whoop          | SwiftData (`WhoopDailySnapshot`)   | No                   |
| Datos de Apple Health   | HealthKit (Apple)                  | No                   |
| Objetivos y preferencias| SwiftData                          | No                   |
| Conversación con Coach  | SwiftData (`ChatMessage`)          | No                   |
| Generación de IA        | Foundation Models on-device        | **Nunca**            |
| Análisis de comportamiento | —                              | No existe            |

La única salida de red es la API de Whoop (autenticada por OAuth 2.0). Toda inferencia de IA corre en el chip de tu iPhone.

Ver [PRIVACY_POLICY.md](./PRIVACY_POLICY.md).

---

## Documentación

| Documento                                        | Para qué                                            |
|--------------------------------------------------|-----------------------------------------------------|
| [ARCHITECTURE.md](./ARCHITECTURE.md)             | Diseño del sistema, capas, flujos de datos          |
| [DATA_MODELS.md](./DATA_MODELS.md)               | Modelos `@Model`, structs, tipos `@Generable`       |
| [INTEGRATIONS.md](./INTEGRATIONS.md)             | Whoop, HealthKit, Foundation Models                 |
| [USER_FLOWS.md](./USER_FLOWS.md)                 | Journeys: intro, onboarding, daily, chat            |
| [SETUP.md](./SETUP.md)                           | Setup local + capabilities + troubleshooting        |
| [DISTRIBUTION.md](./DISTRIBUTION.md)             | Fastlane, TestFlight, internal testing              |
| [COACH.md](./COACH.md)                           | Diseño del chat AI on-device                        |
| [PRIVACY_POLICY.md](./PRIVACY_POLICY.md)         | Política de privacidad                              |

---

## Sobre el proyecto

Ducode es una aplicación **personal**, no comercial. Construida por [Alejandro Duque](mailto:ducode@outlook.com) para uso propio y de un círculo cercano.

El código vive en este repositorio como referencia técnica de cómo integrar Foundation Models, HealthKit y Whoop en una app SwiftUI moderna distribuida vía TestFlight.

---

## Licencia

Uso personal. No redistribuir sin permiso.
