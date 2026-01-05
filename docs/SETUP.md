# Guía de Configuración

## Requisitos Previos

- macOS con Xcode 15+
- iPhone con iOS 17+ (para testing)
- Cuenta de desarrollador Apple (gratis para desarrollo local)
- Cuenta de Whoop con membresía activa
- Cuenta de Anthropic (Claude API)

## Paso 1: Configurar Whoop Developer

### 1.1 Registrarse como desarrollador

1. Ve a [developer.whoop.com](https://developer.whoop.com)
2. Crea una cuenta o inicia sesión con tu cuenta de Whoop
3. Acepta los términos de desarrollador

### 1.2 Crear una aplicación

1. En el dashboard, click "Create App"
2. Llena los campos:
   - **App Name**: DucodeApp
   - **Description**: Personal nutrition app
   - **App Website**: (puede ser cualquier URL válida, ej: https://github.com/tuuser)

### 1.3 Configurar OAuth

1. En la configuración de tu app, ve a "Redirect URLs"
2. Agrega: `ducode://oauth/callback`
3. Click "Add"

### 1.4 Configurar Scopes

Asegúrate de tener habilitados:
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
3. Agrega método de pago (uso estimado: $1-5/mes)

### 2.2 Generar API Key

1. Ve a "API Keys"
2. Click "Create Key"
3. Nombre: "DucodeApp"
4. Copia la key (solo se muestra una vez)

```
sk-ant-api03-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

---

## Paso 3: Crear Proyecto en Xcode

### Opción A: Usando XcodeGen (Recomendado)

```bash
# Instalar XcodeGen si no lo tienes
brew install xcodegen

# Ir al directorio del proyecto
cd /Users/ducode/Desktop/projects/ducode_app

# Generar proyecto
xcodegen generate

# Abrir en Xcode
open DucodeApp.xcodeproj
```

### Opción B: Creación Manual

1. Abre Xcode
2. File → New → Project
3. Selecciona: iOS → App
4. Configura:
   - **Product Name**: DucodeApp
   - **Team**: Tu cuenta de desarrollador
   - **Organization Identifier**: com.ducode
   - **Interface**: SwiftUI
   - **Language**: Swift
   - **Storage**: SwiftData
5. Guarda en: `/Users/ducode/Desktop/projects/ducode_app`
6. **Elimina** los archivos auto-generados:
   - `ContentView.swift`
   - `DucodeAppApp.swift`
   - `Item.swift`
7. **Arrastra** la carpeta `DucodeApp` al navegador del proyecto
8. Cuando pregunte, selecciona:
   - Copy items if needed: NO
   - Create groups: YES
   - Add to targets: DucodeApp

---

## Paso 4: Configurar URL Scheme

### En Xcode:

1. Selecciona el proyecto en el navegador
2. Selecciona el target "DucodeApp"
3. Ve a la tab "Info"
4. Expande "URL Types"
5. Click "+" para agregar:
   - **Identifier**: `com.ducode.app`
   - **URL Schemes**: `ducode`
   - **Role**: Editor

O verifica que `Info.plist` tenga:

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

---

## Paso 5: Agregar Credenciales

### 5.1 Editar WhoopService.swift

Abre `DucodeApp/Services/WhoopService.swift` y busca las líneas:

```swift
private let clientId = "TU_CLIENT_ID"
private let clientSecret = "TU_CLIENT_SECRET"
```

Reemplaza con tus credenciales de Whoop:

```swift
private let clientId = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
private let clientSecret = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
```

### 5.2 Editar ClaudeService.swift

Abre `DucodeApp/Services/ClaudeService.swift` y busca:

```swift
private let apiKey = "TU_CLAUDE_API_KEY"
```

Reemplaza con tu API key:

```swift
private let apiKey = "sk-ant-api03-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
```

---

## Paso 6: Ejecutar la App

### En Simulador:

1. Selecciona un simulador (iPhone 15 Pro recomendado)
2. Click en el botón de Play (⌘R)
3. La app se compilará y ejecutará

**Nota**: El OAuth de Whoop no funciona bien en simulador porque el redirect URL no se maneja correctamente.

### En Dispositivo Físico (Recomendado):

1. Conecta tu iPhone al Mac
2. En Xcode, selecciona tu dispositivo en el dropdown
3. Primera vez: Xcode pedirá configurar el dispositivo para desarrollo
4. Click en Play (⌘R)
5. En el iPhone, ve a Settings → General → VPN & Device Management
6. Confía en tu certificado de desarrollador

---

## Paso 7: Verificar Funcionamiento

### Checklist de verificación:

- [ ] App abre sin crashes
- [ ] Tab "Objetivo" permite configurar metas
- [ ] Tab "Alimentos" permite agregar items
- [ ] Botón "Conectar Whoop" abre Safari
- [ ] Login en Whoop funciona
- [ ] Redirect vuelve a la app
- [ ] Dashboard muestra métricas de Whoop
- [ ] "Generar Plan" crea un plan con Claude

---

## Troubleshooting

### Error: "No such module 'SwiftData'"

- Verifica que el target tenga iOS 17.0 como minimum deployment
- Product → Clean Build Folder (⌘⇧K)

### Error: OAuth callback no funciona

- Verifica URL scheme en Info.plist
- Verifica que el redirect URL en Whoop sea exactamente `ducode://oauth/callback`

### Error: "Invalid API Key" de Claude

- Verifica que copiaste la key completa incluyendo `sk-ant-`
- Verifica que no haya espacios extra

### Error: "401 Unauthorized" de Whoop

- El token pudo haber expirado
- Haz logout y vuelve a conectar

### Error: No compila después de agregar archivos

- File → Packages → Reset Package Caches
- Product → Clean Build Folder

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
│   │   ├── ClaudeService.swift    ← Agregar API key aquí
│   │   └── WhoopService.swift     ← Agregar credenciales aquí
│   ├── Views/
│   │   ├── ContentView.swift
│   │   ├── DashboardView.swift
│   │   ├── InventarioView.swift
│   │   ├── ObjetivoView.swift
│   │   └── RegistroComidaView.swift
│   ├── Utilities/
│   │   └── Config.swift
│   └── Info.plist
├── DucodeApp.xcodeproj/           ← Generado por Xcode/XcodeGen
├── docs/
│   ├── README.md
│   ├── ARCHITECTURE.md
│   ├── DATA_MODELS.md
│   ├── INTEGRATIONS.md
│   ├── USER_FLOWS.md
│   └── SETUP.md                   ← Este archivo
└── project.yml                    ← Para XcodeGen
```
