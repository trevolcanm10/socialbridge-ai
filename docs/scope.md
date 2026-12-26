# Scope — SocialBridge AI (AccessHack 2026)

## Propósito del documento
Definir límites claros para el desarrollo de SocialBridge AI en AccessHack 2026. Garantiza que todas las decisiones (código, UI, infraestructura) se mantengan dentro del alcance del proyecto y respeten las restricciones éticas y técnicas.

---

## Dentro del alcance (In scope)

### Módulo Identity
- Registro de usuario básico.
- Acceso demo (sin autenticación OAuth externa).
- Perfiles de usuario mínimos.
- **Sin roles complejos** — solo los necesarios para la operación del sistema.

### Módulo Wellbeing
- Cuestionarios PHQ-9 y GAD-7 (versión sintética/académica).
- Cálculo de 15 indicadores de bienestar a partir de respuestas de cuestionarios.
- Modelo XGBoost: **solo entrenado con autorización explícita y datos de procedencia verificable**. No se usan datos reales de estudiantes/pacientes en el repositorio. Fallback a lógica estadística local si no hay modelo autorizado.
- Explicabilidad SHAP para los principales factores de cada evaluación (solo si el modelo XGBoost está autorizado e integrado).
- Integración opcional con Gemini API: **siempre con fallback** a lógica local si la clave no está disponible o el modelo XGBoost no está autorizado.
- Historial sintético de evaluaciones (almacenado en SQLite).
- **No:** diagnóstico clínico, puntuaciones reales de salud mental.

### Módulo Planner
- Agenda académica básica (eventos, fechas límite).
- Modelo de **regresión logística** que clasifica la carga semanal (ligera / moderada / intensa) **basándose exclusivamente en indicadores de la agenda académica** (eventos, fechas límite, compromisos). No depende de indicadores de bienestar ni de resultados XGBoost.
- Sugerencias de priorización basadas en la clasificación de carga semanal.

### Módulo Inclusion
- Catálogo de barreras (físicas, digitales, actitudinales).
- Alternativas de ajuste razonable asociadas a cada barrera.
- **Solicitudes privadas:** mecanismo para que un usuario solicite ajustes sin que los datos sensibles sean expuestos públicamente.
- El módulo Inclusion es **independiente del predictor Wellbeing** — no depende del resultado de XGBoost o regresión logística para funcionar.

### Base de datos y migraciones
- SQLite como base de datos principal (desarrollo, pruebas y **despliegue persistente**).
- SQLAlchemy ORM definiendo modelos por módulo.
- Alembic para versionado de migraciones.
- **Versionado de `backend/alembic.ini`** y todos los archivos de migración (`versions/`) — committeados al repositorio.
- Ignorar `*.wal` y `*.shm` (archivos generados automáticamente por SQLite en runtime) en `.gitignore`.
- `backend/.env.example` **conservado** en el repositorio (para onboarding), pero **nunca** contiene valores reales.

### Frontend Flutter Web
- Interfaz accesible (WCAG 2.2 AA objetivo) en Flutter Web.
- Prioridad: diseño Mobile First — la experiencia en viewports móviles debe ser funcional y accesible antes que en escritorio.
- Navegación por teclado, contraste ≥ 4.5:1, etiquetas semánticas.
- Mismo conjunto de funcionalidades que el backend modular, adaptado a viewports móviles.

### Contenedor y despliegue
- **Dockerfile** multi-stage para build ligero (stages: builder + runtime).
- Imagen pública ligera (no se incluyen secretos, solo código y configuración por defecto).
- **Despliegue público** (ej. Cloud Run, Render, Fly.io) está en alcance como objetivo de despliegue, **no** como configuración inicial — se documenta cómo construir la imagen pero no se configuran credenciales de proveedor.
- SQLite database file persistente en el volumen del contenedor Docker.

### CI básico
- **GitHub Actions** mínimo: `lint`, `test` (con datos sintéticos) y `build-docker-image`.
- No se incluyen pipelines de despliegue continuo con credenciales de proveedor.

---

## Fuera del alcance (Out of scope)

### Diagnóstico y clínico
- Cualquier afirmación de diagnóstico médico o de salud mental.
- Endpoints o lógicas que roten decisiones clínicas.
- Intercambio con profesionales de salud sin supervisión humana.

### Datos reales
- No se procesan datos reales de estudiantes/pacientes en el repositorio.
- Cualquier dato de prueba debe ser sintético y no identificar a personas reales.
- No se solicita ni se almacena información PII (Personal Identifiable Information) real.

### Integraciones externas no especificadas
- Calendarios externos (Google Calendar, Outlook) con autenticación real.
- Envios de email reales.
- APIs de terceros que no sean Gemini con fallback (y solo como opcional en Wellbeing).

### Arquitectura y infraestructura avanzada
- Microservicios, message buses (Kafka, RabbitMQ), colas asíncronas complejas.
- CI/CD con despliegue automatizado a producción con credenciales.
- Base de datos distinta a SQLite para desarrollo (se puede sugerir PostgreSQL para producción, pero no es obligatorio en este alcance).

### Autenticación externa
- OAuth con Google, GitHub, Apple, etc.
- Sistema de roles complejo (solo acceso demo / usuario registrado básico).

### Aplicaciones móviles nativas
- Flutter solo en modo Web. No hay objetivos de build para iOS/Android nativo en este alcance.

### Licencia definida
- El campo "Licencia" en README.md dice "Por definir — AccessHack 2026". No se define una licencia oficial en este documento.

---

## No-goals / Anti-objetivos

1. **No sobreingeniar:** Evitar capas de abstracción innecesarias, patrones de diseño sin justificación, o estructuras de proyecto complejas para el tamaño del mismo.
2. **No commitear secretos:** Ni claves API, ni tokens, ni credenciales de ningún tipo. `.env.example` es solo plantilla de nombres de variables.
3. **No afirmar eficacia clínica:** Ningún parte del código o la documentación debe sugerir que el sistema "trata", "cura" o "diagnostica" alguna condición de salud.
4. **No datos reales:** Reiterar: el repositorio nunca debe contener datos que identifiquen a personas reales.

---

## Restricciones transversales

| Restricción | Detalle |
|-------------|---------|
| **Idioma** | Todo el código, comentarios, strings de UI y mensajes de error en inglés. |
| **Accesibilidad** | Objetivo WCAG 2.2 AA en todos los componentes web y Flutter Web. |
| **Permiso para código de referencia** | Cualquier toma de código del repo `trevolcanm10/g7-riesgo-ansiedad-social` (rama `prueba/integracion-apim`) requiere **permiso explícito** del titular. Sin copiar sin autorización. |
| **Sin diagnóstico médico** | Visible en UI y en documentación. |
| **Sin secretos en repo** | `backend/.env` gitignorado; `backend/.env.example` versionado solo con nombres de variables. |
| **Modularidad monólito** | Las 4 carpetas de módulo (`identity/`, `wellbeing/`, `planner/`, `inclusion/`) viven bajo un mismo repo FastAPI; no hay separación de repos por módulo. |
| **Versionado Alembic** | `backend/alembic.ini` y migraciones versionadas; no se regenera `alembic.ini` en cada setup sin razón. |
| **SQLite WAL/SHM** | Ignorados en `.gitignore`; no commiteados. |

---

## Leyenda de cambios (CHANGELOG — inicio)

| Fecha | Cambio | Autor |
|-------|--------|-------|
| 2026-01-01 | Alcance inicial para AccessHack 2026. | trevolcanm10 |
