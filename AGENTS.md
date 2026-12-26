# AGENTS.md — SocialBridge AI (AccessHack 2026)

## Propósito
Esta guía establece convenciones y restricciones para agentes de IA que trabajen en este repositorio. El objetivo es evitar implementaciones fuera de alcance, garantizar consistencia y respetar las limitaciones éticas y técnicas del proyecto.

## Resumen del proyecto
**SocialBridge AI** — plataforma de accesibilidad para estudiantes universitarios que supera barreras a la participación académica mediante tecnología personalizada e inclusiva. Accesibilidad WCAG 2.2 AA como objetivo principal. No es herramienta de diagnóstico médico.

## Stack tecnológico
- **Backend:** FastAPI (Python 3.11+)
- **Frontend:** Flutter Web
- **Base de datos:** SQLite con SQLAlchemy ORM y Alembic para migraciones
- **ML/AI:** XGBoost sujeto a autorización con procedencia verificable; regresión logística basada exclusivamente en indicadores de agenda
- **Lenguaje:** Código, comentarios, UI y mensajes de error en inglés. Reportes y comunicación con el usuario en español.

## Estructura del monolito modular
```
socialbridge-ai/
├── .gitignore
├── .dockerignore
├── AGENTS.md
├── README.md
├── Dockerfile
├── docs/
│   ├── scope.md
│   └── design/
├── backend/
│   ├── alembic.ini
│   ├── main.py
│   ├── requirements*.txt
│   ├── constraints-*.txt
│   ├── .env.example
│   ├── modules/
│   │   ├── identity/    # Registro/acceso demo, perfiles básicos
│   │   ├── wellbeing/   # PHQ-9, GAD-7, 15 indicadores, XGBoost (autorizado), SHAP, Gemini
│   │   ├── planner/     # Agenda, regresión logística (sobre indicadores de agenda)
│   │   └── inclusion/   # Barreras, alternativas, solicitudes privadas
│   ├── api/             # Enrutado FastAPI, dependencias compartidas
│   ├── core/            # Configuración, seguridad mínima, utilidades
│   ├── migrations/      # Revisiones Alembic versionadas
│   └── tests/           # Pruebas unitarias/integración con datos sintéticos
└── frontend/
    ├── lib/
    ├── test/
    ├── web/
    ├── fonts/
    ├── pubspec.yaml
    └── README.md
```

## Restricciones críticas
1. **Idioma:** Código, comentarios, UI y mensajes de error en inglés. Reportes y comunicación con usuario en español.
2. **Accesibilidad:** Objetivo WCAG 2.2 AA. Componentes Flutter Web semánticos, contraste ≥ 4.5:1, navegación por teclado, etiquetas ARIA equivalentes en web.
3. **Ética y seguridad:**
   - No es herramienta de diagnóstico médico. Se indica claramente en UI.
   - **No usar datos reales** de estudiantes/pacientes. Solo datos sintéticos en tests.
   - **No commitear secretos.** Claves API (Gemini, etc.) viajan mediante variables de entorno (`backend/.env` — gitignorado).
   - `backend/.env.example` está versionado para onboarding; nunca contiene valores reales.
4. **Anti-sobreingeniería:** Evitar microservicios prematuros, message buses, capas de abstracción innecesarias. Mantenerlo como monolito modular.
5. **Referencia externa:** Repo `trevolcanm10/g7-riesgo-ansiedad-social` (rama `prueba/integracion-apim`): solo se puede reutilizar con **permiso explícito** del titular. Sin copiar código sin autorización.
6. **No diagnóstico:** Ningún endpoint o componente debe afirmar o implicar diagnóstico clínico.

## Comandos de desarrollo (informativos, solo referencia)
- `cd backend` — entrar al directorio del backend
- `uvicorn main:app --reload` — iniciar FastAPI desde `backend/`
- `cd frontend` y `flutter run -d chrome` — servir frontend Flutter Web
- `alembic revision --autogenerate` — generar nueva migración desde `backend/`
- `alembic upgrade head` — aplicar migraciones a SQLite desde `backend/`
- `pytest` — ejecutar pruebas desde `backend/` (datos sintéticos)
- `flutter analyze` — análisis estático Dart desde `frontend/`

## Flujo de trabajo para agentes
1. **Lee obligatoriamente** `docs/scope.md` antes de proponer cualquier cambio.
2. Si una funcionalidad no está clara si está "in scope" o "out of scope", **pregunta** antes de implementar.
3. No agregar nuevas dependencias sin justificación en el scope.
4. Mantener idioma inglés en el código; español en la comunicación con el usuario.
5. Si se necesita una clave API o secreto, solicitar variable de entorno en `backend/.env` (no commitear).
6. Todo cambio en la estructura de módulos o API debe ser compatible con los 4 módulos: Identity, Wellbeing, Planner, Inclusion.
