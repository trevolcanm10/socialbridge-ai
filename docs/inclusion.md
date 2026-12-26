# Inclusion Module — Catalog Contract

**Archivo:** `backend/modules/inclusion/catalog.json`

**Propósito:** Catálogo estructurado de barreras académicas y alternativas de ajuste razonable. Diseñado para su consumo por el módulo Inclusion y por herramientas frontend (Flutter Web) sin dependencia de lógica backend en tiempo de ejecución.

---

## Estructura del JSON

El catálogo está organizado en seis categorías temáticas, cada una con tres barreras identificadas. Cada barrera incluye:

- **`id`** — Identificador estable y permanente (formato kebab-case, sin espacios).
- **`name`** — Nombre descriptivo en inglés, lenguaje inclusivo y no clínico.
- **`description`** — Descripción del obstáculo tal como existe en contextos académicos típicos, sin lenguaje patologizante ni de "deficiencia".
- **`alternatives`** (arreglo) — Dos propuestas de ajuste o solución, cada una con su propio `id`, `name` y `description`. Las alternativas no son "curaciones" ni "tratamientos", sino modificaciones organizativas, ambientales o procedurales.

**Total:** 6 categorías × 3 barreras × 2 alternativas = 18 entradas de barrera + 36 entradas de alternativa.

---

## Categorías incluidas

1. **Physical and Architectural** — Barreras relacionadas con el entorno físico del campus y edificios académicos.
2. **Digital Accessibility** — Barreras en sistemas de aprendizaje digital, contenido y tecnologías de información.
3. **Attitudinal and Stigma** — Barreras derivadas de percepciones, prejuicios o prácticas sociales institucionalizadas.
4. **Systemic and Procedural** — Barreras originadas en procesos institucionales, políticas y procedimientos administrativos.
5. **Communication Barriers** — Barreras en la forma en que la información se difunde y comunica en el ámbito académico.
6. **Time and Schedule** — Barreras relacionadas con la distribución horaria, calendarios y tiempos de evaluación.

---

## Uso previsto

- **Consumo frontend:** El catálogo se lee una vez al inicio o al cambiar de contexto de módulo. Los IDs y nombres se utilizan para etiquetado de UI, filtros y descripción de tarjetas en la interfaz de Inclusion.
- **Sin lógica de negocio en el consumidor:** El frontend no debe contener lógica de decisión sobre qué alternativa aplicar. Su rol es presentar las alternativas asociadas a cada barrera detectada.
- **Actualizaciones:** Si el catálogo se actualiza (nuevas barreras o alternativas), se versiona el archivo JSON y se comunica a través de `CHANGELOG.md` interno o notificación de actualización de módulo.
- **No diagnosis:** Ningún campo del catálogo debe interpretarse como diagnóstico médico o evaluación clínica. Todo el lenguaje está orientado a la descripción de obstáculos ambientales y organizativos.

---

## Convenios de formato

- **IDs:** Kebab-case alfanuméricos, singulares, inglés, sin caracteres especiales. Ej: `mobility-access`, `flexible-seating`.
- **Lenguaje:** Inglés (todos los strings del JSON). El documento `docs/inclusion.md` y los reportes al usuario usan español.
- **Sin términos médicos:** Evitar palabras como "síndrome", "paciente", "diagnóstico", "terapia", "tratamiento". Usar "estudiante", "usuario", "acomodación", "obstáculo".
- **Enfoque:** Las descripciones se centran en el entorno y la organización, no en las capacidades o limitaciones individuales.

---

## Integridad del catálogo

- El archivo `catalog.json` es la fuente de verdad. Si la interfaz difiere del catálogo, hay que actualizarla.
- No se eliminan barreras existentes sin versionamiento. Se añaden nuevas categorías o alternativas mediante parches al JSON.
- El archivo reside en `backend/modules/inclusion/catalog.json` y es versionado junto con el resto del módulo Inclusion.

---

**Atendiendo al alcance de AccessHack 2026:** Este catálogo es de solo lectura para el frontend, datos sintéticos sin datos reales de estudiantes, y forma parte del módulo Inclusion que opera de forma independiente del predictor Wellbeing y la regresión logística del módulo Planner.

## API de Inclusion

El prefijo es `/api/v1/inclusion`. Todas las rutas requieren `Authorization: Bearer <JWT>` de [Identity](identity.md), incluido el acceso demo. Los cuerpos JSON usan `Content-Type: application/json`. El servidor obtiene el propietario del token y rechaza campos adicionales como `user_id`. Usar solo datos ficticios.

| Método y ruta | Resultado correcto |
|---|---|
| GET /barriers | 200 con el arreglo de categorías, barreras y alternativas del catálogo |
| GET /barriers/{barrier_id} | 200 con una barrera y sus dos alternativas |
| GET /selection | 200 con los IDs guardados para la cuenta actual |
| PUT /selection | 200 con la selección completa reemplazada en una transacción |
| GET /recommendations | 200 con las barreras elegidas y sus alternativas en orden de catálogo |
| POST /requests | 201 con el borrador creado y su UUID en `id` |
| GET /requests | 200 con los borradores propios en orden de UUID |
| GET /requests/{request_id} | 200 con el borrador propio |
| PATCH /requests/{request_id} | 200 con el borrador actualizado |
| DELETE /requests/{request_id} | 204 sin cuerpo |

### Selección y recomendaciones

Ejemplo de cuerpo para PUT y de respuesta para GET o PUT de selección

```json
{"barrier_ids":["classroom-setup","exam-timing"]}
```

Se admiten de 0 a 18 IDs de barreras existentes y sin repetir. Con `{"barrier_ids":[]}` se borra la selección sin modificar solicitudes. Una selección inválida conserva el estado anterior. Sin selección, las recomendaciones devuelven `[]`. Para una misma selección y versión del catálogo, el resultado siempre tiene el mismo orden. No intervienen modelos, puntuaciones ni otros módulos académicos.

### Solicitudes privadas

Ejemplo de POST a `/requests`

```json
{
  "barrier_id": "classroom-setup",
  "alternative_id": "flexible-seating",
  "message": "Please provide adjustable seating for the sample workshop."
}
```

Los tres campos son obligatorios al crear. El mensaje admite de 1 a 2000 caracteres después de quitar espacios exteriores. La alternativa debe pertenecer a la barrera. Puede elegirse cualquier par válido del catálogo aunque no esté en la selección actual.

Para editar, enviar uno o varios campos, por ejemplo `{"message":"Please reserve an adjustable desk."}`. No se admiten valores nulos. Al cambiar de barrera, enviar también una alternativa compatible en el mismo PATCH. La API solo guarda borradores privados en SQLite. No envía mensajes a terceros. Al expirar el JWT de una demo se pierde acceso a sus borradores. Otra demo usa una identidad distinta.

### Errores

Las respuestas contienen `detail` en inglés y omiten el contenido enviado. Un token inválido o vencido produce 401. Una barrera inexistente en la consulta individual produce 404. Una solicitud ajena y una inexistente producen el mismo 404. Un UUID mal formado, datos inválidos o una combinación incompatible producen 422. Una configuración JWT inválida produce 503.

### Verificación

Desde `backend/`, ejecutar `python -m alembic upgrade head`, `python -m alembic check` y `python -m pytest`. El catálogo se valida al importar el módulo. Los cambios de contenido requieren reiniciar el servidor.
