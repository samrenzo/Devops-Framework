# Phase 10 — Networking, Ingress & Service Mesh

## What's here

- `decision-mesh-and-tls.md` — read first. Why no service mesh, and the
  self-signed-vs-Let's-Encrypt trade-off.
- `terraform/` — opens 80/443 on the existing k3s node Security Group
  (Phase 4), scope controlled by `public_demo` (default: your IP only).
- `ingress-nginx/` — the Ingress Controller, hostNetwork on the single node.
- `cert-manager/` — self-signed ClusterIssuer by default; a `.example` file
  for real Let's Encrypt if you want to make that trade-off deliberately.
- `ingress/` — the actual Ingress resource routing to the sample app, using
  nip.io for a free hostname without owning a domain.

## RAM reality check (same running theme)

cert-manager alone runs three deployments. Combined with ingress-nginx, this
is a meaningful RAM add on top of whatever else is running. If you've got
Vault/Kyverno/observability all still deployed from earlier phases, expect
to tear some down first — same guidance as every phase since 6.

## Order of operations

```bash
cd terraform
cp backend.hcl.example backend.hcl && cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config=backend.hcl && terraform apply   # public_demo=false by default

cd ../ingress-nginx/scripts && ./install-ingress-nginx.sh
cd ../../cert-manager/scripts && ./install-cert-manager.sh
cd ../../ingress && ./apply-ingress.sh <node_public_ip>

curl -k https://sample-app.<node_public_ip>.nip.io/healthz
```

## What replaces what

NodePort access (`http://<ip>:30080`, used since Phase 4) still works
alongside this — nothing forces you to remove it. The Ingress path
(`https://sample-app.<ip>.nip.io/`) is the one worth showing in a portfolio
demo: it's how real traffic reaches a real Kubernetes app.
