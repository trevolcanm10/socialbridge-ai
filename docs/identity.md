# Identity API

Use synthetic accounts only. Run the backend setup from the root README.
Set JWT_SECRET in the ignored `backend/.env` file or process environment.
Generate a unique random value locally. Never share it or put it in source control.
For a temporary PowerShell session, run these commands from `backend/` before starting Uvicorn:

~~~powershell
$env:JWT_SECRET = python -c "import secrets; print(secrets.token_urlsafe(32))"
$env:JWT_EXPIRE_MINUTES = "30"
python -m alembic upgrade head
python -m uvicorn main:app --reload
~~~

JWT_SECRET has no default and must contain at least 32 bytes after trimming.
JWT_EXPIRE_MINUTES accepts integers from 1 through 1440 and defaults to 30.
Use the same secret across workers. Rotating it invalidates previous tokens.
Identity returns 503 for missing or invalid settings. Health and migrations
remain available. Use HTTPS outside local development.

## Public demo safeguards

Apply `python -m alembic upgrade head` before starting the API. Use a single
worker for these in-memory quotas. They reset on restart and are independent
across replicas. For a multi-worker deployment enforce shared quotas at the
gateway. Configure the server to trust forwarded addresses only from the
actual reverse proxy. The application uses the ASGI client address directly.

| Scope | Limit in a sliding 60-second window | When exhausted |
|---|---:|---|
| Login and registration combined per address | 12 attempts | 429 with Retry-After in seconds |
| New demo sessions per address | 6 attempts | 429 with Retry-After in seconds |
| Gemini per address | 6 outbound attempts | Local suggestions |
| Gemini across the process | 30 outbound attempts | Local suggestions |

Gemini retries consume the same budget. Assessment storage, prediction and
private guidance remain independent. Do not repeat a successful POST to get
another report. All API requests have a 32 KiB body limit, including streamed
requests (413). API responses include no-store, nosniff, frame denial,
no-referrer and disabled camera, microphone and geolocation permissions.

Demo accounts store the token expiration as Unix seconds. For pre-migration
demos the migration allows the maximum token lifetime (24 hours) from upgrade.
Each new demo session removes up to 100 expired demo accounts after a five-minute
grace period, including their selections, private requests, assessments and
activities in the same transaction. Registered users and missing expiration
values are excluded. Expiration still prevents JWT access during the grace period.
If traffic stops, cleanup waits for the next demo. To run a batch independently,
schedule `python -m modules.identity.cleanup` against the same database.
Only the count is printed. This is logical deletion from the live database.

## Contract

All paths below are relative to /api/v1/identity. Send JSON for credentials.
Interactive OpenAPI documentation is available at /docs.

| Method and path | Input | Success | Other responses |
| --- | --- | --- | --- |
| POST /register | Credentials | 201 Profile | 409 duplicate email, 422 invalid input |
| POST /login | Credentials | 200 Token | 401 invalid credentials, 422 invalid input |
| POST /demo | No body | 200 Token for a new demo | 503 invalid settings |
| GET /me | Authorization header | 200 Profile | 401 missing, invalid or expired bearer token |

Example credentials for registration and login:

~~~json
{"email":"student@example.com","password":"synthetic-only-pass"}
~~~

Emails are case-folded for uniqueness and login. Registration accepts
12 to 128 password characters. The database stores only Argon2id hashes.
Registration returns the profile. Call login separately to obtain a token. Flutter does this automatically.

Example profile:

~~~json
{"id":"6ca23889-7e45-469d-a820-b4131de82900","email":"student@example.com","is_demo":false}
~~~

Token response (expires_in is measured in seconds):

~~~json
{"access_token":"<JWT>","token_type":"bearer","expires_in":1800}
~~~

Send `Authorization: Bearer <JWT>` to GET /me. HS256 tokens carry the user ID
in sub and require iat and exp. The server resolves the profile from the
database using that subject. A deleted account returns 401. Errors use
a JSON detail field, e.g. `{"detail":"Invalid credentials"}`.

Each demo request creates a distinct persistent user with is_demo true,
null email and no password. A demo cannot log in with credentials.
Token expiration ends access but does not delete the row. A new demo
starts with a new ID. There is no shared demo account or refresh endpoint. Logout clears the
in-memory token on the client. It does not revoke the JWT on the server.
