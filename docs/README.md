# DucodeApp - Nutricion Inteligente

## Vision General

DucodeApp es una aplicacion iOS personal que integra datos de fitness de Whoop con recomendaciones nutricionales generadas por IA, creando planes de alimentacion personalizados basados en el estado fisico real del usuario.

## Problema que Resuelve

Los planes de nutricion tradicionales son estaticos y no consideran:
- El nivel de recuperacion diario
- La intensidad del entrenamiento (strain)
- La calidad del sueno
- Los alimentos realmente disponibles en casa

## Solucion

Una app que:
1. **Lee metricas de Whoop** (recovery, strain, HRV, sueno)
2. **Conoce tu inventario** de alimentos disponibles
3. **Genera planes de comida** con IA adaptados al dia
4. **Trackea tu cumplimiento** vs objetivos

## Alcance del MVP

### Incluido
- Conexion con Whoop API v2 (OAuth 2.0)
- CRUD de alimentos disponibles
- Configuracion de objetivos (perdida/mantenimiento/ganancia)
- Dashboard con metricas de Whoop
- Generacion de plan diario con Apple Intelligence (on-device, Foundation Models)
- Registro manual de comidas consumidas
- Tracking de progreso (calorias/proteina)
- Soporte para Dark Mode

### No incluido (futuro)
- Escaneo de codigos de barras
- Integracion con supermercados
- Recetas detalladas con pasos
- Apple Watch companion app
- Sincronizacion en la nube
- Multiples usuarios

## Stack Tecnologico

| Componente | Tecnologia |
|------------|------------|
| UI | SwiftUI |
| Persistencia | SwiftData |
| Networking | URLSession + async/await |
| Auth | OAuth 2.0 con URL Scheme |
| IA | Foundation Models (Apple Intelligence, on-device) |
| Fitness Data | Whoop API v2 |
| Config | XcodeGen + xcconfig |
| Target iOS | 26.0+ |

## Estructura del Proyecto

```
ducode_app/
├── DucodeApp/
│   ├── App/
│   │   └── DucodeApp.swift          # Entry point
│   ├── Models/
│   │   ├── Alimento.swift           # Modelo de alimento
│   │   ├── DiaRegistro.swift        # Registro diario
│   │   └── Objetivo.swift           # Objetivos del usuario
│   ├── Services/
│   │   ├── WhoopService.swift       # Integracion Whoop API v2
│   │   └── NutritionAIService.swift # Integracion Foundation Models (Apple Intelligence)
│   ├── Views/
│   │   ├── ContentView.swift        # TabView principal
│   │   ├── DashboardView.swift      # Metricas y plan
│   │   ├── InventarioView.swift     # CRUD alimentos
│   │   ├── ObjetivoView.swift       # Config objetivos
│   │   └── RegistroComidaView.swift # Registro de comidas
│   ├── Utilities/
│   │   └── Config.swift             # Configuracion centralizada
│   └── Info.plist
├── docs/                            # Documentacion
├── Secrets.xcconfig                 # Credenciales (gitignored)
├── Secrets.xcconfig.template        # Template para credenciales
├── project.yml                      # Config XcodeGen
└── .gitignore
```

## Estructura de Documentacion

- [Arquitectura](./ARCHITECTURE.md) - Diseno tecnico del sistema
- [Modelos de Datos](./DATA_MODELS.md) - Esquema de base de datos
- [Integraciones](./INTEGRATIONS.md) - Whoop y Apple Intelligence
- [Flujos de Usuario](./USER_FLOWS.md) - Journeys principales
- [Configuracion](./SETUP.md) - Guia de instalacion
- [Privacidad](./PRIVACY_POLICY.md) - Politica de privacidad

## Quick Start

```bash
# 1. Clonar el proyecto
cd /Users/ducode/Desktop/projects/ducode_app

# 2. Copiar template de secrets
cp Secrets.xcconfig.template Secrets.xcconfig

# 3. Editar Secrets.xcconfig con tus credenciales
# WHOOP_CLIENT_ID = tu_client_id
# WHOOP_CLIENT_SECRET = tu_client_secret

# 4. Generar proyecto Xcode
xcodegen generate

# 5. Abrir en Xcode
open DucodeApp.xcodeproj
```

## Credenciales Necesarias

1. **Whoop Developer** - [developer.whoop.com](https://developer.whoop.com)
   - Client ID
   - Client Secret
   - Redirect URI: `ducode://oauth/callback`

## Requisitos de Apple Intelligence

La generación del plan usa **Foundation Models** (on-device, sin costo, privado). Requiere:
- iPhone 15 Pro / Pro Max o iPhone 16 o superior
- iOS 26 o superior
- Apple Intelligence activada (Ajustes → Apple Intelligence y Siri)
