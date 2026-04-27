# Modelos de Datos

Este documento describe todos los `@Model` SwiftData, structs auxiliares y los tipos `@Generable` que el proyecto pasa a Foundation Models.

Sumario:

| Tipo            | Categoría                | Persistencia      |
|-----------------|--------------------------|-------------------|
| `Alimento`      | `@Model`                 | SwiftData         |
| `Objetivo`      | `@Model`                 | SwiftData         |
| `DiaRegistro`   | `@Model`                 | SwiftData         |
| `WhoopDailySnapshot` | `@Model`            | SwiftData         |
| `UserPreferences`    | `@Model`            | SwiftData         |
| `ChatMessage`        | `@Model`            | SwiftData         |
| `ComidaRegistro`     | `Codable struct`    | JSON dentro de `DiaRegistro` |
| `WorkoutSummary`     | `Codable struct`    | JSON dentro de `WhoopDailySnapshot` |
| `WhoopWeeklyAnalytics` | computed struct   | en memoria        |
| `HealthSummary`      | struct               | en memoria        |
| `CoachContext`       | struct               | en memoria        |
| `PlanGenerado`, `ComidaGenerada`, `IngredienteGenerado` | `@Generable` | salida estructurada de Foundation Models |
| `PlanDiario`, `RecomendacionComida`, `Ingrediente` | display struct | UI |

`ModelContainer` se construye en `DucodeApp.init` con los seis `@Model`.

---

## `Alimento`

Inventario de comida disponible para que el modelo priorice ingredientes reales del usuario.

```swift
@Model
final class Alimento {
    var id: UUID
    var nombre: String
    var proteina: Double           // gramos
    var carbohidratos: Double      // gramos
    var grasa: Double              // gramos
    var calorias: Double           // kcal
    var cantidadDisponible: Double
    var unidad: String             // "g", "ml", "unidad", "porción"
    var fechaAgregado: Date
    var activo: Bool
}
```

`Alimento.ejemplos` expone una tabla estática de alimentos comunes (pollo, arroz, huevo, avena, etc.) con macros por 100 g, usada como sugerencias rápidas en el onboarding y en `PreferenciasComidaView`.

---

## `Objetivo`

Define el target calórico y proteico del usuario. Calcula TMB con la fórmula de Mifflin-St Jeor.

```swift
@Model
final class Objetivo {
    var id: UUID
    var tipo: TipoObjetivo
    var pesoActual: Double         // kg
    var pesoMeta: Double           // kg
    var altura: Double             // cm
    var edad: Int
    var nivelActividad: Double     // 1.2 sedentario … 1.9 muy activo
    var proteinaPorKg: Double      // g/kg
    var fechaCreacion: Date
    var activo: Bool
}
```

Computed:

| Propiedad           | Fórmula                                                             |
|---------------------|---------------------------------------------------------------------|
| `tmb`               | `(10 × pesoActual) + (6.25 × altura) − (5 × edad) + 5`             |
| `tdee`              | `tmb × nivelActividad`                                              |
| `caloriasObjetivo`  | `tdee + tipo.ajusteCaloricoBase`                                    |
| `proteinaObjetivo`  | `pesoActual × proteinaPorKg`                                        |

`TipoObjetivo`:

| Caso              | Ajuste calórico | Descripción                         |
|-------------------|-----------------|-------------------------------------|
| `.perdida`        | -500 kcal       | Déficit moderado                    |
| `.mantenimiento`  | 0               | Mantener composición                |
| `.ganancia`       | +300 kcal       | Superávit para hipertrofia          |

Solo un `Objetivo.activo == true` debe existir a la vez. Cuando el onboarding crea uno nuevo, desactiva los anteriores.

---

## `DiaRegistro` y `ComidaRegistro`

Registro diario combinando los datos contextuales de Whoop con las comidas planificadas y consumidas.

```swift
@Model
final class DiaRegistro {
    var id: UUID
    var fecha: Date

    // Datos de Whoop del día
    var recoveryScore: Double?
    var strainScore: Double?
    var hrv: Double?
    var restingHR: Double?
    var sleepScore: Double?
    var sleepDuration: Double?
    var kilojoules: Double?
    var workoutType: String?

    // Comidas serializadas a JSON (string)
    var comidasPlanificadas: String?
    var comidasReales: String?

    // Totales del día
    var caloriasConsumidas: Double
    var proteinaConsumida: Double
    var carbohidratosConsumidos: Double
    var grasaConsumida: Double

    // Meta ajustada por Whoop
    var caloriasMeta: Double
    var proteinaMeta: Double
}
```

