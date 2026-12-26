# Wellbeing Module — Assessment Catalog

**Catalog** [backend/modules/wellbeing/catalog.json](../backend/modules/wellbeing/catalog.json), version 2.0.0

The catalog defines **29 response items** in `items` and **15 resulting indicators** in `indicators`. The seven entries in `xgboost_features` are an ordered subset of those results. They do not add questions or scores.

## Response items

Each PHQ-9 and GAD-7 response is an integer from 0 to 3. The labels are 0 (not at all), 1 (several days), 2 (more than half the days) and 3 (nearly every day). Sum each questionnaire separately without weights. The other 13 responses pass through unchanged.

## PHQ-9

| ID | Item |
|---|---|
| phq1 | Little interest or pleasure in doing things |
| phq2 | Feeling down, depressed, or hopeless |
| phq3 | Trouble falling or staying asleep, or sleeping too much |
| phq4 | Feeling tired or having little energy |
| phq5 | Poor appetite or overeating |
| phq6 | Feeling bad about yourself — or that you are a failure or have let yourself or your family down |
| phq7 | Trouble concentrating on things, such as reading the newspaper or watching television |
| phq8 | Moving or speaking slowly that other people have noticed, or being fidgety or restless |
| phq9 | Thoughts that you would be better off dead or of hurting yourself in some way |

### Private guidance for item 9

Treat `phq9` as sensitive. Include its original 0 to 3 value in the sum for `PHQ9`. Do not persist the raw answer. Show the respondent the private help text in `items[].private_guidance`. The respondent chooses whether to seek support. No automatic notifications, institutional reports or referrals are triggered.

## GAD-7

| ID | Item |
|---|---|
| gad1 | Feeling nervous, anxious, or on edge |
| gad2 | Not being able to stop or control worrying |
| gad3 | Worrying too much about different things |
| gad4 | Trouble relaxing |
| gad5 | Being so restless that it is hard to sit still |
| gad6 | Becoming easily annoyed or irritable |
| gad7 | Feeling afraid as if something awful might happen |

## Resulting indicators

All bounds are inclusive. Only GPA accepts fractional values. The JSON type `number` allows whole and fractional values. Every other indicator uses `integer`.

### XGBoost inputs in exact order

| Position | Name | Source | Type | Range |
|---|---|---|---|---|
| 1 | PHQ9 | phq1 to phq9, sum | integer | 0-27 |
| 2 | GAD7 | gad1 to gad7, sum | integer | 0-21 |
| 3 | OnlineStress | ind1 | integer | 1-10 |
| 4 | FinancialStress | ind2 | integer | 1-10 |
| 5 | ExerciseFreq | ind3 | integer | 0-7 |
| 6 | SocialActivity | ind4 | integer | 0-10 |
| 7 | SleepHours | ind5 | integer | 3-10 |

### Other indicators excluded from XGBoost

| Name | Source | Type | Range |
|---|---|---|---|
| GPA | ind6 | number | 0-5 |
| FamilySupport | ind7 | integer | 1-10 |
| ScreenTime | ind8 | integer | 1-12 |
| AcademicStress | ind9 | integer | 1-10 |
| DietQuality | ind10 | integer | 1-10 |
| SelfEfficacy | ind11 | integer | 1-10 |
| PeerRelationship | ind12 | integer | 1-10 |
| SleepQuality | ind13 | integer | 0-10 |

## Scope and provenance

Use synthetic responses only in tests and demonstrations. The origin of the trained model's data is unverified. Model use requires explicit authorization and verified provenance. Keep inference disabled by default as described in [the project scope](scope.md).

SocialBridge AI is not a medical diagnostic tool. These results do not establish a diagnosis or determine access to academic support.

## Wellbeing API

Run `python -m alembic upgrade head` before starting FastAPI. Use the prefix
`/api/v1/wellbeing` and an [Identity](identity.md) token in
`Authorization: Bearer <JWT>` for every route. Demo sessions have their own
history. Use synthetic data only. Successful responses use `Cache-Control: no-store`.

| Method and path | Response |
|---|---|
| GET /catalog | 200 with the complete catalog, item IDs, ranges and scoring rules |
| POST /assessments | 201 with a saved result plus transient `private_guidance`, `prediction` and `report` |
| GET /history?limit=20&offset=0 | 200 with the caller's results, newest first, or an empty array |
| GET /history/{assessment_id} | 200 with one result belonging to the caller |

