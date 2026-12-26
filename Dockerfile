FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64 AS base

FROM base AS web
RUN apt-get update && apt-get install -y --no-install-recommends git curl unzip xz-utils libglu1-mesa
RUN git clone --depth 1 --branch 3.41.7 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}" CI=true TAR_OPTIONS=--no-same-owner
RUN flutter config --no-analytics && flutter precache --web
WORKDIR /src
COPY frontend/pubspec.yaml frontend/pubspec.lock ./
RUN flutter pub get --enforce-lockfile
COPY frontend/lib lib/
COPY frontend/fonts fonts/
COPY frontend/web web/
RUN flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run

FROM base AS runtime
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 \
    DATABASE_URL=sqlite:////data/socialbridge.db \
    OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -m -u 10001 -s /usr/sbin/nologin app \
    && install -d -m 0700 -o app -g app /data
COPY backend/requirements.txt backend/requirements-ml.txt backend/constraints-linux-py312.txt ./
RUN pip install --no-cache-dir --only-binary=:all: -c constraints-linux-py312.txt -r requirements.txt -r requirements-ml.txt \
    && pip check
COPY backend/api api/
COPY backend/core core/
COPY backend/modules modules/
RUN python -c "from modules.planner import workload as p; from modules.wellbeing import inference as w; import hashlib; w.verified_bytes(w.MODEL_PATH); assert hashlib.sha256(p.MODEL_PATH.read_bytes()).hexdigest() == p.SHA256"
COPY backend/migrations migrations/
COPY backend/main.py backend/alembic.ini ./
COPY --from=web /src/build/web public/
USER 10001:10001
VOLUME ["/data"]
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=4s --start-period=20s --retries=3 \
    CMD ["python", "-c", "from urllib.request import urlopen; import json; assert json.load(urlopen('http://127.0.0.1:8000/api/v1/health', timeout=3))['status']=='ok'"]
CMD ["sh", "-ec", "umask 077; alembic upgrade head; exec uvicorn main:app --host 0.0.0.0 --port 8000 --workers 1 --no-access-log"]
