# Integraciones Externas

## 1. Whoop API

### Descripción
Whoop es un wearable de fitness que trackea recovery, strain, sueño y HRV. La API permite acceder a estos datos para personalizar recomendaciones.

### Autenticación: OAuth 2.0

```
┌─────────────┐                                    ┌─────────────┐
│   iOS App   │                                    │   Whoop     │
└──────┬──────┘                                    └──────┬──────┘
       │                                                  │
       │  1. User taps "Conectar Whoop"                   │
       │────────────────────────────────────────────────► │
       │     GET /oauth/oauth2/auth                       │
       │     ?client_id=xxx                               │
       │     &redirect_uri=ducode://oauth/callback        │
       │     &response_type=code                          │
       │     &scope=read:recovery read:cycles...          │
       │                                                  │
       │  2. User logs in & authorizes                    │
       │◄──────────────────────────────────────────────── │
       │     302 Redirect to ducode://oauth/callback      │
       │     ?code=AUTHORIZATION_CODE                     │
       │                                                  │
       │  3. Exchange code for token                      │
       │────────────────────────────────────────────────► │
       │     POST /oauth/oauth2/token                     │
       │     grant_type=authorization_code                │
       │     code=AUTHORIZATION_CODE                      │
       │     client_id & client_secret                    │
       │                                                  │
       │  4. Receive tokens                               │
       │◄──────────────────────────────────────────────── │
       │     { access_token, refresh_token, expires_in }  │
       │                                                  │
```

### Endpoints Utilizados

| Endpoint | Método | Descripción | Scope Requerido |
|----------|--------|-------------|-----------------|
| `/v1/user/profile/basic` | GET | Perfil del usuario | `read:profile` |
| `/v1/recovery` | GET | Recovery scores | `read:recovery` |
| `/v1/cycle` | GET | Strain diario | `read:cycles` |
| `/v1/activity/sleep` | GET | Datos de sueño | `read:sleep` |
| `/v1/activity/workout` | GET | Entrenamientos | `read:workout` |

### Respuestas de Ejemplo

**Recovery:**
```json
{
  "records": [{
    "cycle_id": 12345,
    "score": {
      "recovery_score": 78,
      "resting_heart_rate": 52,
      "hrv_rmssd_milli": 45.2,
      "spo2_percentage": 97.5,
      "skin_temp_celsius": 36.8
    }
  }]
}
```

**Cycle (Strain):**
```json
{
  "records": [{
    "id": 67890,
    "score": {
      "strain": 14.2,
      "kilojoule": 2850,
      "average_heart_rate": 72,
      "max_heart_rate": 175
    }
  }]
}
```

### Configuración Requerida

1. Registrarse en [developer.whoop.com](https://developer.whoop.com)
2. Crear una aplicación
3. Configurar redirect URI: `ducode://oauth/callback`
4. Obtener `client_id` y `client_secret`
5. Solicitar scopes necesarios

### Manejo de Tokens

```swift
// Guardado seguro en Keychain
KeychainHelper.save(key: "whoop_access_token", value: token)
KeychainHelper.save(key: "whoop_refresh_token", value: refresh)

// Refresh automático cuando expira (401)
if httpResponse.statusCode == 401 {
    if await refreshAccessToken() {
        // Reintentar request original
    }
}
```

---

## 2. Claude API (Anthropic)

### Descripción
Claude es un LLM de Anthropic usado para generar planes de comida personalizados basados en el contexto del usuario.

### Autenticación
API Key simple en header `x-api-key`.

### Endpoint

```
POST https://api.anthropic.com/v1/messages

Headers:
  Content-Type: application/json
  x-api-key: YOUR_API_KEY
  anthropic-version: 2023-06-01

Body:
{
  "model": "claude-sonnet-4-20250514",
  "max_tokens": 2000,
  "messages": [
    {"role": "user", "content": "...prompt..."}
  ]
}
```

### Estructura del Prompt

El prompt se construye dinámicamente con:

```
1. ROL
   "Eres un nutricionista deportivo experto..."

2. OBJETIVO DEL USUARIO
   - Tipo: Pérdida/Mantenimiento/Ganancia
   - Peso actual y meta
   - Calorías y proteína objetivo

3. ESTADO ACTUAL (Whoop)
   - Recovery score
   - Strain de ayer
   - Horas de sueño
   - Entrenamiento previsto

4. ALIMENTOS DISPONIBLES
   Lista de alimentos con macros

5. INSTRUCCIONES
   - Ajustar por recovery
   - Usar solo alimentos listados
   - Distribuir proteína

6. FORMATO DE RESPUESTA
   JSON estructurado
```

### Respuesta Esperada

```json
{
  "resumen": "Con 78% recovery y entrenamiento de fuerza previsto...",
  "calorias_ajustadas": 2400,
  "proteina_total": 160,
  "comidas": [
    {
      "tipo": "Desayuno",
      "hora_sugerida": "7:30",
      "descripcion": "Desayuno alto en proteína para día de entrenamiento",
      "alimentos": ["Avena - 80g", "Whey protein - 30g", "Plátano - 1 unidad"],
      "calorias": 520,
      "proteina": 45,
      "carbohidratos": 65,
      "grasa": 8
    },
    ...
  ],
  "consejos": [
    "Hidratarse bien antes del entrenamiento",
    "Consumir proteína dentro de 2h post-entreno"
  ]
}
```

### Parsing de Respuesta

```swift
// Limpiar posible markdown
let cleanJson = response
    .replacingOccurrences(of: "```json", with: "")
    .replacingOccurrences(of: "```", with: "")

// Parsear JSON
let json = try JSONSerialization.jsonObject(with: data)

// Extraer datos
let comidas = json["comidas"] as? [[String: Any]]
```

### Consideraciones de Costo

| Modelo | Input | Output | Estimado/día |
|--------|-------|--------|--------------|
| claude-sonnet-4-20250514 | $3/1M tokens | $15/1M tokens | ~$0.02-0.05 |

Para uso personal: ~$1-5 USD/mes

---

## 3. Deep Links (URL Scheme)

### Configuración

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
    if url.scheme == "ducode" && url.host == "oauth" {
        Task {
            await whoopService.handleOAuthCallback(url: url)
        }
    }
}
```

### URLs Soportadas

| URL | Acción |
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
    ┌─────────────┐   ┌─────────────┐   ┌─────────────┐
    │   Whoop     │   │   Claude    │   │   iOS       │
    │    API      │   │    API      │   │  Keychain   │
    ├─────────────┤   ├─────────────┤   ├─────────────┤
    │ OAuth 2.0   │   │ API Key     │   │ Secure      │
    │ REST API    │   │ REST API    │   │ Storage     │
    │ JSON        │   │ JSON        │   │             │
    └─────────────┘   └─────────────┘   └─────────────┘
           │                 │                 │
           │                 │                 │
    ┌──────┴──────┐   ┌──────┴──────┐   ┌──────┴──────┐
    │ Recovery    │   │ Nutrition   │   │ Tokens      │
    │ Strain      │   │ Plans       │   │             │
    │ Sleep       │   │             │   │             │
    │ Workouts    │   │             │   │             │
    └─────────────┘   └─────────────┘   └─────────────┘
```