### Submit an assessment

Send `Content-Type: application/json`. For manual submissions the only top-level field is `answers`.
Include all 29 item IDs. Extra fields, missing answers, booleans, numeric
strings, non-finite values and out-of-range numbers are invalid. Use JSON
integers for all items except `ind6` (GPA), which also accepts decimals.

~~~json
{
  "answers": {
    "phq1": 1, "phq2": 1, "phq3": 1, "phq4": 1, "phq5": 1,
    "phq6": 1, "phq7": 1, "phq8": 1, "phq9": 0,
    "gad1": 2, "gad2": 2, "gad3": 2, "gad4": 2,
    "gad5": 2, "gad6": 2, "gad7": 2,
    "ind1": 2, "ind2": 4, "ind3": 3, "ind4": 5, "ind5": 8,
    "ind6": 3.75, "ind7": 7, "ind8": 12, "ind9": 1, "ind10": 9,
    "ind11": 8, "ind12": 6, "ind13": 0
  }
}
~~~

Example response with an illustrative UUID and UTC timestamp

~~~json
{
  "id": "d8708e85-873f-4f17-a164-4e63775199c2",
  "created_at": "2026-12-13T05:00:00+00:00",
  "catalog_version": "2.0.0",
  "indicators": {
    "PHQ9": 8, "GAD7": 14, "OnlineStress": 2, "FinancialStress": 4,
    "ExerciseFreq": 3, "SocialActivity": 5, "SleepHours": 8,
    "GPA": 3.75, "FamilySupport": 7, "ScreenTime": 12,
    "AcademicStress": 1, "DietQuality": 9, "SelfEfficacy": 8,
    "PeerRelationship": 6, "SleepQuality": 0
  },
  "report": {
    "source": "local",
    "suggestions": [
      "Choose one assignment and write down its next small step.",
      "Schedule a short break between two study sessions."
    ]
  },
  "prediction": null,
  "private_guidance": null
}
~~~

### Privacy and history

For a positive item 9 response, the submission receipt contains the private
help text from the catalog. A zero score returns null. Show guidance privately
and avoid logging requests or receipts. History omits the field entirely.
SQLite stores the result UUID, owner ID, UTC timestamp, catalog version and
15 indicators. Direct indicators retain their original numeric values.
There is no stored answer sheet, individual questionnaire response or item 9 flag.

The list defaults to 20 results. Use `limit` from 1 to 100 and a nonnegative
`offset`. Equal timestamps are ordered by descending UUID. A new demo session
cannot recover another session's records.

### Errors and integrations

A missing or invalid token returns 401. A missing or foreign assessment returns
the same 404. Invalid input returns 422 with `{"detail":"Invalid wellbeing request"}`
without echoing answers. Invalid Identity configuration returns 503.

## Optional local inference

The default configuration returns the 15 indicators and `prediction: null`.
A missing, invalid or incompatible model also returns null. No substitute
prediction is generated. Guidance for item 9 is independent of inference.
Neither the prediction nor its explanation is stored or returned by history.

The [local adapter](../backend/modules/wellbeing/inference.py) reads only the seven
ordered indicators above, verifies the SHA-256 before loading the same UBJ
bytes, and checks feature names, binary logistic objective and classes.
The receipt can contain a prediction with the following fields.

| Field | Meaning |
|---|---|
| class_0_probability | Probability at the column labeled 0 in the original classifier |
| level | low below 0.35, medium from 0.35 through 0.70 inclusive, high above 0.70 |
| shap_scale | class_0_log_odds |
| factors | Three entries with name, signed contribution and direction (increases, decreases or neutral), or null if explanation fails |

Tree SHAP explains the raw class 1 margin. Reverse the base and all seven
contributions, then verify the reconstructed class 0 probability before
ranking by absolute contribution. Ties retain feature order. The three
displayed factors alone cannot reconstruct the probability. They are not
percentages, diagnoses or causal effects. Gemini cannot change these results.

### Authorized verification

