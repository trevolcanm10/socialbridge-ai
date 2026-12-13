# SocialBridge AI

**AccessHack 2026** — Plataforma de accesibilidad para empoderar a estudiantes universitarios y superar barreras a la participación académica mediante tecnología personalizada e inclusiva.

> **Descargo de responsabilidad:** SocialBridge AI **no es una herramienta de diagnóstico médico**. No proporciona diagnósticos clínicos ni sustituye el juicio de un profesional de salud mental. Los datos usados son sintéticos o de prueba; no se procesan datos reales de estudiantes ni pacientes. No commitean secretos ni claves API en el repositorio.

---

## Stack tecnológico

| Capa | Tecnología |
|------|------------|
| **Backend** | FastAPI (Python 3.11+) |
| **Frontend** | Flutter Web |
| **Base de datos** | SQLite (desarrollo) / SQLAlchemy ORM |
| **Migraciones** | Alembic |
| **ML/AI** | XGBoost, SHAP, Gemini API (con fallback) |
| **Contenedor** | Docker (multi-stage) |
| **CI/CD** | GitHub Actions básico |

---

## Módulos

| Módulo | Descripción |
|--------|-------------|
| **Identity** | Registro de usuario, acceso demo, perfiles básicos. Sin roles innecesarios. |
| **Wellbeing** | Cuestionarios PHQ-9 y GAD-7, 15 indicadores de bienestar, modelo XGBoost con explicabilidad SHAP, integración opcional Gemini (fallback), historial sintético de evaluaciones. |
| **Planner** | Agenda académica, clasificación de carga semanal mediante regresión logística. |
| **Inclusion** | Catálogo de barreras, alternativas de ajuste razonable, solicitudes privadas (sin exposición pública de datos sensibles). |

---

## Flutter frontend

See [Android and Web setup](frontend/README.md) for development and verification.

## Identity

See the [Identity API contract](docs/identity.md) for registration, login,
isolated demos and the current profile. Configure JWT_SECRET before starting
the server to enable Identity. For local PowerShell sessions, run this after
activating the virtual environment and before starting Uvicorn.

~~~powershell
$env:JWT_SECRET = python -c "import secrets; print(secrets.token_urlsafe(32))"
~~~

## Backend setup

Run from the repository root with Python 3.11+ in PowerShell.

~~~powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
if (!(Test-Path .env)) { Copy-Item .env.example .env }
python -m alembic upgrade head
python -m pytest
python -m uvicorn main:app --reload
~~~

In another terminal, run `Invoke-RestMethod http://127.0.0.1:8000/api/v1/health`.
The liveness endpoint returns HTTP 200 with `{"status":"ok"}` independently of database availability.

Set `DATABASE_URL` in the environment or in the local .env file.
Environment variables take precedence. The default is `sqlite:///./socialbridge.db`.
Tests use a temporary SQLite file.

The baseline contains no domain tables. When adding models, import them in
`migrations/env.py` so Alembic sees their metadata. Generate and review each revision
before applying it. Keep `alembic.ini` and `migrations/` under version control.

~~~powershell
python -m alembic revision --autogenerate -m "Describe schema change"
python -m alembic upgrade head
python -m alembic check
~~~

---

## Accesibilidad

- **Objetivo:** WCAG 2.2 AA.
- Componentes Flutter Web semánticos, contraste ≥ 4.5:1 (AA normal), navegación exclusiva por teclado, etiquetas ARIA equivalentes en renderizado web.
- Se realizan auditorías manuales de accesibilidad en cada iteración.

---

## Referencia y permisos

- Repositorio de referencia: `trevolcanm10/g7-riesgo-ansiedad-social`, rama `prueba/integracion-apim`.
- **Reutilización condicionada a permisos:** Cualquier código o patrón tomado de ese repositorio requiere permiso explícito del titular. Este proyecto no copia código previo sin autorización.

---

## Licencia

*Por definir — AccessHack 2026.*

---

**Autor:** trevolcanm10
