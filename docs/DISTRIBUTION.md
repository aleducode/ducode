# Distribución a TestFlight

DucodeApp se distribuye exclusivamente vía TestFlight Internal Testing a un grupo cerrado de amigos. La automatización está armada con Fastlane sobre la API de App Store Connect.

## Visión general

```
                   Cambios en código
                          │
                          ▼
                ┌──────────────────────┐
                │  fastlane beta       │ ← un solo comando
                └──────────┬───────────┘
                           │
       ┌───────────────────┼─────────────────────┐
       │                   │                     │
       ▼                   ▼                     ▼
xcodegen generate   bump build #         build_app (gym)
                                                 │
                                                 ▼
                                        ipa firmado (.ipa)
                                                 │
                                                 ▼
                                       upload_to_testflight
                                                 │
                                                 ▼
                              App Store Connect (procesando)
                                                 │
                                                 ▼
                              TestFlight Internal Testing
                                                 │
                                                 ▼
                              Tus testers reciben push
```

## Stack

| Pieza                      | Tecnología                                                 |
|----------------------------|------------------------------------------------------------|
| Generación del proyecto    | XcodeGen (`project.yml`)                                   |
| Build / archive / export   | `gym` (Fastlane wrapper de `xcodebuild`)                   |
| Subida a TestFlight        | `pilot` (Fastlane)                                         |
| Auth con App Store Connect | App Store Connect API key (.p8) + KeyID + IssuerID         |
| Bump de build number       | `latest_testflight_build_number` + `increment_build_number` |
| Fallback CLI puro          | `scripts/archive.sh` y `scripts/upload.sh`                 |

Configuración:

- `fastlane/Fastfile` — define los lanes
- `fastlane/Appfile` — bundle ID, Apple ID, Team ID
- `fastlane/.env` — `ASC_KEY_ID` y `ASC_ISSUER_ID` (gitignored)
- `envs/AuthKey_<KEY_ID>.p8` — la API key (gitignored)

Lo relevante del `Appfile`:

```ruby
app_identifier("com.ducode.app")
apple_id("ducode@outlook.com")
team_id("9WJGR2VP8X")
itc_team_id("129055091")
```

---

## Setup inicial

Hazlo una sola vez por máquina.

### 1. Instalar Fastlane

```bash
brew install fastlane
# o, con Ruby gems
gem install fastlane
```

Verifica:

```bash
fastlane --version
```

### 2. Generar la API key de App Store Connect

1. Entra a [App Store Connect → Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/api).
2. Si nunca has usado la API: click "Request Access" (solo el Account Holder puede). Aprueba.
3. Click "+" → "Generate API Key".
   - **Name**: Ducode CI (o el que prefieras)
   - **Access**: App Manager
4. Click "Generate".
5. Descarga el archivo `.p8` (importante: solo se descarga una vez).

> El nombre del archivo debe respetar el formato `AuthKey_<KEY_ID>.p8`. Por ejemplo: `AuthKey_AG95PDMY96.p8`.

6. Copia la **Key ID** (un identificador corto, ej. `AG95PDMY96`).
7. Copia el **Issuer ID** (UUID que aparece arriba de la lista de keys).

### 3. Guardar la key en el repo

```bash
mkdir -p envs
mv ~/Downloads/AuthKey_AG95PDMY96.p8 envs/
```

`envs/` está en `.gitignore`, no se sube a Git.

### 4. Crear `fastlane/.env`

```bash
cat > fastlane/.env <<EOF
ASC_KEY_ID=AG95PDMY96
ASC_ISSUER_ID=tu-issuer-id-aqui
EOF
```

`.env` también está en `.gitignore`.

### 5. Verificar acceso

```bash
fastlane latest
```

Debería imprimir el último build number en TestFlight (o 0 si nunca has subido).

---

## Comandos cotidianos

### `fastlane beta`

