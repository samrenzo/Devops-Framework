# syntax=docker/dockerfile:1

# ---- Stage 1: builder ----
# Installs dependencies into a venv. This stage has pip, build tools, caches -
# none of that ends up in the final image.
FROM python:3.12-slim AS builder

WORKDIR /build

# Install into a venv so we can copy just the venv into the final stage,
# rather than copying site-packages + figuring out what's actually needed.
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ---- Stage 2: runtime ----
# Minimal final image: no compilers, no pip cache, no apt lists, non-root user.
FROM python:3.12-slim AS runtime

# Create an unprivileged user - never run application containers as root.
RUN groupadd -r appuser && useradd -r -g appuser -d /app -s /sbin/nologin appuser

WORKDIR /app

# Bring in only the venv built in the previous stage.
COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY app/app.py .

# Drop privileges before running anything.
USER appuser

ENV APP_ENV=production \
    PORT=8080

EXPOSE 8080

# Basic container-level health check (in addition to K8s probes added in Phase 4)
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request,sys; sys.exit(0) if urllib.request.urlopen('http://127.0.0.1:8080/healthz').status==200 else sys.exit(1)"

# gunicorn, not flask's dev server - dev server is single-threaded and warns
# against production use directly in its own output.
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "app:app"]
