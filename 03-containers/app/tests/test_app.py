"""
Minimal test suite for the sample app. Just enough to give the CI pipeline
something real to gate on - not meant to be exhaustive test coverage.
"""
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import pytest
from app import app as flask_app


@pytest.fixture
def client():
    flask_app.config["TESTING"] = True
    with flask_app.test_client() as client:
        yield client


def test_index(client):
    resp = client.get("/")
    assert resp.status_code == 200
    assert "message" in resp.get_json()


def test_healthz(client):
    resp = client.get("/healthz")
    assert resp.status_code == 200
    assert resp.get_json()["status"] == "ok"


def test_readyz(client):
    resp = client.get("/readyz")
    assert resp.status_code == 200
    body = resp.get_json()
    assert body["status"] == "ready"
    assert "uptime_seconds" in body


def test_404_on_unknown_route(client):
    resp = client.get("/nope")
    assert resp.status_code == 404


def test_metrics_endpoint(client):
    resp = client.get("/metrics")
    assert resp.status_code == 200
    body = resp.get_data(as_text=True)
    # Confirm our custom metrics are actually registered, not just that
    # the endpoint returns 200 - a Prometheus client library bug could
    # still return 200 with an empty body otherwise.
    assert "app_request_count" in body
    assert "app_request_latency_seconds" in body