`ajustarMetasConWhoop(objetivoBase:)` recalcula `caloriasMeta` aplicando ±30 kcal por punto de strain sobre/bajo 10, reduce 5 % si recovery < 50 % y suma 50 % de los kilojoules quemados.

`ComidaRegistro` es `Codable` y se persiste como JSON dentro de `comidasPlanificadas` / `comidasReales`:

```swift
struct ComidaRegistro: Codable, Identifiable {
    var id: UUID
    var tipo: TipoComida
    var alimentoNombre: String
    var cantidad: Double
    var unidad: String
    var calorias: Double
    var proteina: Double
    var carbohidratos: Double
    var grasa: Double
    var hora: Date

    enum TipoComida: String, Codable, CaseIterable {
        case desayuno, almuerzo, cena, snack, preEntreno, postEntreno
    }
}
```

---

## `WhoopDailySnapshot`, `WorkoutSummary`, `WhoopWeeklyAnalytics`

Definidos en `WhoopHistory.swift`.

### `WhoopDailySnapshot`

Snapshot diario persistido por `WhoopSyncService` para soportar la pestaña Historial y dar fallback al Dashboard cuando los endpoints "live" tardan en responder.

```swift
@Model
final class WhoopDailySnapshot {
    var id: UUID
    var date: Date              // 00:00 UTC del día
    var syncedAt: Date

    // Recovery
    var recoveryScore: Double?
    var hrvRmssd: Double?
    var restingHeartRate: Double?
    var spo2Percentage: Double?
    var skinTempCelsius: Double?

    // Cycle / Strain
    var strain: Double?
    var kilojoules: Double?
    var averageHeartRate: Int?
    var maxHeartRate: Int?

    // Sleep
    var sleepDurationMs: Int?
    var sleepPerformance: Double?
    var sleepEfficiency: Double?
    var sleepConsistency: Double?
    var remSleepMs: Int?
    var deepSleepMs: Int?
    var lightSleepMs: Int?
    var awakeMs: Int?
    var sleepDebtMilli: Int?    // need_from_sleep_debt_milli desde Whoop

    // Workouts del día — JSON-encoded array
    var workoutsJson: String?
}
```

Propiedades computadas:

- `caloriesBurned`: `(kilojoules ?? 0) / 4.184`.
- `sleepHours`: `sleepDurationMs / 1000 / 3600`.
- `workouts`: decodificación JSON a `[WorkoutSummary]`.

### `WorkoutSummary`

```swift
struct WorkoutSummary: Codable, Identifiable {
    var id: String
    var sportId: Int?
    var sportName: String?
    var start: Date
    var end: Date
    var strain: Double?
    var kilojoules: Double?
    var averageHeartRate: Int?
    var maxHeartRate: Int?
    var distanceMeters: Double?

    var durationMinutes: Double { end.timeIntervalSince(start) / 60 }
    var caloriesBurned:  Double { (kilojoules ?? 0) / 4.184 }
}
```

### `WhoopWeeklyAnalytics`

Estructura **no persistida** — se recalcula a partir de los snapshots cada vez que el sync corre o que la pestaña Historial aparece.

```swift
struct WhoopWeeklyAnalytics {
    let snapshots: [WhoopDailySnapshot]
    var avgRecovery: Double?
    var avgStrain: Double?
    var avgSleepHours: Double?
    var avgHRV: Double?
    var avgCaloriesBurned: Double?

    var totalCaloriesBurned: Double
    var totalWorkouts: Int
    var workoutDays: Int

    var recoveryTrend: Trend     // .up / .down / .stable
    var strainTrend: Trend
    var sleepTrend: Trend

    var sleepDebtHours: Double   // desde la API si está, fallback computado
    var workoutsByType: [String: Int]
}
```

`generatePromptContext()` produce el bloque "HISTÓRICO ÚLTIMOS N DÍAS" que se inyecta tanto al prompt del plan diario como al system prompt del Coach.

---

## `UserPreferences`

