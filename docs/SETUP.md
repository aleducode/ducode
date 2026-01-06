# Guia de Configuracion

## Requisitos Previos

- macOS con Xcode 16+
- iPhone con iOS 18+ (para testing)
- Cuenta de desarrollador Apple (gratis para desarrollo local)
- Cuenta de Whoop con membresia activa
- Cuenta de Anthropic (Claude API)
- XcodeGen instalado (`brew install xcodegen`)

## Paso 1: Configurar Whoop Developer

### 1.1 Registrarse como desarrollador

1. Ve a [developer.whoop.com](https://developer.whoop.com)
2. Crea una cuenta o inicia sesion con tu cuenta de Whoop
3. Acepta los terminos de desarrollador

### 1.2 Crear una aplicacion

1. En el dashboard, click "Create App"
2. Llena los campos:
   - **App Name**: DucodeApp
   - **Description**: Personal nutrition app
   - **App Website**: (puede ser cualquier URL valida)

### 1.3 Configurar OAuth

1. En la configuracion de tu app, ve a "Redirect URLs"
2. Agrega: `ducode://oauth/callback`
3. Click "Add"

### 1.4 Configurar Scopes

Asegurate de tener habilitados:
- `read:recovery`
- `read:cycles`
- `read:workout`
- `read:sleep`
- `read:profile`
- `read:body_measurement`

### 1.5 Obtener credenciales

Copia y guarda:
- **Client ID**: `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`
- **Client Secret**: `xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`

---

## Paso 2: Configurar Claude API

### 2.1 Crear cuenta en Anthropic

1. Ve a [console.anthropic.com](https://console.anthropic.com)
2. Crea una cuenta
3. Agrega metodo de pago (uso estimado: $1-5/mes)

### 2.2 Generar API Key

1. Ve a "API Keys"
2. Click "Create Key"
3. Nombre: "DucodeApp"
4. Copia la key (solo se muestra una vez)

```
sk-ant-api03-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

---

## Paso 3: Configurar Credenciales

### 3.1 Crear archivo de secrets

```bash
cd /Users/ducode/Desktop/projects/ducode_app

# Copiar template
cp Secrets.xcconfig.template Secrets.xcconfig
```

### 3.2 Editar Secrets.xcconfig

Abre `Secrets.xcconfig` y reemplaza los valores:

```
WHOOP_CLIENT_ID = tu-client-id-aqui
WHOOP_CLIENT_SECRET = tu-client-secret-aqui
CLAUDE_API_KEY = sk-ant-api03-tu-api-key-aqui
```

**IMPORTANTE**: Este archivo esta en `.gitignore` y NO se sube al repositorio.

---

## Paso 4: Generar Proyecto Xcode

```bash
# Ir al directorio del proyecto
cd /Users/ducode/Desktop/projects/ducode_app

# Generar proyecto
xcodegen generate

# Abrir en Xcode
open DucodeApp.xcodeproj
```

---

## Paso 5: Ejecutar la App

### En Simulador:

1. Selecciona un simulador (iPhone 16 Pro recomendado)
2. Click en el boton de Play (Cmd+R)
3. La app se compilara y ejecutara

**Nota**: OAuth de Whoop funciona mejor en dispositivo fisico.

### En Dispositivo Fisico (Recomendado):

1. Conecta tu iPhone al Mac
2. En Xcode, selecciona tu dispositivo en el dropdown
3. Primera vez: Xcode pedira configurar el dispositivo para desarrollo
4. Click en Play (Cmd+R)
5. En el iPhone, ve a Settings > General > VPN & Device Management
6. Confia en tu certificado de desarrollador

---

## Paso 6: Verificar Funcionamiento

### Checklist de verificacion:

- [ ] App abre sin crashes
- [ ] Tab "Objetivo" permite configurar metas
- [ ] Tab "Alimentos" permite agregar items
- [ ] Boton "Conectar Whoop" abre navegador
- [ ] Login en Whoop funciona
- [ ] Redirect vuelve a la app
- [ ] Dashboard muestra metricas de Whoop (Recovery, Strain, HRV, Sueno)
- [ ] Boton refresh (arriba derecha) actualiza datos
- [ ] "Generar Plan" crea un plan con Claude

---

## Troubleshooting

### Error: App no compila

```bash
# Limpiar y regenerar
rm -rf DucodeApp.xcodeproj
xcodegen generate
```

### Error: "No such module 'SwiftData'"

- Verifica que el target tenga iOS 18.0 como minimum deployment
- Product > Clean Build Folder (Cmd+Shift+K)

### Error: OAuth callback no funciona

- Verifica URL scheme en Info.plist: debe ser `ducode`
- Verifica que el redirect URL en Whoop sea exactamente `ducode://oauth/callback`
- Revisa los logs en Xcode (busca `[OAuth]` y `[Whoop]`)

### Error: "Invalid API Key" de Claude

- Verifica que copiaste la key completa incluyendo `sk-ant-`
- Verifica que no haya espacios extra en `Secrets.xcconfig`

### Error: "401 Unauthorized" de Whoop

- El token pudo haber expirado
- Haz logout y vuelve a conectar
- Verifica las credenciales en `Secrets.xcconfig`

### Error: Datos de Whoop no aparecen

- Presiona el boton de refresh en el dashboard
- Revisa los logs en Xcode para ver errores de API
- Verifica que tienes datos recientes en tu Whoop

### Error: "Number X is not representable in Swift"

- Este es un error conocido con ciertos numeros flotantes
- La app maneja esto graciosamente, algunos datos pueden no aparecer

---

## Estructura Final del Proyecto

```
ducode_app/
├── DucodeApp/
│   ├── App/
│   │   └── DucodeApp.swift
│   ├── Models/
│   │   ├── Alimento.swift
│   │   ├── DiaRegistro.swift
│   │   └── Objetivo.swift
│   ├── Services/
│   │   ├── NutritionAIService.swift  # Claude API
│   │   └── WhoopService.swift        # Whoop API v2
│   ├── Views/
│   │   ├── ContentView.swift
│   │   ├── DashboardView.swift
│   │   ├── InventarioView.swift
│   │   ├── ObjetivoView.swift
│   │   └── RegistroComidaView.swift
│   ├── Utilities/
│   │   └── Config.swift              # Lee de Info.plist
│   └── Info.plist                    # Incluye variables de xcconfig
├── DucodeApp.xcodeproj/              # Generado por XcodeGen
├── docs/
├── Secrets.xcconfig                  # TUS CREDENCIALES (gitignored)
├── Secrets.xcconfig.template         # Template de referencia
├── project.yml                       # Config XcodeGen
└── .gitignore
```

---

## Como Funciona la Configuracion

```
Secrets.xcconfig          # Define variables
        |
        v
    project.yml           # Las incluye en build settings
        |
        v
    Info.plist            # Las expone como $(VARIABLE)
        |
        v
    Config.swift          # Las lee desde Bundle.main.infoDictionary
        |
        v
    Services              # Las usan (WhoopService, NutritionAIService)
```

Esta arquitectura permite:
1. No hardcodear credenciales en el codigo
2. No subir credenciales a git
3. Facil cambio de credenciales sin recompilar
