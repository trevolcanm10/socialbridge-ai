# Planner API

Use `/api/v1/planner` and the Identity `Authorization: Bearer <JWT>` header.
Demo and registered users have separate private calendars. Ownership always comes
from the token. Successful responses use `Cache-Control: no-store`. List and
weekly queries include only the current user's data.

| Method and path | Result |
|---|---|
| POST /activities | 201 with the new activity |
| GET /activities | 200 array sorted by due date and UUID, ascending |
| GET /activities/{id} | 200 activity |
| PUT /activities/{id} | 200 replacement, same UUID |
| DELETE /activities/{id} | 204, no body |
| GET /weekly-load?week_of=2026-12-09 | 200 summary for the week containing that local date |

List filters are optional inclusive `start` and `end` dates, `limit` from 1 to 100
(default 50) and nonnegative `offset` (default 0). Weekly load is independent of
pagination. Missing or expired credentials return 401. Unknown and foreign IDs
both return 404. Invalid input returns 422 without echoing private fields.

## Activity body

Synthetic POST or PUT example. Responses add an `id` UUID.

```json
{
  "title": "Practice presentation",
  "kind": "project",
  "due_date": "2026-12-09",
  "priority": "high",
  "duration_hours": 1.5,
  "completed": false
}
```

Required fields are a trimmed title (1–160 characters), kind (`assignment`,
`project`, `exam`, `event` or `commitment`) and due date (YYYY-MM-DD, the
deadline or event date). Calendar dates must allow a complete week through
Sunday, up to 9999-12-26. Priority is `low`, `medium` (default) or `high`.
Duration is a finite number of estimated hours from 0 to 168 or null (default).
Completed is boolean, default false. PUT resets omitted optional fields to their
defaults. Extra keys are rejected.

## Weekly response

- `week_start` and `week_end` are inclusive Monday and Sunday dates.
  `as_of` is the server observation time in Lima (UTC−05:00). Omitting
  `week_of` selects the current local week. Selecting another week does not
  move the clock used for urgency.
- `completed_count` is separate. Only pending activities enter `features`,
  in the original [ten-column order](ml-audit.md#planner--modelo_carga_academicajoblib).
  `horas_totales` sums known hours. `num_actividades`, `num_examenes`,
  `num_entregas` and `num_prioridad_alta` count pending items, exams,
  assignments plus projects, and high priorities respectively.
- `num_urgentes_48h` follows the [original calendar](https://github.com/trevolcanm10/g7-riesgo-ansiedad-social/blob/606088015ecd358081e7b415226740ee0d941498/frontend/lib/domain/services/calcular_carga_semanal.dart#L76-L134).
  Local due-date midnight must be at or after today's midnight and strictly before
  the current instant plus 48 hours. At Monday 00:00 Wednesday is excluded.
  At Monday 00:01 Wednesday is included if in the selected week.
- `dias_con_actividades` counts distinct pending dates, even with missing hours.
  `max_horas_dia` is the largest daily total. `concentracion_3dias` divides the
  three largest daily totals by total hours. Both are zero for zero total.
  `num_sin_duracion` counts unknown durations. Zero is known.
- `source: "logistic_regression"` returns `level` and `probabilities` keyed by
  `light`, `moderate`, `intense` (BAJA, MODERADA, ALTA). Probabilities follow
  the estimator's class labels. `suggestion` is a deterministic planning tip
  or an empty-week message. No titles, identifiers or Wellbeing data enter ML.
- `source: "hours_fallback"` returns `probabilities: null` on missing or
  incompatible dependencies, missing or invalid artifact, or inference failure.
  The original calendar's known-hours rule is light below 10, moderate from
  10 through 20 inclusive, intense above 20. Missing hours can understate work.
  No weekly predictions are persisted.

## Local setup

Run from `backend/`. Use Python 3.12. Install `python -m pip install -r requirements-dev.txt -r requirements-ml.txt`
and run `python -m pip check`. On Windows use the [shared constraints](wellbeing.md#authorized-verification).
Configure Identity, run `alembic upgrade head`, then `uvicorn main:app`.
Run `python -m pytest tests/test_planner.py -q` with synthetic calendars.

Use the trusted, authorized Joblib versioned at
`backend/modules/planner/artifacts/modelo_carga_academica.joblib` (included in a clean clone).
The adapter hashes the exact bytes before deserialization and checks runtime,
column order and classes. See [provenance and SHA-256](ml-audit.md).
Joblib can execute code. A matching hash identifies the approved bytes but
does not establish trust by itself. No upload or training endpoint exists.
The published evaluation used synthetic schedules with up to 24 activities.
Larger weeks are accepted, but predictive performance there is unverified.
