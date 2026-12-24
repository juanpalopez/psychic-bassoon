---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner
links: [#316, #667]
---
# Review light at low and deep at high effort, on the newest models

## Context
Light reviews ran on Haiku 5.5 and standard ones on Sonnet 5.6, both at medium, the session's level. The owner asked for the newest versions, high effort for deep reviews, and proposed Sonnet at low effort for small changes.

## Decision
Light: Sonnet, low effort. Standard: Sonnet, the session's level. Deep: Opus, high effort. Always the newest version of the model. The rule is in CLAUDE.md (Reviews, Tiers) and `docs/REVIEW-CHECKLIST.md`.

## Alternatives considered
One trial, on the same commit of #666 (30 lines):
- Haiku, medium: 66 s, 56,000 tokens, one of the two test gaps.
- `/code-review low` on Opus: 13 s, 81,000 tokens, no findings.
- Sonnet, low: 52 s, 51,000 tokens, both test gaps and three more minors. No reviewer found a code bug.

## Consequences
- Tokens are not price: Sonnet costs more a token than Haiku, so a light review may cost more now; the price was not measured.
- One small PR is thin evidence: go back to Haiku if light reviews turn noisy or dear.
