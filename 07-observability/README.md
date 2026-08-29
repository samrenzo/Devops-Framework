# Phase 7 — Observability

## What's here

- `prometheus/` — plain `prometheus-community/prometheus` chart (NOT
  kube-prometheus-stack — that bundles the Operator + CRDs + extra
  controllers we don't have RAM for). Scrapes the sample app via
  `prometheus.io/scrape` pod annotations, not ServiceMonitor CRDs.
- `grafana/` — minimal Grafana, Prometheus wired as the default datasource,
  one dashboard-as-code (request rate, p95 latency, error rate, node CPU/mem).
- `loki/` — Loki + Promtail in single-binary/filesystem mode, no object
  storage backend, 24h retention.

## App changes that shipped alongside this phase

`03-containers/app/app.py` now exposes `/metrics` (Prometheus format) with
three custom metrics: `app_request_count`, `app_request_latency_seconds`,
`app_error_count`. These feed the dashboard above and will feed Phase 8's
alert rules directly.

## RAM reality check (same honesty as Phase 6)

Prometheus + Grafana + Loki together, trimmed as they are here, still add up
to real memory on a 1GB t3.micro already running k3s + ArgoCD + the app.
Realistic guidance:

- **Baseline (always on):** k3s system pods + ArgoCD + the sample app.
- **Add observability OR Vault/Kyverno, not all at once**, for a live demo.
  Use each phase's `teardown.sh` to free room before installing the other.
- If you specifically want everything running simultaneously for a single
  portfolio screenshot/recording session, that's a reasonable one-time
  exception - just don't expect it to run that way continuously, and say so
  if asked. Being upfront about a $0-budget single-node ceiling is a more
  credible portfolio story than pretending it all fits comfortably.

## Order of operations

```
./prometheus/scripts/install-prometheus.sh
./grafana/scripts/install-grafana.sh
./loki/scripts/install-loki.sh
```

Verify targets: port-forward Prometheus (9090), check Status > Targets — the
sample app pod should show as UP. Verify dashboard: port-forward Grafana
(3000), open the "Sample App" dashboard, hit `/crash` on the app a few times
via curl and watch the error-rate panel move.
