# DucodeApp - Nutrición Inteligente

## Visión General

DucodeApp es una aplicación iOS personal que integra datos de fitness de Whoop con recomendaciones nutricionales generadas por IA, creando planes de alimentación personalizados basados en el estado físico real del usuario.

## Problema que Resuelve

Los planes de nutrición tradicionales son estáticos y no consideran:
- El nivel de recuperación diario
- La intensidad del entrenamiento (strain)
- La calidad del sueño
- Los alimentos realmente disponibles en casa

## Solución

Una app que:
1. **Lee métricas de Whoop** (recovery, strain, HRV, sueño)
2. **Conoce tu inventario** de alimentos disponibles
3. **Genera planes de comida** con IA adaptados al día
4. **Trackea tu cumplimiento** vs objetivos

## Alcance del MVP

### Incluido
- Conexión con Whoop API (OAuth 2.0)
- CRUD de alimentos disponibles
- Configuración de objetivos (pérdida/mantenimiento/ganancia)
- Dashboard con métricas de Whoop
- Generación de plan diario con Claude AI
- Registro manual de comidas consumidas
- Tracking de progreso (calorías/proteína)

### No incluido (futuro)
- Escaneo de códigos de barras
- Integración con supermercados
- Recetas detalladas con pasos
- Apple Watch companion app
- Sincronización en la nube
- Múltiples usuarios

## Stack Tecnológico

| Componente | Tecnología |
|------------|------------|
| UI | SwiftUI |
| Persistencia | SwiftData |
| Networking | URLSession + async/await |
| Auth | ASWebAuthenticationSession |
| IA | Claude API (Anthropic) |
| Fitness Data | Whoop API v1 |

## Estructura de Documentación

- [Arquitectura](./ARCHITECTURE.md) - Diseño técnico del sistema
- [Modelos de Datos](./DATA_MODELS.md) - Esquema de base de datos
- [Integraciones](./INTEGRATIONS.md) - Whoop y Claude API
- [Flujos de Usuario](./USER_FLOWS.md) - Journeys principales
- [Configuración](./SETUP.md) - Guía de instalación
