# Identity API

Use synthetic accounts only. Run the backend setup from the root README.
Set JWT_SECRET in the local ignored .env file or process environment.
Generate a unique random value locally. Never share it or put it in source control.
For a temporary PowerShell session, run this before starting Uvicorn:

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
