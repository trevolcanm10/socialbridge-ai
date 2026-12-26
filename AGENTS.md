# AGENTS.md — SocialBridge AI (AccessHack 2026)

## Propósito
Esta guía establece convenciones y restricciones para agentes de IA que trabajen en este repositorio. El objetivo es evitar implementaciones fuera de alcance, garantizar consistencia y respetar las limitaciones éticas y técnicas del proyecto.

## Resumen del proyecto
**SocialBridge AI** — plataforma de accesibilidad para estudiantes universitarios que supera barreras a la participación académica mediante tecnología personalizada e inclusiva. Accesibilidad WCAG 2.2 AA como objetivo principal. No es herramienta de diagnóstico médico.

## Stack tecnológico
- **Backend:** FastAPI (Python 3.11+)
- **Frontend:** Flutter Web & Android (Mobile First)
- **Base de datos:** SQLite con SQLAlchemy ORM y Alembic para migraciones
- **ML/AI:** XGBoost sujeto a autorización con procedencia verificable; regresión logística basada exclusivamente en indicadores de agenda
- **Lenguaje:** Código, comentarios, UI y mensajes de error en inglés. Reportes y comunicación con el usuario en español.

## Estructura del monolito modular
```
socialbridge-ai/
├── .gitignore
├── AGENTS.md
├── README.md
├── alembic.ini
├── main.py
├── requirements*.txt
├── .env.example
├── Dockerfile
├── docs/
│   └── scope.md
├── modules/
│   ├── identity/    # Registro/acceso demo, perfiles básicos
│   ├── wellbeing/   # PHQ-9, GAD-7, 15 indicadores, XGBoost (autorizado), SHAP, Gemini
│   ├── planner/     # Agenda, regresión logística (sobre indicadores de agenda)
│   └── inclusion/   # Barreras, alternativas, solicitudes privadas
├── api/             # Enrutado FastAPI, dependencias compartidas
├── core/            # Configuración, seguridad mínima, utilidades
├── schemas/         # Modelos Pydantic (SQLAlchemy + API)
└── tests/           # Pruebas unitarias/integración con datos sintéticos
```

## Restricciones críticas
1. **Idioma:** Código, comentarios, UI y mensajes de error en inglés. Reportes y comunicación con usuario en español.
2. **Accesibilidad:** Objetivo WCAG 2.2 AA. Componentes Flutter Web semánticos, contraste ≥ 4.5:1, navegación por teclado, etiquetas ARIA equivalentes en web.
3. **Ética y seguridad:**
   - No es herramienta de diagnóstico médico. Se indica claramente en UI.
   - **No usar datos reales** de estudiantes/pacientes. Solo datos sintéticos en tests.
   - **No commitear secretos.** Claves API (Gemini, etc.) viajan mediante variables de entorno (`.env` — gitignorado).
   - `.env.example` está versionado para onboarding; nunca contiene valores reales.
4. **Anti-sobreingeniería:** Evitar microservicios prematuros, message buses, capas de abstracción innecesarias. Mantenerlo como monolito modular.
5. **Referencia externa:** Repo `trevolcanm10/g7-riesgo-ansiedad-social` (rama `prueba/integracion-apim`): solo se puede reutilizar con **permiso explícito** del titular. Sin copiar código sin autorización.
6. **No diagnóstico:** Ningún endpoint o componente debe afirmar o implicar diagnóstico clínico.

## Comandos de desarrollo (informativos, solo referencia)
- `uvicorn main:app --reload` — iniciar FastAPI
- `flutter run -d web` — servir frontend Web
- `flutter run -d android` — servir frontend Android
- `alembic revision --autogenerate` — generar nueva migración
- `alembic upgrade head` — aplicar migraciones a SQLite
- `pytest` — ejecutar pruebas (datos sintéticos)
- `flutter analyze` — análisis estático Dart

## Flujo de trabajo para agentes
1. **Lee obligatoriamente** `docs/scope.md` antes de proponer cualquier cambio.
2. Si una funcionalidad no está clara si está "in scope" o "out of scope", **pregunta** antes de implementar.
3. No agregar nuevas dependencias sin justificación en el scope.
4. Mantener idioma inglés en el código; español en la comunicación con el usuario.
5. Si se necesita una clave API o secreto, solicitar variable de entorno en `.env` (no commitear).
6. Todo cambio en la estructura de módulos o API debe ser compatible con los 4 módulos: Identity, Wellbeing, Planner, Inclusion.