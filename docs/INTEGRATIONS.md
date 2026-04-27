# Integraciones Externas

## 1. Whoop API v2

### Descripcion

Whoop es un wearable de fitness que trackea recovery, strain, sueno y HRV. Usamos la **API v2** para acceder a estos datos y personalizar recomendaciones nutricionales.

**Documentacion oficial**: [developer.whoop.com](https://developer.whoop.com)

### Datos que Obtenemos de Whoop

| Metrica | Descripcion | Uso en la App |
|---------|-------------|---------------|
| **Recovery Score** | Porcentaje de recuperacion (0-100%) | Ajustar calorias del dia |
| **Strain** | Nivel de esfuerzo acumulado (0-21) | Calcular necesidad energetica |
| **HRV** | Variabilidad del ritmo cardiaco (ms) | Indicador de estado fisico |
| **Resting Heart Rate** | Frecuencia cardiaca en reposo | Indicador de recuperacion |
| **Sleep Hours** | Horas de sueno | Ajustar recomendaciones |
| **Sleep Performance** | Calidad del sueno (%) | Contexto para IA |
| **Workouts** | Entrenamientos realizados | Calcular gasto calorico |
| **User Profile** | Nombre del usuario | Personalizacion |

### Autenticacion: OAuth 2.0

```
┌─────────────┐                                    ┌─────────────┐
│   iOS App   │                                    │   Whoop     │
└──────┬──────┘                                    └──────┬──────┘
       │                                                  │
       │  1. User taps "Conectar Whoop"                   │
       │─────────────────────────────────────────────────►│
       │     GET /oauth/oauth2/auth                       │
       │     ?client_id=xxx                               │
       │     &redirect_uri=ducode://oauth/callback        │
       │     &response_type=code                          │
       │     &scope=read:recovery read:cycles...          │
       │                                                  │
       │  2. User logs in & authorizes                    │
       │◄─────────────────────────────────────────────────│
       │     302 Redirect to ducode://oauth/callback      │
       │     ?code=AUTHORIZATION_CODE                     │
       │                                                  │
       │  3. Exchange code for token                      │
       │─────────────────────────────────────────────────►│
       │     POST /oauth/oauth2/token                     │
       │     grant_type=authorization_code                │
       │     code=AUTHORIZATION_CODE                      │
       │     client_id & client_secret                    │
       │                                                  │
       │  4. Receive tokens                               │
       │◄─────────────────────────────────────────────────│
       │     { access_token, expires_in, scope }          │
       │                                                  │
```

### Endpoints Utilizados (API v2)

| Endpoint | Metodo | Descripcion | Scope Requerido |
|----------|--------|-------------|-----------------|
| `/v2/user/profile/basic` | GET | Perfil del usuario | `read:profile` |
| `/v2/recovery` | GET | Recovery scores (paginado) | `read:recovery` |
| `/v2/cycle` | GET | Ciclos fisiologicos/Strain (paginado) | `read:cycles` |
| `/v2/activity/sleep` | GET | Datos de sueno (paginado) | `read:sleep` |
| `/v2/activity/workout` | GET | Entrenamientos (paginado) | `read:workout` |

**Base URL**: `https://api.prod.whoop.com/developer/v2`

### Estructura de Respuestas

#### User Profile
```json
{
  "user_id": 27249357,
  "email": "usuario@email.com",
  "first_name": "Juan",
  "last_name": "Du"
}
```

#### Recovery
```json
{
  "records": [{
    "cycle_id": 1236442864,
    "sleep_id": "3ab78770-abd8-480b-a101-dd8b24040ffd",
    "user_id": 27249357,
    "created_at": "2026-01-04T16:09:47.581Z",
    "updated_at": "2026-01-04T16:09:47.581Z",
    "score_state": "SCORED",
    "score": {
      "user_calibrating": false,
      "recovery_score": 49.0,
      "resting_heart_rate": 63.0,
      "hrv_rmssd_milli": 36.088436,
      "spo2_percentage": 97.36364,
      "skin_temp_celsius": 32.373
    }
  }],
  "next_token": "eyIkIjoib0AxIiwibyI6MX0="
}
```

#### Cycle (Strain)
```json
{
  "records": [{
    "id": 1236442864,
    "user_id": 27249357,
    "created_at": "2026-01-04T16:09:42.407Z",
    "updated_at": "2026-01-05T06:47:56.302Z",
    "start": "2026-01-04T06:35:03.260Z",
    "end": null,
    "timezone_offset": "-05:00",
    "score_state": "SCORED",
    "score": {
      "strain": 6.265218,
      "kilojoule": 8003.789,
      "average_heart_rate": 69,
      "max_heart_rate": 144
    }
  }],
  "next_token": "..."
}
```

#### Workout
```json
{
  "records": [{
    "id": "8efe9f39-c0cb-48d7-a7df-4d4c3bacfe4b",
    "user_id": 27249357,
    "created_at": "2026-01-05T05:30:36.186Z",
    "start": "2026-01-05T04:35:32.000Z",
    "end": "2026-01-05T05:16:35.000Z",
    "timezone_offset": "-05:00",
    "sport_name": "cycling",
    "score_state": "SCORED",
    "score": {
      "strain": 6.024919,
      "average_heart_rate": 114,
      "max_heart_rate": 144,
      "kilojoule": 754.39343,
      "percent_recorded": 1.0,
      "zone_durations": {
        "zone_zero_milli": 0,
        "zone_one_milli": 120000,
        "zone_two_milli": 300000,
        "zone_three_milli": 180000,
        "zone_four_milli": 60000,
        "zone_five_milli": 0
      }
    }
  }]
}
```

#### Sleep
```json
{
  "records": [{
    "id": "3ab78770-abd8-480b-a101-dd8b24040ffd",
    "user_id": 27249357,
    "created_at": "2026-01-04T16:09:47.581Z",
    "start": "2026-01-04T04:30:00.000Z",
    "end": "2026-01-04T11:30:00.000Z",
    "score_state": "SCORED",
    "score": {
      "stage_summary": {
        "total_in_bed_time_milli": 25200000,
        "total_awake_time_milli": 1800000,
        "total_light_sleep_time_milli": 10800000,
        "total_slow_wave_sleep_time_milli": 5400000,
        "total_rem_sleep_time_milli": 7200000,
        "sleep_cycle_count": 4,
        "disturbance_count": 2
      },
      "sleep_needed": {
        "baseline_milli": 28800000,
        "need_from_sleep_debt_milli": 3600000,
        "need_from_recent_strain_milli": 1800000
      },
      "respiratory_rate": 14.5,
      "sleep_performance_percentage": 85.0,
      "sleep_efficiency_percentage": 92.0
    }
  }]
}
```

### Notas Importantes de la API v2

1. **IDs mixtos**: Algunos IDs son enteros (`cycle_id`), otros son UUIDs string (`sleep_id`, `workout.id`)
2. **score_state**: Puede ser `SCORED`, `PENDING_SCORE`, o `UNSCORABLE`
3. **score opcional**: Solo presente cuando `score_state` es `SCORED`
4. **Paginacion**: Usa `next_token` para obtener mas registros
5. **Numeros flotantes**: Algunos valores pueden tener precision extendida

### Manejo de Tokens

```swift
// Guardado seguro en Keychain
KeychainHelper.save(key: "whoop_access_token", value: token)

// Refresh automatico cuando expira (401)
if httpResponse.statusCode == 401 {
    if await refreshAccessToken() {
        // Reintentar request original
    }
}
```

### Interpretacion de Metricas

#### Recovery Score
| Rango | Estado | Recomendacion Nutricional |
|-------|--------|---------------------------|
| 67-100% | Verde (Alto) | Calorias normales, puede entrenar fuerte |
| 34-66% | Amarillo (Medio) | Reducir 5-10% calorias, entreno moderado |
| 0-33% | Rojo (Bajo) | Reducir 10-15% calorias, descanso |

#### Strain
| Rango | Intensidad | Ajuste Calorico |
|-------|------------|-----------------|
| 0-9 | Bajo | Base |
| 10-14 | Moderado | +200-400 kcal |
| 15-18 | Alto | +400-600 kcal |
| 18-21 | Extremo | +600-800 kcal |

---

## 2. Foundation Models (Apple Intelligence)

### Descripcion
Apple Intelligence ejecuta un modelo de lenguaje **on-device** vía el framework `FoundationModels` (iOS 26+). DucodeApp lo usa para generar planes de comida personalizados basados en el contexto del usuario y datos de Whoop.

### Autenticacion
**Ninguna**. El modelo corre 100% en el dispositivo. No hay API key, ni costo, ni envío de datos a la nube.

### Disponibilidad

```swift
import FoundationModels

let availability = SystemLanguageModel.default.availability
// .available
// .unavailable(.deviceNotEligible)         → no soporta Apple Intelligence
// .unavailable(.appleIntelligenceNotEnabled) → usuario no la activó
// .unavailable(.modelNotReady)             → descargándose
```

### Generación con structured output

Se usa `@Generable` para garantizar que el modelo devuelva JSON tipado, sin parseo frágil:

```swift
@Generable
private struct PlanGenerado {
    @Guide(description: "Análisis breve del estado y razón del plan")
    let resumen: String
    let caloriasTotales: Int
    let proteinaTotal: Int
    let comidas: [ComidaGenerada]
    let consejos: [String]
}

let session = LanguageModelSession(instructions: instructions)
let response = try await session.respond(
    to: prompt,
    generating: PlanGenerado.self
)
let plan = response.content  // Ya tipado y validado
```

### Estructura del Prompt

El prompt se construye dinamicamente con:

```
1. OBJETIVO DEL USUARIO
   - Tipo: Perdida/Mantenimiento/Ganancia
   - Peso actual y meta
   - Calorias y proteina objetivo

2. ESTADO ACTUAL (Whoop)
   - Recovery score
   - Strain
   - Horas de sueno
   - Entrenamiento previsto

3. HISTORICO SEMANAL (Whoop, 7 días)

4. ALIMENTOS DISPONIBLES
   Lista de alimentos con macros
```

Las reglas (rol del nutricionista, ajuste por recovery, formato de comidas) van en `instructions` de la sesión.

### Requisitos del dispositivo

- iPhone 15 Pro / Pro Max o iPhone 16+ (con chip que soporte Apple Intelligence)
- iOS 26+
- Apple Intelligence activada en Ajustes
- Modelo on-device descargado (~3GB la primera vez)

### Costo

**Cero**. Es local, no hay tokens facturados.

---

## 3. Deep Links (URL Scheme)

### Configuracion

**Info.plist:**
```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>ducode</string>
    </array>
  </dict>
</array>
```

### Manejo en App

```swift
// En DucodeApp.swift
.onOpenURL { url in
    // url = ducode://oauth/callback?code=xxx
    if url.scheme == "ducode" {
        Task {
            await whoopService.handleOAuthCallback(url: url)
        }
    }
}
```

### URLs Soportadas

| URL | Accion |
|-----|--------|
| `ducode://oauth/callback?code=xxx` | Procesar OAuth callback de Whoop |

---

## Diagrama de Integraciones

```
                    ┌─────────────────┐
                    │    DucodeApp    │
                    └────────┬────────┘
                             │
           ┌─────────────────┼─────────────────┐
           │                 │                 │
           ▼                 ▼                 ▼
    ┌─────────────┐   ┌──────────────┐   ┌─────────────┐
    │   Whoop     │   │  Foundation  │   │   iOS       │
    │   API v2    │   │   Models     │   │  Keychain   │
    ├─────────────┤   ├──────────────┤   ├─────────────┤
    │ OAuth 2.0   │   │ On-device    │   │ Secure      │
    │ REST API    │   │ @Generable   │   │ Storage     │
    │ JSON        │   │ Sin costo    │   │             │
    └─────────────┘   └──────────────┘   └─────────────┘
           │                 │                 │
    ┌──────┴──────┐   ┌──────┴──────┐   ┌──────┴──────┐
    │ Recovery    │   │ Nutrition   │   │ Access      │
    │ Strain      │   │ Plans       │   │ Token       │
    │ Sleep       │   │             │   │             │
    │ Workouts    │   │             │   │             │
    │ Profile     │   │             │   │             │
    └─────────────┘   └─────────────┘   └─────────────┘
```
