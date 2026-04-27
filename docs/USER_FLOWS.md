# Flujos de Usuario

## 1. Onboarding (Primera vez)

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         FLUJO DE ONBOARDING                              │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────┐     ┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Abrir     │────►│  Configurar │────►│   Agregar   │────►│  Conectar   │
│    App      │     │  Objetivo   │     │  Alimentos  │     │   Whoop     │
└─────────────┘     └─────────────┘     └─────────────┘     └─────────────┘
                           │                   │                   │
                           ▼                   ▼                   ▼
                    ┌─────────────┐     ┌─────────────┐     ┌─────────────┐
                    │ • Tipo meta │     │ • Agregar   │     │ • OAuth     │
                    │ • Peso      │     │   comunes   │     │ • Autorizar │
                    │ • Altura    │     │ • O manual  │     │ • Sync      │
                    │ • Actividad │     │             │     │             │
                    └─────────────┘     └─────────────┘     └─────────────┘
                                                                   │
                                                                   ▼
                                                            ┌─────────────┐
                                                            │  Dashboard  │
                                                            │    Ready    │
                                                            └─────────────┘
```

### Pasos detallados:

1. **Abrir App**
   - Primera pantalla: Dashboard vacío
   - Prompts para configurar

2. **Configurar Objetivo** (Tab "Objetivo")
   - Seleccionar tipo: Pérdida / Mantenimiento / Ganancia
   - Ingresar peso actual y meta
   - Ingresar altura y edad
   - Seleccionar nivel de actividad
   - Ajustar proteína por kg

3. **Agregar Alimentos** (Tab "Alimentos")
   - Opción: "Agregar alimentos comunes" (preset)
   - O agregar manualmente uno por uno
   - Ajustar cantidades disponibles

4. **Conectar Whoop** (Tab "Inicio")
   - Tap "Conectar Whoop"
   - Safari abre página de login de Whoop
   - Usuario autoriza la app
   - Redirect a app con token
   - Sync inicial de datos

---

## 2. Uso Diario (Flujo Principal)

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          FLUJO DIARIO                                    │
└─────────────────────────────────────────────────────────────────────────┘

        MAÑANA                    DÍA                      NOCHE
           │                       │                          │
           ▼                       ▼                          ▼
    ┌─────────────┐         ┌─────────────┐          ┌─────────────┐
    │  Ver datos  │         │  Registrar  │          │    Ver      │
    │   Whoop     │         │   comidas   │          │  resumen    │
    └──────┬──────┘         └──────┬──────┘          └─────────────┘
           │                       │
           ▼                       ▼
    ┌─────────────┐         ┌─────────────┐
    │   Generar   │         │   Seguir    │
    │    plan     │         │    plan     │
    └──────┬──────┘         └─────────────┘
           │
           ▼
    ┌─────────────┐
    │  Plan del   │
    │    día      │
    └─────────────┘
```

### Mañana:

1. **Abrir Dashboard**
   - Pull-to-refresh sincroniza Whoop
   - Ver métricas: Recovery, Strain ayer, HRV, Sueño

2. **Generar Plan**
   - Tap "Generar Plan"
   - Foundation Models procesa on-device: métricas + objetivo + alimentos
   - Muestra plan con comidas sugeridas

3. **Revisar Plan**
   - Ver resumen del estado
   - Ver cada comida con macros
   - Leer consejos del día

### Durante el día:

4. **Registrar Comida** (Tab "Registro")
   - Seleccionar tipo (Desayuno, Almuerzo, etc.)
   - Buscar alimento del inventario
   - Ajustar cantidad
   - Guardar

5. **Ver Progreso**
   - Dashboard muestra % cumplimiento
   - Calorías consumidas vs meta
   - Proteína consumida vs meta

### Noche:

6. **Revisar Día**
   - Ver cumplimiento total
   - Identificar gaps (faltó proteína, etc.)

---

## 3. Gestión de Inventario

