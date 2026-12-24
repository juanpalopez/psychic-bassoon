---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner on Claude's proposal
links: [#665, #666]
---
# Review with the newest models, and deep reviews at high effort

## Context
The owner asked which models and effort our reviews use. The run records of 2026-12-24 showed Haiku 5.5 (light) and Sonnet 5.6 (standard), both at medium, the session's level. No rule named an effort.

## Decision
Every tier uses the newest version of its model family. Deep reviews run at high effort; light and standard keep the session's level. The rule is in CLAUDE.md (Reviews, Tiers) and `docs/REVIEW-CHECKLIST.md`.

## Alternatives considered
- Name a version such as 5.6: it goes stale; the names `haiku`, `sonnet` and `opus` already took the newest one.
- High effort everywhere: light and standard found real problems at medium, and they are most of the reviews.

## Consequences
- The caller passes `effort: high` with `model: opus`; the agent's file cannot set it for one tier only.
- If a name ever gives an older version, the caller says so and names the newest one.