El comando que usarás 99% del tiempo. Sube un nuevo build a TestFlight con auto-bump.

```bash
fastlane beta
```

Pasos internos:

1. `xcodegen generate` regenera el proyecto Xcode.
2. Lee el último build number en TestFlight para la versión actual.
3. Incrementa al siguiente.
4. `gym` archiva, exporta IPA con `signingStyle: automatic` y `teamID: 9WJGR2VP8X`.
5. `pilot` sube el IPA a App Store Connect (con `skip_waiting_for_build_processing: true` y `skip_submission: true`).

Salida esperada (~5-10 min):

```
[18:22:01] [✓] App Store Connect API key cargada
[18:22:05] [✓] Build number bumped: 4
[18:23:30] [✓] Archive completo
[18:25:00] [✓] IPA exportado en ./build_output/DucodeApp.ipa
[18:27:15] [✓] 🚀 Build 4 subido a TestFlight
```

### `fastlane beta changelog:"texto del changelog"`

Mismo flow pero con changelog custom. Sin esa opción, el changelog default es:
```
"Build automático <N> - YYYY-MM-DD HH:MM"
```

```bash
fastlane beta changelog:"Mejoras en el Coach: streaming más fluido y nuevo reset de conversación."
```

### `fastlane build`

Solo build local sin subir a TestFlight. Útil para validar firma y signing antes de un release.

```bash
fastlane build
```

### `fastlane latest`

Imprime el último build number subido a TestFlight para la versión actual. Útil para chequear estado sin tocar el repo.

```bash
fastlane latest
```

### Fallback CLI puro (`scripts/`)

Si Fastlane falla o no quieres instalarlo, los scripts crudos de `xcodebuild` siguen funcionando:

```bash
./scripts/archive.sh   # genera build_output/DucodeApp.ipa
./scripts/upload.sh    # imprime instrucciones de Transporter / altool
```

`upload.sh` no sube automáticamente — te da las instrucciones para arrastrar el IPA en Transporter (la app de Apple) o usar `xcrun altool`.

---

## Internal Testing: agregar amigos

TestFlight Internal Testing te da hasta 100 usuarios sin Beta App Review.

### 1. Crear un grupo

1. App Store Connect → tu app → TestFlight → Internal Testing → "+".
2. Nombra el grupo: "Friends" (o el que prefieras).
3. Marca "Enable automatic distribution" si quieres que cada nuevo build se asigne automáticamente al grupo.

### 2. Agregar Users

Internal Testing requiere que cada tester sea un **User** del equipo en App Store Connect.

1. App Store Connect → Users and Access → "+".
2. Email de Apple ID del amigo.
3. Asigna rol **App Manager** o **Developer** (cualquiera funciona; el rol más restrictivo es Developer).
4. **Importante**: la persona recibirá un email de Apple. Debe aceptar antes de aparecer en la lista de Users del equipo.

### 3. Asignar Users al grupo

1. App Store Connect → tu app → TestFlight → Internal Testing → click en el grupo.
2. "Testers" → "+".
3. Selecciona los Users que quieres incluir.
4. Si activaste "automatic distribution", todos los builds futuros les llegan solos.

### 4. Asignar el build

Si NO activaste automatic distribution:

1. TestFlight → tu build → click en él.
2. "Internal Groups" → "+".
3. Selecciona el grupo "Friends".

Los testers reciben un email/push con un enlace para abrir la app TestFlight (que descargan del App Store si no la tienen) y desde ahí instalan tu app.

---

## Workflow completo: cambio → TestFlight

Un día típico:

```bash
# 1. Hago cambios en código
git checkout -b mejora-coach
# (edito archivos)

# 2. Pruebo localmente en simulador o iPhone (Cmd+R en Xcode)

# 3. Commit
git add .
git commit -m "Streaming del Coach con fallback a respond"

# 4. Subo a TestFlight (1 comando)
fastlane beta changelog:"Coach: streaming más fluido"

# 5. Mientras se procesa (~5-15 min), merge a main
git checkout main
git merge mejora-coach

# 6. Cuando TestFlight termina de procesar, asigno el build al grupo
#    (manual desde App Store Connect, o automático si activaste auto-distribution)
```