Preferencias alimentarias del usuario. Singleton lógico (`PreferenciasComidaView` siempre opera sobre el primero del query).

```swift
@Model
final class UserPreferences {
    var id: UUID
    var cuisinesRaw: [String]    // raw values de Cuisine
    var dietaryRaw: [String]     // raw values de DietaryRestriction
    var allergies: String        // free-form
    var dislikes: String         // free-form
    var extraNotes: String?      // opcional: notas adicionales que van al prompt
    var fechaCreacion: Date

    var cuisines: [Cuisine]              { ... }
    var dietary:  [DietaryRestriction]   { ... }
    var extraNotesText: String           { get/set }
}
```

`extraNotes` es opcional para permitir migración lightweight de SwiftData con filas existentes.

### `Cuisine`

| Caso             | Emoji | Hint que va al prompt                                                              |
|------------------|-------|------------------------------------------------------------------------------------|
| `.colombiana`    | 🇨🇴   | "platos colombianos tradicionales (Bandeja Paisa, Sancocho, Ajiaco, Arepa con Huevo, Arroz con Pollo, Patacones)" |
| `.mexicana`      | 🌮    | "tacos, burritos, pozole, chilaquiles, enchiladas, tinga"                          |
| `.mediterranea`  | 🫒    | "ensaladas griegas, pescados, hummus, falafel, tabule, paella"                     |
| `.asiatica`      | 🥢    | "arroz frito, stir-fry, ramen, sushi bowls, pho, curry"                            |
| `.italiana`      | 🍝    | "pastas, risotto, minestrone, pollo a la parmigiana, ensaladas caprese"            |
| `.americana`     | 🍔    | "bowls, hamburguesas magras, ensaladas, BBQ chicken"                               |
| `.peruana`       | 🇵🇪   | "ceviche, lomo saltado, ají de gallina, causa, arroz chaufa"                       |
| `.sinPreferencia`| ✨     | "comida casera saludable internacional, variada"                                   |

### `DietaryRestriction`

| Caso            | Icono SF              | Regla que va al prompt                                  |
|-----------------|-----------------------|---------------------------------------------------------|
| `.vegetariano`  | `leaf.fill`           | sin carne ni pescado (puede incluir huevos y lácteos)   |
| `.vegano`       | `carrot.fill`         | 100 % basado en plantas, sin productos animales         |
| `.pescetariano` | `fish.fill`           | sin carnes rojas ni de ave (sí pescado y mariscos)      |
| `.sinGluten`    | `circle.slash`        | sin trigo, cebada, centeno                              |
| `.sinLacteos`   | `drop.fill`           | sin leche, queso, yogurt ni derivados                   |
| `.bajoCarbo`    | `chart.line.downtrend.xyaxis` | máximo 100 g de carbohidratos al día           |

`Cuisine.promptHint` y `DietaryRestriction.promptRule` se concatenan en el system prompt de `NutritionAIService.buildInstructions()`.

---

## `ChatMessage`

Persistencia del chat del Coach.

```swift
enum ChatRole: String, Codable {
    case user, assistant, system
}

@Model
final class ChatMessage {
    var id: UUID
    var roleRaw: String
    var content: String
    var timestamp: Date

    var role: ChatRole { ChatRole(rawValue: roleRaw) ?? .user }

    init(role: ChatRole, content: String, timestamp: Date = Date())
}
```

`CoachView` consume los mensajes ordenados ascendentemente por timestamp con `@Query(sort: \ChatMessage.timestamp, order: .forward)`. El botón de reset borra todos los `ChatMessage` y reinstancia la sesión del modelo.

---

## Modelos `@Generable` (Foundation Models)

Definidos como `private struct` dentro de `NutritionAIService.swift` — los consume el modelo cuando se llama `session.respond(to:generating:)`.

