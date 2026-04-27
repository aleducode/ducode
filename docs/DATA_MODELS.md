# Modelos de Datos

## Diagrama Entidad-Relación

```
┌─────────────────────────────────────────────────────────────────────────┐
│                            SwiftData Models                              │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌─────────────────┐                           ┌─────────────────┐      │
│  │    Alimento     │                           │    Objetivo     │      │
│  ├─────────────────┤                           ├─────────────────┤      │
│  │ id: UUID        │                           │ id: UUID        │      │
│  │ nombre: String  │                           │ tipo: Enum      │      │
│  │ proteina: Double│                           │ pesoActual: Dbl │      │
│  │ carbohidr: Dbl  │                           │ pesoMeta: Double│      │
│  │ grasa: Double   │                           │ altura: Double  │      │
│  │ calorias: Double│                           │ edad: Int       │      │
│  │ cantidadDisp:Dbl│                           │ nivelActividad  │      │
│  │ unidad: String  │                           │ proteinaPorKg   │      │
│  │ fechaAgregado   │                           │ fechaCreacion   │      │
│  │ activo: Bool    │                           │ activo: Bool    │      │
│  └────────┬────────┘                           └────────┬────────┘      │
│           │                                             │               │
│           │ usado en                                    │ define        │
│           ▼                                             ▼               │
│  ┌─────────────────────────────────────────────────────────────────┐   │
│  │                         DiaRegistro                              │   │
│  ├─────────────────────────────────────────────────────────────────┤   │
│  │ id: UUID                                                         │   │
│  │ fecha: Date                                                      │   │
│  │ ─────────────────── Datos Whoop ──────────────────────────────  │   │
│  │ recoveryScore: Double?                                           │   │
│  │ strainScore: Double?                                             │   │
│  │ hrv: Double?                                                     │   │
│  │ restingHR: Double?                                               │   │
│  │ sleepScore: Double?                                              │   │
│  │ sleepDuration: Double?                                           │   │
│  │ kilojoules: Double?                                              │   │
│  │ workoutType: String?                                             │   │
│  │ ─────────────────── Comidas ─────────────────────────────────── │   │
│  │ comidasPlanificadas: String? (JSON)                              │   │
│  │ comidasReales: String? (JSON)                                    │   │
│  │ ─────────────────── Totales ─────────────────────────────────── │   │
│  │ caloriasConsumidas: Double                                       │   │
│  │ proteinaConsumida: Double                                        │   │
│  │ carbohidratosConsumidos: Double                                  │   │
│  │ grasaConsumida: Double                                           │   │
│  │ ─────────────────── Metas ──────────────────────────────────── │   │
│  │ caloriasMeta: Double                                             │   │
│  │ proteinaMeta: Double                                             │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## Modelo: Alimento

Representa un alimento disponible en el inventario del usuario.

```swift
@Model
final class Alimento {
    var id: UUID
    var nombre: String
    var proteina: Double      // gramos por porción
    var carbohidratos: Double // gramos por porción
    var grasa: Double         // gramos por porción
    var calorias: Double      // kcal por porción
    var cantidadDisponible: Double
    var unidad: String        // "g", "ml", "porción", "unidad"
    var fechaAgregado: Date
    var activo: Bool          // false = agotado/oculto
}
```

**Ejemplo de datos:**
| nombre | proteína | carbos | grasa | calorías | cantidad | unidad |
|--------|----------|--------|-------|----------|----------|--------|
| Pollo pechuga | 31 | 0 | 3.6 | 165 | 500 | g |
| Arroz blanco | 2.7 | 28 | 0.3 | 130 | 1000 | g |
| Huevo | 13 | 1.1 | 11 | 155 | 12 | unidad |

## Modelo: Objetivo

Define las metas nutricionales del usuario.

```swift
@Model
final class Objetivo {
    var id: UUID
    var tipo: TipoObjetivo    // .perdida, .mantenimiento, .ganancia
    var pesoActual: Double    // kg
    var pesoMeta: Double      // kg
    var altura: Double        // cm
    var edad: Int
    var nivelActividad: Double // 1.2 - 1.9
    var proteinaPorKg: Double  // gramos de proteína por kg
    var fechaCreacion: Date
    var activo: Bool
}