See [the audit](ml-audit.md) for hashes, provenance and limitations.
Keep `WELLBEING_ML_ENABLED=false` for normal operation until authorization
and training provenance are verified. In an approved synthetic test environment,
use Python 3.12 and the bundled `backend/modules/wellbeing/artifacts/xgboost_risk.ubj`.
The adapter verifies the SHA-256 recorded in the audit before loading the model.
To reproduce the Windows x64 verification from `backend/` in PowerShell,
use a clean environment with the resolved dependency versions.

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python -m pip install --only-binary=:all: -c constraints-win-py312.txt -r requirements-dev.txt -r requirements-ml.txt
.\.venv\Scripts\python -m pip check
.\.venv\Scripts\python -c "from modules.wellbeing.inference import load_model; load_model()"
```

For a parity check, set `WELLBEING_REFERENCE_DIR` to a trusted, isolated
directory containing only the two reference sources listed in the audit,
with their paths relative to services/prediction-ml. Set
`WELLBEING_ML_ENABLED=true` only in the verification process and run
`python -m pytest -q -rs`. Without these settings the relevant integration
tests are skipped. The normal application never imports the old service.
Restart workers after changing a provisioned artifact because the verified
model is cached per process. No training or external API key is required.

## Synthetic demo and optional Gemini suggestions

Sign in with `POST /api/v1/identity/demo`. With its bearer token, send one
of these JSON bodies to `POST /api/v1/wellbeing/assessments`.

~~~json
{"demo_scenario":"study_week"}
~~~

~~~json
{"demo_scenario":"exam_week"}
~~~

Both scenarios use a fixed set of 29 synthetic answers defined on the server.
The service applies the same catalog validation, scoring and private history
rules as a manual submission. Mixed bodies and unknown scenarios return 422.
A registered account requesting a scenario receives 403. The server reads
demo status from Identity, never from a request flag.

### Configuration

Install `requirements-ml.txt` in the backend environment. Configure these
variables in the local ignored .env file or deployment environment and restart
the backend. Leave credentials out of Flutter, version control and test logs.

| Variable | Default | Purpose |
|---|---|---|
| WELLBEING_ML_ENABLED | false | Allow experimental local XGBoost and SHAP only in demo sessions |
| GEMINI_ENABLED | false | Allow outbound requests for server-generated scenarios only |
| GEMINI_API_KEY | unset | Private Gemini API credential |
| GEMINI_MODEL | unset | Explicit model ID supporting JSON Schema structured output |
| GEMINI_TIMEOUT_MS | 4000 | Per-attempt SDK timeout in milliseconds, from 100 to 15000 |

For a local synthetic demo set `WELLBEING_ML_ENABLED=true`. To also exercise
Gemini set `GEMINI_ENABLED=true` and provide the key and model. Registered
accounts always get local suggestions and no experimental prediction.
Manual answers, even in a demo, never go to Gemini. A missing prediction
keeps the entire report local. No request is made to recover missing SHAP data.

### Context and output contract

The [report adapter](../backend/modules/wellbeing/reports.py) separates a fixed system
instruction from JSON context. It sends only the 15 server-generated indicators,
their catalog bounds, the existing prediction, available SHAP factors and a
closed set of study actions. It excludes IDs, tokens, history, individual
answers, private guidance and free text. Gemini only chooses two distinct
action IDs in order. Neither the score nor any explanation is generated by
Gemini. All displayed wording comes from the server action catalog.

The SDK uses [structured JSON output](https://ai.google.dev/gemini-api/docs/structured-output).
The backend accepts a single completed candidate and validates its JSON with
Pydantic. Extra fields, unknown IDs, duplicates and incomplete replies fall back
locally. The receipt contains `report.source` (`gemini` or `local`) and exactly two
English strings in `report.suggestions`. Reports are transient and never appear
in history. The local fallback uses relevant SHAP feature names when present,
then the fixed planning and break suggestions. It makes no claims about the user.

SDK retries are disabled. The adapter retries once after 250 ms on timeout,
connection failure or HTTP 408, 429, 500, 502, 503 or 504. The timeout is a
transport setting per attempt, not a wall-clock deadline for the endpoint.
Other errors, invalid configuration or a missing SDK use local suggestions.
Client code should not automatically repeat the POST because each successful
submission creates a new assessment.

Run `python -m pytest tests/test_wellbeing_reports.py -q -rs` to verify the
SDK with an intercepted HTTP transport. No live key is needed. The end-to-end
adapter test requires the audited UBJ and optional dependencies.
