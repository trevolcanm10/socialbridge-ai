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

## Local Docker run

Run from the repository root with Linux containers (AMD64). The build uses
Flutter 3.41.7 with its pub lockfile and a digest-pinned Python 3.12 slim image.
The runtime installs CPU XGBoost and the shared Planner and Wellbeing dependencies
using [Linux constraints](backend/constraints-linux-py312.txt). It contains both model
files. Use only the authorized artifacts in the [ML audit](docs/ml-audit.md).
The UBJ and the Planner joblib are versioned in this repository and arrive
with a clean clone. Missing or mismatched artifacts fail the build. Do not
publish this local image.

Keep a private `backend/.env` with a random `JWT_SECRET` of at least 32 bytes.
For a fresh installation use the keys from [backend/.env.example](backend/.env.example).
Never pass secrets as build arguments. PowerShell or a POSIX shell:

```sh
docker build --platform linux/amd64 -t socialbridge:local .
docker volume create socialbridge-data
docker run -d --name socialbridge -p 127.0.0.1:8000:8000 --env-file backend/.env -e DATABASE_URL=sqlite:////data/socialbridge.db -e GEMINI_ENABLED=false -v socialbridge-data:/data socialbridge:local
docker inspect --format '{{.State.Health.Status}}' socialbridge
docker logs socialbridge
```

Open [Flutter Web](http://127.0.0.1:8000/) and [API health](http://127.0.0.1:8000/api/v1/health).
FastAPI serves both on the same origin. Client routes such as `/planner`
serve the Flutter shell. Reloading clears the in-memory token and private
routes require sign-in again. Unknown API paths and missing assets return 404.
The container runs as UID/GID 10001, applies Alembic migrations before starting
one Uvicorn worker and checks HTTP health every 15 seconds. Health checks
verify API availability, not inference. See [demo limits](docs/identity.md#public-demo-safeguards).

Use synthetic demo data only. To verify experimental Wellbeing locally,
add `-e WELLBEING_ML_ENABLED=true` before the image name and submit a demo
scenario. Check the prediction and three SHAP factors. Planner's weekly
response should have `source=logistic_regression` and three probabilities.
See [Wellbeing](docs/wellbeing.md) and [Planner](docs/planner.md).
The example disables external Gemini calls regardless of the local file.

Stop and remove the container with `docker stop socialbridge` and
`docker rm socialbridge`. Repeat the run command with the same named
volume to keep SQLite across container replacements. The explicit database
URL overrides any local relative path in `.env`. Back up the volume before
upgrading. A host bind mount must be writable by UID 10001.

## Flutter Web frontend

See [Flutter Web setup](frontend/README.md) for development and verification.

## Identity

See the [Identity API contract](docs/identity.md) for registration, login,
isolated demos and the current profile. Configure JWT_SECRET before starting
the server to enable Identity. For local PowerShell sessions, run this after
activating the virtual environment and before starting Uvicorn.

~~~powershell
$env:JWT_SECRET = python -c "import secrets; print(secrets.token_urlsafe(32))"
~~~

## Backend setup

Run from `backend/` with Python 3.11+ in PowerShell.

~~~powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
if (!(Test-Path .env)) { Copy-Item .env.example .env }
python -m alembic upgrade head
python -m pytest
python -m uvicorn main:app --reload
~~~

For optional local ML inference on Python 3.12, install `requirements-ml.txt` with
`python -m pip install -r requirements-ml.txt`. See [Planner](docs/planner.md#local-setup)
and [Wellbeing](docs/wellbeing.md).

In another terminal, run `Invoke-RestMethod http://127.0.0.1:8000/api/v1/health`.
The liveness endpoint returns HTTP 200 with `{"status":"ok"}` independently of database availability.

Set `DATABASE_URL` in the environment or in the local `backend/.env` file.
Environment variables take precedence. Relative SQLite paths such as the default
`sqlite:///./socialbridge.db` resolve against `backend/` regardless of the working
directory. Absolute, in-memory and non-SQLite URLs are preserved.
Tests use a temporary SQLite file.

The baseline contains no domain tables. When adding models, import them in
`backend/migrations/env.py` so Alembic sees their metadata. Generate and review each revision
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
