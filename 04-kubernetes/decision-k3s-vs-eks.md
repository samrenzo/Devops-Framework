# Kubernetes: k3s vs EKS — decision for this project

## The constraint

EKS control plane costs **~$0.10/hr (~$73/mo)** regardless of node size or usage.
It is never free-tier eligible. For a $0-budget project, that's a hard no for
continuous use.

## The options

| Option | Cost | What it teaches | Trade-off |
|---|---|---|---|
| **EKS** | ~$73/mo control plane + node costs | Managed control plane, IRSA, AWS-native integrations (ALB ingress controller, EBS CSI) | Breaks free-tier budget if left running |
| **k3s on EC2** | $0 (t3.micro, 750 free hrs/mo) | Real kubelet/etcd/API server internals, what EKS abstracts away | You run the control plane yourself; no IRSA, no managed upgrades |
| **kind/minikube (local)** | $0, no EC2 hours used | Kubernetes API basics | Not internet-reachable, harder to demo to others, no real cloud networking |

## Decision: k3s on a single free-tier EC2 instance

- **Node:** `t3.micro` (1 vCPU, 1GB RAM) in the public subnet from Phase 2's VPC.
  k3s is specifically designed to run in resource-constrained environments
  (it strips out in-tree cloud provider code, uses SQLite instead of etcd by
  default) — this is exactly the use case it was built for.
- **Public subnet, not private:** avoids needing a NAT instance running 24/7
  just to reach the internet for image pulls. Security Group still locks SSH
  and the Kubernetes API (6443) down to your IP only — "public subnet" here
  means "has an internet route," not "open to the world."
- **No IRSA:** IRSA (IAM Roles for Service Accounts) is an EKS-specific
  feature tied to its OIDC provider. On k3s we don't get it, so pulling from
  ECR uses a Kubernetes `docker-registry` Secret instead — refreshed via a
  script, since ECR auth tokens expire every 12 hours. This is a real
  limitation worth naming out loud if this comes up in an interview: "k3s
  gave me the free-tier path, but the trade-off was manual ECR credential
  refresh instead of IRSA."

## What would change for a real production system

If this were an actual production workload (not free-tier constrained), EKS
would be the default recommendation for most teams: managed control plane
upgrades, IRSA, deep integration with ALB/NLB, EBS/EFS CSI drivers, and AWS
support SLAs. k3s (or full kubeadm) makes more sense for edge deployments,
IoT, or genuinely wanting full control — not usually for a mainstream cloud
production workload. We're choosing it here purely for the learning depth and
the budget constraint, and the doc is honest about that trade-off.
