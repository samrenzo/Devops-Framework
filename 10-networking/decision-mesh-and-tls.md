# Networking decisions: Ingress yes, service mesh no, self-signed TLS by default

## Service mesh (Istio/Linkerd): skipped

A service mesh's core value — mTLS *between services*, traffic splitting
across *service versions*, cross-service observability — only pays for
itself when you have multiple services talking to each other. This project
has **one** app. There's nothing to mesh.

Istio's control plane alone typically wants 500Mi-1GB+; even Linkerd, the
lighter option, adds a per-pod sidecar proxy (~10-20Mi each, small
individually, but another moving part) plus its own control plane pods. On
a 1GB node already stretched thin (see Phase 6/7/9 RAM notes), this is
Kubecost's story all over again: a real, well-built tool that doesn't match
this project's shape. If this platform grew to 3+ interacting services, a
mesh would become a legitimate conversation — naming that threshold clearly
is more useful than installing a mesh just to say it's there.

## Ingress Controller (NGINX): yes

Unlike a mesh, an Ingress controller earns its keep with exactly one
backend service — it's simply *how HTTP traffic properly enters the
cluster*, replacing the NodePort workaround used since Phase 4. Trimmed to a
single replica, resource-limited, this is a light enough addition to justify
including even under our RAM constraints.

## TLS: self-signed by default, real Let's Encrypt is possible but opens the SG

Real ACME (Let's Encrypt) certificates require the CA to reach port 80 on
your node **from the public internet** to complete the HTTP-01 challenge.
Every earlier phase (Phase 2's VPC design, Phase 4's k3s Security Group) has
deliberately restricted inbound access to *your IP only* — that's a real
security posture, not an oversight, and opening 80/443 to `0.0.0.0/0`
reverses it.

**Default in this phase:** cert-manager is installed with a **self-signed
ClusterIssuer**. This proves the entire cert-manager mechanism (Issuer →
Certificate → Secret → Ingress TLS) end-to-end, browsers will show a
"not trusted" warning, and the Security Group stays locked to your IP.

**If you want a real, browser-trusted cert for a live demo:** you need (a) a
domain you control pointed at the node's IP, and (b) to temporarily widen
the Security Group to `0.0.0.0/0` on 80/443 — this phase's Terraform makes
that a single variable flip (`public_demo = true`), not a manual console
change, specifically so you can turn it on for a demo and back off
afterward deliberately, rather than leaving it open by accident.
