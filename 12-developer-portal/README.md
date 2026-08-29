# Phase 12 — Developer Portal

## What's here

- `decision-backstage-vs-lightweight.md` — why not Backstage (RAM budget,
  same pattern as every other "skip the heavy tool" decision in this build).
- `portal/index.html` — the entire portal. One static file, no build step,
  no backend, no database. Service catalog, tool links, runbooks, decision
  records, and a live (best-effort) reachability check on the sample app.
- `k8s/` — deployment/service/ingress serving it via nginx:alpine (~20Mi RAM).
- `scripts/deploy-portal.sh` — substitutes your node IP and repo URL into the
  HTML at deploy time, since those are environment-specific and shouldn't be
  hardcoded into a committed file.

## Deploy

```bash
./scripts/deploy-portal.sh <node_public_ip> https://github.com/<you>/devops-platform
```

Open `https://portal.<node_public_ip>.nip.io` — same self-signed-cert warning
as the sample app's Ingress from Phase 10, same reason.

## This is the capstone, not a new capability

Every link on this page points at something a previous phase already built.
That's deliberate — the portal's entire job is being the one URL you'd hand
someone in an interview and say "click around," rather than asking them to
read twelve READMEs in order.
