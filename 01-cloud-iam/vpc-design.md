# VPC Design — devops-platform

This is a **plan**, not yet infrastructure. Phase 2 (Terraform) will codify this.
Designing it now, on paper, is deliberate — you should be able to explain *why*
before you write `resource "aws_vpc"`.

## Why not use the AWS default VPC?

The default VPC in every region is flat (all subnets public, no real segmentation).
It's fine for a 5-minute test, but it teaches you nothing about how production
networks are actually segmented — so we build our own.

## CIDR plan

| Item | CIDR | Notes |
|---|---|---|
| VPC | `10.20.0.0/16` | ~65k addresses, room for growth across phases |
| Public subnet A (AZ-a) | `10.20.0.0/24` | Bastion/NAT/Ingress LB live here |
| Public subnet B (AZ-b) | `10.20.1.0/24` | Second AZ, for anything needing HA later |
| Private subnet A (AZ-a) | `10.20.10.0/24` | App/EC2/EKS worker nodes |
| Private subnet B (AZ-b) | `10.20.11.0/24` | Second AZ |
| Data subnet (optional, later) | `10.20.20.0/24` | RDS/stateful services, isolated further |

Two AZs, not three — keeps it simple and free-tier-friendly while still teaching
the HA pattern. Public/private split is the single most important habit: **nothing
that doesn't need a public IP should have one.**

## Free-tier cost trap: NAT Gateway

A NAT Gateway is **not free** (~$0.045/hr + data processing, roughly $32+/mo if
left running). Since private-subnet resources need outbound internet (package
updates, pulling container images) but shouldn't be reachable *from* the internet,
the usual answer is a NAT Gateway — but that breaks the free-tier constraint if
left running continuously.

**Decision for this project:** we will NOT run a NAT Gateway persistently.
Options Phase 2 will implement instead:
1. **NAT instance** (a t2/t3.micro running as NAT) — free-tier eligible, more
   manual, but teaches the underlying mechanism NAT Gateway abstracts away.
2. **No NAT at all for early phases** — private-subnet EC2 instances get outbound
   access via a temporary public IP during setup, then we lock it down; OR we
   simply keep early-phase workloads in the public subnet with a tight Security
   Group until Kubernetes (Phase 4) makes this moot.
3. **Spin NAT Gateway up only during active work sessions, destroy after** — via
   the teardown script — if we want the "real" NAT Gateway experience for the
   portfolio demo specifically.

We'll pick per-phase based on what that phase is teaching. Default: option 1 or 2.

## Security Group strategy (preview, real rules land in Phase 2/3)

- Deny-by-default (AWS default anyway) — every SG starts closed.
- SSH (22) restricted to **your current IP only**, never `0.0.0.0/0`.
- Inter-tier rules reference *other security groups*, not CIDR ranges, so the
  network can be redesigned later without rewriting every rule.

## What Phase 2 will produce from this doc

- `02-iac/terraform/vpc/` module: VPC, subnets, route tables, IGW, optional NAT
  instance, and the SGs described above — all parameterized so `terraform.tfvars`
  controls environment-specific values (dev only, for now).