Los amigos reciben push y pueden instalar.

---

## Sobre Beta App Review

**Internal Testing NO requiere Beta App Review**. Cualquier build que subes está disponible para hasta 100 internal testers minutos después de que termine de procesar.

**External Testing (público o link compartido) SÍ requiere Beta App Review**, que toma 24-48 horas la primera vez y suele ser instantáneo en builds posteriores con el mismo `MARKETING_VERSION`.

Como DucodeApp es una app personal, no se usa External Testing. Si en algún momento quisieras invitar gente fuera de tu equipo sin agregarlos como Users, tendrías que:

1. Crear un External Group.
2. Pasar el primer review (la primera vez por versión).
3. Invitar por email o public link.

---

## Troubleshooting

### "API key not found"

- Verifica que `envs/AuthKey_<KEY_ID>.p8` existe y el nombre coincide con `ASC_KEY_ID` en `fastlane/.env`.
- Verifica que `ASC_ISSUER_ID` en `.env` está bien (UUID del Issuer).

### "Could not connect to App Store Connect"

- Verifica que tu API key tiene rol App Manager (no Developer-only).
- Comprueba conectividad y que tu Apple ID tiene acceso al equipo.

### Build sube pero no aparece en TestFlight

- App Store Connect tarda en procesar (5-30 min, a veces más).
- Si en 1 hora no aparece: revisa el email asociado a la cuenta — Apple suele mandar errores ahí (ITMS-90xxx).
- Errores típicos:
  - **ITMS-90683**: missing usage description en Info.plist.
  - **ITMS-90713**: missing entitlement (HealthKit no habilitado en App ID).

### Conflicto de build numbers

El lane lee `latest_testflight_build_number` y suma 1. Si dos personas suben en paralelo puede haber colisión. Espera a que el primer build termine de procesar y reintenta.

### "Invalid signature" o "Provisioning profile invalid"

- `signingStyle: automatic` requiere que tu Apple ID tenga membresía Apple Developer activa.
- En Xcode: Settings → Accounts → tu Apple ID → Manage Certificates → confirma que hay un Distribution Certificate vigente.
- Si nada funciona: borra DerivedData (`rm -rf ~/Library/Developer/Xcode/DerivedData`) y reintenta.

### El ícono no aparece en TestFlight

- Apple rechaza imágenes con canal alpha. Verifica `DucodeApp/Assets.xcassets/AppIcon.appiconset` — todos los PNG deben ser opacos.
- Una forma rápida: abrir cada PNG en Preview → Export → desmarcar Alpha.

### "HealthKit entitlement is missing"

- Habilita HealthKit en el App ID `com.ducode.app` en developer.apple.com → Identifiers.
- Refresca provisioning profiles: borra DerivedData y recompila, o `fastlane match nuke` si usas match (no es el caso aquí).

### Fastlane se queda colgado en `xcodegen generate`

- Verifica que XcodeGen está instalado: `which xcodegen`.
- Si no: `brew install xcodegen`.

---

## Estado actual de TestFlight

Build subido más reciente: **1.0.0 (3)**.

`MARKETING_VERSION` y `CURRENT_PROJECT_VERSION` se definen en `project.yml`. El lane `beta` solo bumpa el `CURRENT_PROJECT_VERSION` (build number); para subir el `MARKETING_VERSION` hay que editarlo manualmente y commitear.

---

## Documentos relacionados

- [SETUP.md](./SETUP.md) — pasos previos (Whoop, Apple Intelligence, HealthKit App ID)
- [ARCHITECTURE.md](./ARCHITECTURE.md) — visión general de la app
