# 0002: Rename session handoff file to HANDOFF.md

- Status: Accepted
- Date: 2026-12-03

## Context
ADR 0001 named the session handoff file `AGENT.md`. That is one letter away from
`AGENTS.md`, a widely used convention for agent *instructions*. Agents and tools can
confuse the two, or treat the handoff notes as standing instructions.

## Decision
Rename `AGENT.md` to `HANDOFF.md`. This supersedes the filename in ADR 0001; the rest
of 0001 (one handoff file at the repo root, ADRs in `docs/adr/`) stands.

## Consequences
- Positive:
  - The file's purpose is clear from its name.
  - No collision with `AGENTS.md`-aware tooling.
- Negative:
  - Habits and any external references to `AGENT.md` must change.

## Alternatives Considered
- Keep `AGENT.md`: cheapest now, but the confusion grows as more tools read `AGENTS.md`.
- `NOTES.md` / `SESSION.md`: less specific about the file's role.

## References
- `docs/adr/0001-session-and-decision-records.md`
- `HANDOFF.md`