```swift
@Generable
private struct PlanGenerado {
    @Guide(description: "Análisis personalizado en 1-2 frases del estado del usuario y por qué este plan")
    let resumen: String

    @Guide(description: "Calorías totales del día ajustadas según objetivo y estado físico")
    let caloriasTotales: Int

    @Guide(description: "Proteína total del día en gramos")
    let proteinaTotal: Int

    @Guide(description: "Comidas del día en orden cronológico: desayuno, almuerzo, snack, cena")
    let comidas: [ComidaGenerada]

    @Guide(description: "2 a 3 consejos cortos de hidratación, recuperación o nutrición")
    let consejos: [String]
}

@Generable
private struct ComidaGenerada {
    @Guide(description: "Tipo de comida, uno de: Desayuno, Almuerzo, Snack, Cena")
    let tipo: String
    @Guide(description: "Nombre del plato según el estilo de cocina del usuario")
    let nombrePlato: String
    @Guide(description: "Descripción breve del plato en 1 frase")
    let descripcion: String
    @Guide(description: "Ingredientes con cantidades concretas")
    let ingredientes: [IngredienteGenerado]
    let calorias: Int
    let proteina: Int
    let carbohidratos: Int
    let grasa: Int
}

@Generable
private struct IngredienteGenerado {
    let nombre: String
    @Guide(description: "Cantidad con unidad concreta: '100g', '2 unidades', '1 taza', '50ml'")
    let cantidad: String
    @Guide(description: "Calorías aproximadas del ingrediente")
    let calorias: Int
}
```

`@Guide` no cambia el JSON Schema final, pero el modelo lo usa para entender mejor la intención de cada campo.

### Display models

Una vez que el modelo responde, `mapToDisplay(_:fecha:)` convierte el output a structs públicos consumidos por la UI:

```swift
struct PlanDiario {
    let fecha: Date
    let resumenEstado: String
    let caloriasTotales: Int
    let proteinaTotales: Int
    let comidas: [RecomendacionComida]
    let consejos: [String]
}

struct RecomendacionComida: Identifiable {
    let id: UUID
    let tipo: String
    let nombrePlato: String
    let descripcion: String
    let ingredientes: [Ingrediente]
    let calorias, proteina, carbohidratos, grasa: Int
}

struct Ingrediente: Identifiable {
    let id: UUID
    let nombre: String
    let cantidad: String
    let calorias: Int
}
```

Esto desacopla la representación interna del LLM del modelo de UI: `regenerarComida(at:)` reemplaza una sola entrada de `comidas` y recalcula los totales.

---

## `HealthSummary`

Definido en `HealthKitService.swift`. Snapshot empaquetado de Apple Health para inyectar a la UI y al LLM.

```swift
struct HealthSummary {
    // Body composition
    var weightKg, heightCm, bodyFatPercent, leanMassKg, bmi: Double?

    // Activity hoy
    var stepsToday: Int?
    var activeKcalToday, basalKcalToday, distanceKmToday: Double?
    var exerciseMinutesToday, standHoursToday, flightsClimbedToday: Int?

    // Vitales (último valor disponible)
    var restingHeartRate, hrvMs, spo2Percent, respiratoryRate, vo2Max: Double?

    // Sueño anoche
    var sleepHoursLastNight, sleepEfficiency: Double?

    // Nutrición ya consumida (cross-check)
    var loggedKcalToday, loggedProteinToday, loggedCarbsToday, loggedFatToday, waterMlToday: Double?

    // Workouts últimos 7 días
    var workoutsLast7DaysCount: Int = 0
    var workoutsLast7DaysKcal: Double = 0
    var topWorkoutTypes: [String] = []

    // Mindfulness
    var mindfulMinutesToday: Int?

    var hasAnyData: Bool { ... }
    func generatePromptContext() -> String
}
```

`generatePromptContext()` produce el bloque "DATOS DE APPLE HEALTH:" que se concatena al prompt del plan diario y al system prompt del Coach.

---

## `CoachContext`

Definido en `CoachChatService.swift`. Bundle de todo lo que el Coach necesita saber del usuario:

```swift
struct CoachContext {
    var userName: String?
    var objetivo: Objetivo?
    var preferences: UserPreferences?
    var recoveryScore, strainScore, sleepHours, hrv: Double?
    var weeklyAnalytics: WhoopWeeklyAnalytics?
    var healthSummary: HealthSummary?
    var currentPlan: PlanDiario?
    var totalAlimentos: Int = 0
    var ultimasComidas: [String] = []
}
```

`CoachView.buildContext()` construye este struct combinando Whoop live + último snapshot + preferences + analytics + HealthKit + plan + últimas comidas extraídas de los `DiaRegistro`. `CoachChatService.buildInstructions(context:)` lo serializa en bloques y lo pasa como instructions del `LanguageModelSession`.