enum TipoObjetivo {
    case perdida       // -500 kcal del TDEE
    case mantenimiento // TDEE exacto
    case ganancia      // +300 kcal del TDEE
}
```

**Cálculos derivados:**
```
TMB (Mifflin-St Jeor) = (10 × peso) + (6.25 × altura) - (5 × edad) + 5
TDEE = TMB × nivelActividad
Calorías Objetivo = TDEE + ajuste según tipo
Proteína Objetivo = peso × proteinaPorKg
```

## Modelo: DiaRegistro

Registro diario que combina datos de Whoop con consumo de alimentos.

```swift
@Model
final class DiaRegistro {
    var id: UUID
    var fecha: Date

    // Datos importados de Whoop
    var recoveryScore: Double?
    var strainScore: Double?
    var hrv: Double?
    var restingHR: Double?
    var sleepScore: Double?
    var sleepDuration: Double?
    var kilojoules: Double?
    var workoutType: String?

    // Comidas (JSON serializado)
    var comidasPlanificadas: String?  // Plan generado por IA
    var comidasReales: String?         // Lo que realmente comió

    // Totales calculados
    var caloriasConsumidas: Double
    var proteinaConsumida: Double
    var carbohidratosConsumidos: Double
    var grasaConsumida: Double

    // Metas del día (ajustadas por Whoop)
    var caloriasMeta: Double
    var proteinaMeta: Double
}
```

## Estructura: ComidaRegistro

Estructura auxiliar para serializar comidas individuales.

```swift
struct ComidaRegistro: Codable, Identifiable {
    var id: UUID
    var tipo: TipoComida      // .desayuno, .almuerzo, etc.
    var alimentoNombre: String
    var cantidad: Double
    var unidad: String
    var calorias: Double
    var proteina: Double
    var carbohidratos: Double
    var grasa: Double
    var hora: Date
}

enum TipoComida {
    case desayuno
    case almuerzo
    case cena
    case snack
    case preEntreno
    case postEntreno
}
```

## Modelos de API (Whoop)

Estructuras para deserializar respuestas de Whoop:

```swift
// Recovery
struct WhoopRecovery {
    let cycleId: Int
    let score: RecoveryScore

    struct RecoveryScore {
        let recoveryScore: Double    // 0-100
        let restingHeartRate: Double // bpm
        let hrvRmssd: Double         // ms
        let spo2Percentage: Double?
        let skinTempCelsius: Double?
    }
}

// Cycle (Strain)
struct WhoopCycle {
    let id: Int
    let score: CycleScore?

    struct CycleScore {
        let strain: Double           // 0-21
        let kilojoule: Double
        let averageHeartRate: Int
        let maxHeartRate: Int
    }
}

// Sleep
struct WhoopSleep {
    let id: Int
    let score: SleepScore?

    struct SleepScore {
        let sleepPerformancePercentage: Double?
        let stageSummary: StageSummary
    }
}
```

## Modelo de IA (Foundation Models @Generable)

Estructura del plan generado on-device por Apple Intelligence (`PlanGenerado` → `PlanDiario`):

```swift
struct PlanDiario {
    let fecha: Date
    let resumenEstado: String
    let caloriasTotales: Int
    let proteinaTotales: Int
    let comidas: [RecomendacionComida]
    let consejos: [String]
}

struct RecomendacionComida {
    let tipo: String           // "Desayuno", "Almuerzo", etc.
    let descripcion: String
    let alimentos: [String]    // ["Avena - 80g", "Plátano - 1 unidad"]
    let calorias: Int
    let proteina: Int
    let carbohidratos: Int
    let grasa: Int
}
```

## Relaciones de Datos

```
Usuario
    │
    ├── tiene un ──► Objetivo (activo)
    │
    ├── tiene muchos ──► Alimentos (inventario)
    │
    └── tiene muchos ──► DiaRegistro (historial)
                              │
                              ├── datos de ──► Whoop (importados)
                              │
                              ├── plan de ──► Foundation Models (on-device)
                              │
                              └── contiene ──► ComidaRegistro[] (manual)
```