```
┌─────────────────────────────────────────────────────────────────────────┐
│                      GESTIÓN DE INVENTARIO                               │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Agregar   │     │   Editar    │     │  Desactivar │
│  alimento   │     │  cantidad   │     │  /Eliminar  │
└──────┬──────┘     └──────┬──────┘     └──────┬──────┘
       │                   │                   │
       ▼                   ▼                   ▼
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│ • Nombre    │     │ • Stepper   │     │ • Swipe     │
│ • Macros    │     │ • +/- cant  │     │ • Desactivar│
│ • Calorías  │     │             │     │ • Eliminar  │
│ • Cantidad  │     │             │     │             │
│ • Unidad    │     │             │     │             │
└─────────────┘     └─────────────┘     └─────────────┘
```

### Acciones:

**Agregar nuevo:**
1. Tap "+" en toolbar
2. Llenar formulario:
   - Nombre del alimento
   - Calorías por porción
   - Macros (P/C/G) - opcional, puede calcular auto
   - Cantidad disponible
   - Unidad
3. Guardar

**Editar cantidad:**
- En la lista, usar stepper para +/-
- Cambios se guardan automáticamente

**Desactivar/Eliminar:**
- Swipe left en el item
- "Desactivar": Oculta sin borrar (se acabó temporalmente)
- "Eliminar": Borra permanentemente

**Toggle vista:**
- Switch "Solo disponibles" para filtrar activos

---

## 4. Ajuste de Objetivos

```
┌─────────────────────────────────────────────────────────────────────────┐
│                       AJUSTE DE OBJETIVOS                                │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                                                                          │
│  Peso actual: 78 kg  ──────────────►  Peso meta: 75 kg                  │
│                                                                          │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │                    TIPO DE OBJETIVO                              │    │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │    │
│  │  │   PÉRDIDA   │  │MANTENIMIENTO│  │  GANANCIA   │              │    │
│  │  │   -500kcal  │  │    =TDEE    │  │  +300kcal   │              │    │
│  │  │     ✓       │  │             │  │             │              │    │
│  │  └─────────────┘  └─────────────┘  └─────────────┘              │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                                                          │
│  Cálculos:                                                               │
│  ├── TMB: 1,756 kcal                                                    │
│  ├── TDEE: 2,722 kcal (actividad: moderada)                             │
│  ├── Objetivo: 2,222 kcal (-500)                                        │
│  └── Proteína: 156g (2.0g × 78kg)                                       │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

### Cuándo ajustar:

- **Cambio de peso**: Actualizar peso actual semanalmente
- **Cambio de meta**: Si decides cambiar de pérdida a mantenimiento
- **Ajuste de actividad**: Si cambias rutina de ejercicio
- **Ajuste de proteína**: Según preferencias (1.6-2.2g/kg recomendado)

---

## 5. Reconexión de Whoop

```
┌─────────────────────────────────────────────────────────────────────────┐
│                     RECONEXIÓN DE WHOOP                                  │
└─────────────────────────────────────────────────────────────────────────┘

Token expirado
      │
      ▼
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   App usa   │────►│   401 Not   │────►│   Refresh   │
│   token     │     │ Authorized  │     │   Token     │
└─────────────┘     └─────────────┘     └──────┬──────┘
                                               │
                          ┌────────────────────┴────────────────────┐
                          │                                         │
                          ▼                                         ▼
                   ┌─────────────┐                           ┌─────────────┐
                   │   Refresh   │                           │   Refresh   │
                   │   exitoso   │                           │   fallido   │
                   └──────┬──────┘                           └──────┬──────┘
                          │                                         │
                          ▼                                         ▼
                   ┌─────────────┐                           ┌─────────────┐
                   │  Continuar  │                           │  Pedir      │
                   │   normal    │                           │  re-login   │
                   └─────────────┘                           └─────────────┘
```

El refresh de token es automático. Solo si falla completamente se pide re-autenticar.

---

## Estados de la App

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        ESTADOS POSIBLES                                  │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────┐
│  Sin datos  │ → Primera vez, sin objetivo ni alimentos
└─────────────┘

┌─────────────┐
│   Parcial   │ → Tiene objetivo pero sin Whoop conectado
└─────────────┘

┌─────────────┐
│  Completo   │ → Todo configurado, generando planes
└─────────────┘

┌─────────────┐
│   Offline   │ → Sin internet, solo ve datos locales
└─────────────┘

┌─────────────┐
│   Error     │ → API de Whoop no responde / Apple Intelligence no disponible
└─────────────┘
```
