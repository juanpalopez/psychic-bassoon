## The numbers of the foe skills that wind up (`FoeSkills`), by skill id. Empty until a foe uses
## one; each row has, in seconds: `rest` (between acts) and `first_rest`; `wait_min`, `wait_max`,
## `first_wait_min` and `first_wait_max` (the random wait once it has a reason); `windup` and
## `recover`; and `hero_hold_cancels` (whether the hero's hold stops the wind-up).
extends RefCounted

const DEFS := {}
