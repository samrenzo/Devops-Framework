# Glossary

Plain-English definitions for terms used across this repo's docs, in the
order roughly matching how phases introduce them.

**IDP (Internal Developer Platform)** — a self-service layer a company
builds so engineers don't have to hand-configure infrastructure, CI/CD,
security, and observability separately for every project. This entire repo
is one, built solo for one app.

**Free Tier** — AWS's allowance of certain resources at $0 for the first
12 months (and some services indefinitely), e.g. 750 hours/month of a
t3.micro/t2.micro EC2 instance, 5GB of S3, one CloudTrail trail.

**IAM (Identity and Access Management)** — AWS's system for who (users,
roles) can do what (actions) to which resources. "Least privilege" means
granting only the specific permissions something actually needs, nothing
broader.

**OIDC (OpenID Connect) federation** — a way for GitHub Actions to get
temporary AWS credentials by presenting a signed token, instead of storing
a permanent AWS access key as a GitHub secret. Used in Phase 5.

**IaC (Infrastructure as Code)** — defining infrastructure (servers,
networks) in version-controlled config files (Terraform, in this project)
instead of clicking through a console.

**Terraform state** — Terraform's record of what it last created, stored
remotely (S3 bucket) in this project so multiple sessions/machines share a
consistent view, with DynamoDB providing a lock so two `apply` runs can't
collide.

**VPC (Virtual Private Cloud)** — an isolated network within AWS. This
project's VPC has public subnets (internet-reachable) and private subnets
(not directly reachable), a standard security segmentation pattern.

**Security Group (SG)** — a virtual firewall attached to AWS resources,
controlling inbound/outbound traffic by port and source IP/CIDR.

**Multi-stage Docker build** — a Dockerfile with multiple `FROM` stages,
where the final image only contains what's copied from earlier "build"
stages — keeps the final image small and free of build tooling.

**ECR (Elastic Container Registry)** — AWS's private Docker image registry.
"Immutable tags" (used in this project) means a tag, once pushed, can never
be overwritten — forces every build to have a unique identifier.

**Trivy** — an open-source vulnerability scanner for container images and
filesystems, used here to block CI on fixable HIGH/CRITICAL findings.

**k3s** — a lightweight, CNCF-certified Kubernetes distribution designed
for resource-constrained environments (edge, IoT, or — in this project's
case — a free-tier single node).

**Kubernetes namespace** — a way to logically partition one cluster (e.g.
`dev`/`staging`/`prod` in this project), each with its own ResourceQuota.

**ResourceQuota** — a Kubernetes object capping total CPU/memory/pod count
a namespace can consume, preventing one workload from starving the node.

**Helm / Helm chart** — Kubernetes' package manager; a chart is a
templated bundle of Kubernetes manifests (Deployment, Service, etc.) with
configurable `values.yaml`.

**IMDS / IMDSv2 (Instance Metadata Service)** — how an EC2 instance fetches
its own IAM role's temporary credentials without any static key. IMDSv2
requires a session token (more secure than the older IMDSv1). The "hop
limit" setting controls whether a container/pod on the node can also reach
IMDS (needed for Velero and the ECR CronJob in this project).

**IRSA (IAM Roles for Service Accounts)** — an EKS-specific feature letting
individual Kubernetes pods assume their own IAM role. k3s has no equivalent
— this project uses the node's own IAM role plus a Kubernetes Secret
refreshed periodically instead.

**GitOps** — a deployment model where Git is the single source of truth for
what should be running; a controller (ArgoCD, here) continuously
reconciles the live cluster to match Git, rather than deployments being
triggered by imperative `kubectl`/`helm` commands.

**ArgoCD Application / sync / selfHeal** — an ArgoCD `Application` resource
declares what to deploy and from where; "sync" is the act of reconciling;
`selfHeal: true` means ArgoCD automatically reverts any manual change back
to what Git says.

**SAST (Static Application Security Testing)** — scanning source code
itself for insecure patterns, without running it. Bandit, for Python, in
this project.

**SCA (Software Composition Analysis)** — scanning a project's
*dependencies* for known vulnerabilities (CVEs). pip-audit, here.

**DAST (Dynamic Application Security Testing)** — testing a *running*
application's behavior for vulnerabilities, from the outside. OWASP ZAP
baseline scan, here.

**Policy-as-code** — defining security/compliance rules as code that's
automatically enforced (Kyverno, here), rather than a manual review
checklist.

**Admission controller / webhook** — a Kubernetes component that inspects
every new resource *before* it's persisted, able to reject or mutate it.
Kyverno and cert-manager both work this way.

**Vault (HashiCorp Vault)** — a secrets management system. "Dev mode" runs
it in-memory with no persistence — fine for learning, not for production.
Kubernetes auth method lets a pod authenticate using its ServiceAccount
identity instead of a static credential.

**Prometheus / scrape / PromQL** — Prometheus is a metrics system that
"scrapes" (pulls) metrics from targets on an interval; PromQL is its query
language (e.g. `rate(app_error_count[5m])`).

**Grafana** — a dashboard/visualization tool, commonly paired with
Prometheus (metrics) and Loki (logs) as data sources.

**Loki / Promtail** — Loki is a log aggregation system (like Prometheus,
but for logs); Promtail is the agent that ships logs from each node into it.

**Alertmanager** — receives firing alerts from Prometheus and handles
routing, grouping, and deduplication before sending notifications
(Slack/email/PagerDuty/etc.).

**Velero** — a Kubernetes backup/restore tool. "Resource-only" backup (used
here) captures Kubernetes objects (Deployments, ConfigMaps, etc.) but not
Persistent Volume data, which needs a separate CSI snapshot capability.

**Ingress / Ingress controller** — a Kubernetes API object describing how
external HTTP(S) traffic should be routed to internal Services; the
Ingress *controller* (ingress-nginx, here) is what actually implements that
routing.

**cert-manager / ClusterIssuer** — automates issuing and renewing TLS
certificates in Kubernetes. A `ClusterIssuer` defines *how* certs get
issued (self-signed CA, or a real ACME provider like Let's Encrypt).

**nip.io** — a free wildcard DNS service where any hostname like
`app.1.2.3.4.nip.io` automatically resolves to `1.2.3.4` — lets you use
real hostnames for Ingress without owning a domain.

**Service mesh** — infrastructure providing mTLS, traffic management, and
observability *between* services (Istio, Linkerd). Only valuable once you
have multiple services talking to each other — deliberately skipped here.

**CloudTrail** — AWS's audit log of API calls made in your account (who did
what, when).

**Cost Explorer / AWS Budgets** — Cost Explorer shows historical spend
by service; Budgets sends alerts when spend crosses a threshold you set.

**Backstage** — Spotify's open-source developer portal platform (service
catalog, docs, scaffolding). Heavy (Node.js + database) — this project uses
a much lighter static-page alternative instead.
