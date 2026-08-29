# Developer Portal: Backstage vs. lightweight static portal

## Why not Backstage

Backstage is the real, widely-adopted answer for "single pane of glass" -
service catalog, docs, scaffolding, plugin ecosystem. It's also a Node.js
backend + a database (PostgreSQL in any real deployment) + a frontend build,
realistically wanting 1.5-2GB+ RAM on top of everything else already running
on this one t3.micro. That's the whole node, twice over.

## What we build instead

A single static HTML page (no build step, no backend, no database) served by
a minimal nginx container (~20Mi RAM) via the Ingress controller from Phase
10. It does what Backstage's core value proposition actually is for a
one-service project: **one URL that links to everything**, plus a live
health indicator for the one real service in the catalog.

## What we give up

Backstage's real strengths - a plugin ecosystem, software templates/
scaffolding, a proper multi-team service catalog backed by a database, RBAC
- don't apply to a single-service, single-developer project anyway. If this
platform grew to house multiple teams' services, Backstage would become the
right answer, and this static portal would be the thing to replace. Naming
that threshold is more valuable here than installing Backstage just to
demonstrate familiarity with the name.
