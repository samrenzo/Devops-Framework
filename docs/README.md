# devops-platform — Documentation

This is the reference library for the project: what it is, how to run it,
how to change it, how to fix it when it breaks, and how to explain it to
someone else. Each phase folder also has its own `README.md` and often a
`decision-*.md` — those are the detailed, phase-specific docs. This library
is the cross-cutting view that ties them together.

## Reading order

**If you're setting this up for the first time:**
[01-purpose-and-philosophy](01-purpose-and-philosophy.md) →
[02-getting-started](02-getting-started.md) →
[03-architecture-reference](03-architecture-reference.md) →
[04-phase-reference](04-phase-reference.md) as you go phase by phase.

**If something is broken right now:**
Go straight to [07-troubleshooting](07-troubleshooting.md).

**If you want to add or change something:**
[05-how-to-extend](05-how-to-extend.md) or
[06-how-to-reduce-simplify](06-how-to-reduce-simplify.md).

**If you're prepping to explain this project to someone (interview, demo,
code review):**
[08-interview-prep](08-interview-prep.md), and skim every phase's
`decision-*.md` — those are your strongest talking points.

**If a term doesn't make sense:**
[09-glossary](09-glossary.md).

## The documents

| File | Answers |
|---|---|
| [01-purpose-and-philosophy.md](01-purpose-and-philosophy.md) | Why does this exist, what problem does it solve, what philosophy shaped every decision |
| [02-getting-started.md](02-getting-started.md) | What do I need before I start, what's the fastest path to a working demo |
| [03-architecture-reference.md](03-architecture-reference.md) | What talks to what, what ports/namespaces are used, how does a request flow through the system |
| [04-phase-reference.md](04-phase-reference.md) | Quick-reference cheat sheet: one row per phase — purpose, key commands, key files |
| [05-how-to-extend.md](05-how-to-extend.md) | How do I add a new service, a new environment, more capacity, or a tool that was deliberately skipped |
| [06-how-to-reduce-simplify.md](06-how-to-reduce-simplify.md) | What's the minimum viable subset, how do I safely remove a phase, how do I cut RAM further |
| [07-troubleshooting.md](07-troubleshooting.md) | Something's broken — symptom, likely cause, fix, organized by phase |
| [08-interview-prep.md](08-interview-prep.md) | How do I explain this crisply — elevator pitch, anticipated questions, numbers to have ready |
| [09-glossary.md](09-glossary.md) | What does this term/acronym actually mean |
