# Vault integration — design decisions & honest limitations

## Agent Injector vs. initContainer

The "standard" production pattern is the **Vault Agent Injector** — a mutating
admission webhook that auto-injects a sidecar into any annotated pod, which
continuously renews secrets and writes them to a shared volume.

We use a lighter **initContainer** pattern instead: one container that runs
once at pod startup, authenticates via the pod's ServiceAccount JWT, fetches
the secret, writes it to an `emptyDir`, then exits before the app container
starts.

**Why:** the Injector webhook + a persistent sidecar per pod costs real,
ongoing RAM on every pod — something a single t3.micro sharing memory with
k3s, ArgoCD, and the app itself doesn't have to spare. The initContainer
approach costs memory only briefly, during pod startup, then frees it.

**What we give up:** the Injector's automatic secret *renewal* — if the
underlying secret rotates in Vault, a long-running pod won't pick up the
change until it restarts. For a portfolio/learning build this is an
acceptable, clearly-stated trade-off. In a real production system with more
RAM headroom, the Injector is usually the better default.

## Current integration boundary (be honest about this)

The initContainer fetches the secret and writes it to
`/vault-secrets/config.json` inside the pod — this proves the Kubernetes-auth
mechanism end-to-end (ServiceAccount → Vault role → policy → scoped secret
read). **The Flask app itself does not yet read or use this file.** Wiring
`app.py` to actually load its config from `/vault-secrets/config.json` is a
deliberate extension point left for later, not an oversight — the goal of
this phase is demonstrating the secrets-delivery mechanism, which is the part
that's genuinely hard to get right (auth, scoping, least privilege).

## Verifying the mechanism works, independent of the app

```bash
kubectl -n dev exec -it <pod-name> -c sample-app -- cat /vault-secrets/config.json
```

If that prints the demo secret JSON, the entire chain worked: the pod
authenticated as itself (no static credentials anywhere), Vault checked its
ServiceAccount + namespace against the bound role, and handed back exactly
the one secret path the policy allows — nothing else in Vault.
