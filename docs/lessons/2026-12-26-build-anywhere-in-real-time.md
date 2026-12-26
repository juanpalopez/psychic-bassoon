---
type: decision
date: 2026-12-26
status: accepted
decided-by: owner
links: ["#721", "#732"]
---
# In the open valley, build anywhere in real time and fight swarms

## Context
The owner played the first greybox: fixed building sites, time that stopped while choosing, about ten foes a night, tap to move. Walls lost more games than they won for a scripted player.

## Decision
- Buildings go up anywhere on open ground, "like StarCraft". Time never stops for building.
- The hero attacks a chosen foe until another order stops it, moves with W A S D too, is easy to unselect and shows its health.
- Nights bring swarms, foes near the hero turn on them, there are more kinds of buildings, and building is cheaper.
- After playing the second greybox (evening of 2026-12-26): towers, the hero and other units get their health back, and the hero attacks near foes without an order.

Claude's choices within that: walls are drawn cell by cell and upgraded in runs of eight, the Knight walks through them, they hurt what strikes them; a removed building pays half back; fallen foes leave Buttons; healing starts five seconds after the last blow and leaves out the castle and stakes; without an order the Knight keeps within five cells of where the last one ended.

## Alternatives considered
- Fixed sites as in Thronefall: dropped by the owner after playing.
- A pause while building as in They Are Billions: dropped by the owner.

## Consequences
- The numbers were tuned with a scripted player only, with about a hundred foes at once; the owner's play and the phone's frame rate decide.
