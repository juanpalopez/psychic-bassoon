---
type: decision
date: 2026-12-24
status: accepted
decided-by: owner
links: [#316, #630]
promote: skill
---
# Animate a unit in boxes before drawing or modelling it

## Context
The first Knight and the first Orc were modelled before they moved, and the faults showed late. The owner proposed: "we should do the grey box animation first so we discover issue with our potential design".

## Decision
The greybox motion comes right after the sheet, before the master pictures and the model, and the owner approves it. `create-asset` holds the order; `unit-design`, `unit-animate`, `unit-model` and `unit-in-game` hold the work.

## Evidence
The Knight's greybox showed two faults with no final art made: a blade that ran on from the forearm like a spike, and a guard pose with the elbow at shoulder height. The owner chose run C (sword forward and up) from three options and said this confirms the workflow.

## Consequences
- No unit has gone from an approved greybox to the game yet: correct the skills when the Knight does.
- The limits for wrist, twist and blade angle in `unit-animate` are ours, from one unit.
