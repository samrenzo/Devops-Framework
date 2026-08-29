"""
Minimal Flask app for the devops-platform containers phase.
Deliberately simple - the point of this phase is the Docker/registry/scanning
pipeline around the app, not the app itself. Health/ready endpoints are here
on purpose: Phase 4 (Kubernetes) will wire these into liveness/readiness probes.

Phase 7 addition: /metrics exposes Prometheus-format metrics so the
observability stack has real application-level data to show, not just node
CPU/memory. request_count and request_latency are the two metrics almost
every real service exports; error_count feeds Phase 8's alerting.
"""
import os
import socket
import time
from datetime import datetime, timezone

from flask import Flask, jsonify, request, Response
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST

app = Flask(__name__)

START_TIME = datetime.now(timezone.utc)

REQUEST_COUNT = Counter(
    "app_request_count", "Total HTTP requests", ["method", "path", "status"]
)
REQUEST_LATENCY = Histogram(
    "app_request_latency_seconds", "Request latency in seconds", ["path"]
)
ERROR_COUNT = Counter(
    "app_error_count", "Total unhandled errors", ["path"]
)


@app.before_request
def _start_timer():
    request._start_time = time.time()


@app.after_request
def _record_metrics(response):
    if hasattr(request, "_start_time"):
        elapsed = time.time() - request._start_time
        REQUEST_LATENCY.labels(path=request.path).observe(elapsed)
    REQUEST_COUNT.labels(
        method=request.method, path=request.path, status=response.status_code
    ).inc()
    return response


@app.route("/")
def index():
    return jsonify(
        message="devops-platform sample app",
        hostname=socket.gethostname(),
        env=os.environ.get("APP_ENV", "unset"),
    )


@app.route("/healthz")
def healthz():
    """Liveness: is the process alive at all."""
    return jsonify(status="ok"), 200


@app.route("/readyz")
def readyz():
    """Readiness: is it ready to serve traffic. Trivial here; later phases
    might check DB connectivity etc. before returning 200."""
    uptime = (datetime.now(timezone.utc) - START_TIME).total_seconds()
    return jsonify(status="ready", uptime_seconds=round(uptime, 1)), 200


@app.route("/metrics")
def metrics():
    """Prometheus scrapes this endpoint. Deliberately unauthenticated -
    standard practice, since it's internal cluster traffic only (no Ingress
    exposes this publicly in any phase of this project)."""
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)


@app.route("/crash")
def crash():
    """Deliberately errors, for testing alerting (Phase 8) against
    app_error_count and a non-2xx spike in app_request_count."""
    ERROR_COUNT.labels(path="/crash").inc()
    raise RuntimeError("Deliberate failure for testing alerting/observability")


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
