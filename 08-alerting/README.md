# Phase 8 — Alerting & Notification

## What's here

- `alerting-rules.yaml` — Prometheus alert rules built on Phase 7's app
  metrics (error rate, p95 latency, target down) plus cluster-level rules
  (crash-looping pods, node memory pressure, resource quota near limits).
- `alertmanager.yaml` — enables Alertmanager (Phase 7 left it off) and
  defines routing: warnings re-notify every 3h, critical every 1h.
- `secrets.yaml.example` — copy to `secrets.yaml` (gitignored) and fill in
  either a Slack webhook URL or SMTP details. Never commit the real file.
- `scripts/fire-test-alert.sh` — proves the notification pipeline works via
  a synthetic alert, independent of any real condition.
- `scripts/trigger-real-alert.sh` — proves the full real chain (app error →
  metric → rule fires → notification) by actually hammering `/crash`.

## Order of operations

```bash
cp secrets.yaml.example secrets.yaml   # fill in Slack webhook or SMTP
./scripts/install-alerting.sh
kubectl -n observability port-forward svc/prometheus-alertmanager 9093:80 &
./scripts/fire-test-alert.sh           # confirms delivery pipeline works
./scripts/trigger-real-alert.sh <node_public_ip>   # confirms the real chain
```

## Why Slack over PagerDuty/Opsgenie for this build

PagerDuty/Opsgenie are genuinely better tools for real on-call rotations
(escalation policies, acknowledgment tracking, phone/SMS). For a solo
free-tier learning project, a Slack webhook gives the same "I get notified
when something breaks" proof point without needing a paid account or an
on-call schedule that doesn't apply to a one-person project. If you want to
demonstrate PagerDuty specifically for portfolio purposes, Alertmanager
supports `pagerduty_configs` the same way it supports `slack_configs` — swap
the receiver block in `secrets.yaml` if you'd rather show that instead.
