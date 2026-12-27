# Kingdom of the Fold — Expanded Unit Roster

**Design proposal v1.0 · 20 October 2026**

This is the detailed roster companion to [`docs/GDD.md`](GDD.md). It expands the five established tower families, two established heroes and five established enemy archetypes into a larger roster while preserving the newer **Hand-Folded Fantasy** art direction in [`docs/art/STYLE.md`](art/STYLE.md).

## Status labels

- **Established/current:** present in the GDD or current Godot content. Numbers labelled current are from `godot/content/`.
- **GDD-defined / implementation pending:** specified in design, but not necessarily implemented in the running game.
- **Proposed:** new design content. Draft numbers are untested starting points and are not production balance values.

## Roster at a glance

| Category | Count | Status |
|---|---:|---|
| Tower families | 8 | 5 established; 3 proposed |
| Tier-IV specialisations | 16 | 10 established in the GDD; 6 proposed |
| Heroes | 4 | Knight, Camp Cook and Lantern Scribe approved; Foldrunner proposed |
| Enemy archetypes | 12 | 5 established; 7 proposed |
| Bosses | 3 | Cardboard Golem established; The Binder and Inkheart Colossus proposed |
| Global craft spells | 3 | GDD-defined; keep distinct from tower/hero actives |

## Visual roster reference

![Generated Kingdom of the Fold roster overview](art/roster/roster-generated-reference.jpg)

[Open the editable roster schematic](art/roster/roster-overview.svg).

This sheet is a visual index of the eight tower families, four hero options, and twelve enemy archetypes. It is an orientation aid, not a source of balance values; the tables below are authoritative for names, status, mechanics and draft numbers.

## Visual identity rules

1. **Squarish, not voxel:** chunky bevelled card masses, broad planes and slightly imperfect shapes; no perfect stacked cubes.
2. **Painterly, not flat:** warm sunlit planes, cool shadow colour, broad gradients and contact shading; no toon bands or black cartoon outlines.
3. **Paper, not plastic:** matte cardstock, kraft, layered edges, fold lines, glued tabs and selective corrugation. Gloss is reserved for water, magic and wet Blot ink.
4. **Readable at gameplay distance:** silhouette, movement profile, colour family and one signature prop must communicate the role.
5. **Faction distinction:** allied structures use kraft/cream/wood with restrained kingdom-blue and gold details. Corrupted foes use torn/offset layers, umber and moss tones plus controlled purple stains. Purple does not cover every enemy; friendly magic is cyan.

Render sheets with the same elevated three-quarter camera, warm amber key light from upper-left, cool pale-blue fill, strong soft contact shadows, mild distance haze and restrained depth-of-field. Keep the route, tower sockets, bridge holds, and feet of units unobscured.

## Towers

### T1 — Spool Guard (established/current)

**Role:** rapid physical single-target damage; anti-air; reliable early tower.

**Model identity:** a large wooden thread spool with red or cream thread winding, a cream label, a four-hole button turntable, a toothpick/lolly-stick ballista, paper-strip darts and a small kingdom-blue pennant. Its weapon turns to aim. It must read as a spool at thumbnail size and remain a horizontal silhouette distinct from the vertical Prism Spire.

**Current simulation values (levels I / II / III):** cost 50 / 60 / 110 Buttons; damage 12 / 20 / 33 per shot; range 2.3 / 2.6 / 3.0 cells; rate 3.0 / 3.6 / 4.5 shots/sec; anti-air enabled.

- **Tier IV A — Crossbow Ballista:** active **Heavy Skewer** fires a heavy bolt through up to five aligned foes and applies bleed; passive **Armour Piercing** ignores 40% of armour. Visual: thicker laminated stock, larger bow limbs, prominent cream bolt.
- **Tier IV B — Paper-Plane Aviary:** active **Squadron Launch** dispatches three folded planes that patrol and drop bombs/darts; passive **High Recon** increases the range of nearby towers by 20%. Visual: nest-like paper roost and three distinct plane silhouettes.

**Animation:** subtle spool wobble; short stepped weapon recoil; dart snap; a visible paper-dart reload.

### T2 — Thimble Mortar (established/current)

**Role:** slow-firing ground splash damage against clustered foes.

**Model identity:** a squat dull-grey sewing thimble nested in a thick kraft-cardboard cradle, oversized short barrel, folded retaining straps and tiny blue pennant. Its broad horizontal mass contrasts with the Spool Guard.

**Current simulation values (levels I / II / III):** cost 90 / 90 / 160; damage 19 / 34 / 58 per shot; range 2.8 / 3.1 / 3.5 cells; rate 0.7 / 0.8 / 0.95 shots/sec; splash radius 0.95 / 1.15 / 1.35 cells; ground-only.

- **Tier IV A — Glitter Cannon:** active **Confetti Burst** deals area damage and blinds melee attackers; passive **Shrapnel Spread** increases splash radius by 35%. Visual: broader shell hopper and restrained gold paper confetti.
- **Tier IV B — Sticky Glue Mortar:** active **PVA Deluge** creates a glue field that slows foes by 70% for six seconds; passive **Lingering Residue** leaves slowing pools for four seconds after impacts. Visual: cream glue globules and a folded-paper splash skirt; avoid glossy plastic-like glue.

**Animation:** barrel dips on reload, rises before firing, then recoils; shell arc and impact remain readable.

### T3 — Prism Spire (established/current)

**Role:** sustained magical beam damage; anti-air; answer to armour.

**Model identity:** tall narrow rolled-paper tower, stepped cardstock rings, single faceted cyan glass-marble prism at the crown. The prism is allowed a restrained magical gloss; all other surfaces stay matte.

**Current simulation values (levels I / II / III):** cost 100 / 90 / 160; damage 34 / 68 / 132 per second; range 2.3 / 2.6 / 2.9 cells; continuous beam; anti-air enabled.

- **Tier IV A — Cryo-Origami Spire:** active **Flash Freeze** freezes eligible foes in range for three seconds; passive **Frostbite** makes slowed/frozen foes take +20% physical damage. Visual: folded blue-white crystal petals and frost-edged paper.
- **Tier IV B — Blot Singularity:** active **Ink Vortex** pulls eligible light ground foes towards a target point; passive **Corrosive Light** strips armour by 2% per second up to 50%. Visual: crooked violet facets and a contained ink eddy. Purple corruption remains localised.

**Animation:** crown turns in stepped increments; cyan energy gathers before the beam; ground glow stays localised.

### T4 — Guard Tent (established/current)

**Role:** deploys two melee guards to hold eligible ground foes and buy firing time.

**Model identity:** folded cream/red A-frame paper tent with ridge crease, door flap, thread guy-lines, sewing-pin pegs, shield and toothpick spear by the entrance, and blue pennant.

**Current simulation values (levels I / II / III):** cost 55 / 65 / 110; two guards; guard HP 120 / 200 / 320; armour 0 / 2 / 4; damage 16 / 28 / 48 per blow; 1 s attack interval; respawn 6 / 5 / 4 s; out-of-combat regeneration 1 / 1.5 / 2 HP/s. Heavy bosses are not blockable.

- **Tier IV A — Cardboard Knights:** active **Shield Wall** increases guard armour for a limited time; passive **Corrugated Plating** reflects 15% of received melee damage as true damage. Visual: broad corrugated shields, squared helmets, layered blue tabards.
- **Tier IV B — Scissor Rogues:** active **Precision Snipe** sends a guard to hit a priority target for high damage; passive **Paper Cuts** applies a 10% slow per hit, stacking up to three times. Visual: narrow asymmetric hoods and paired folded blades.

**Animation:** tent door flips open as guards emerge with short stop-motion steps. Guards must look like paper puppets, not plastic soldiers.

### T5 — Kitchen Mess Tent (established/current)

**Role:** support aura for Guard Tent defenders.

**Model identity:** squat, broad cream/kraft pavilion with folded roof, blue cloth banner, pot-and-ladle crest, amber lantern and ration bundles. It must read wider and more welcoming than the Guard Tent.

**Current simulation values (levels I / II / III):** cost 100 / 100 / 160; aura radius 3.0 / 3.3 / 3.6 cells; guard attack-speed bonus +12% / +18% / +25%; guard regeneration +2 / +3 / +4 HP/s.

- **Tier IV A — Iron Rations:** active **Fortified Feast** shields friendly troops nearby; passive **Hardtack Toughness** increases nearby guards' maximum HP by 30%. Visual: thick ration bundles and shield pennants.
- **Tier IV B — Gourmet Frenzy:** active **Boiling Broth Splash** burns and slows enemies in an area; passive **Sugar Rush** increases movement and attack speed of nearby hero and guards by 25%. Visual: warm orange broth arc and lively banners.

These specialisations are GDD-defined; verify their registration in `godot/content/specs.gd` before implementation.

### T6 — Quillwatch Beacon (proposed)

**Role:** target-marking support; helps all towers focus dangerous enemies. Less raw damage than the Spool Guard.

**Model identity:** tall folded-card mast, quill-like pointer, cyan kite lens, stepped kraft base, narrow blue signal pennant and optional folded falcon finial. Its vertical needle-and-kite silhouette must not resemble the Spool Guard's horizontal ballista.

**Draft tuning (levels I / II / III):** cost 75 / 85 / 125; damage 5 / 7 / 10; range 3.4 / 3.8 / 4.2 cells; rate 0.8 / 1.0 / 1.1 shots/sec; ground-only. Hits mark the target for two seconds; other towers deal +8% / +12% / +16% damage to marked foes. Marks do not stack; strongest applies.

- **Tier IV A — Falcon's Eye:** active **Call the Shot** marks up to four nearby foes for five seconds; passive strengthens the mark bonus. Visual: an angular paper falcon finial.
- **Tier IV B — Paper Squadron:** every fifth hit launches two tiny paper birds at the marked target; passive increases mark duration. Visual: two origami birds perched on the mast.

**Synergy:** Prism Spire against armoured priority targets; Spool Guard against a fast elite; Guard Tent holds a marked foe in tower range.

### T7 — Briar Loom (proposed)

**Role:** controlled route snare and timing setup; low direct damage.

**Model identity:** low forked timber-and-card frame anchored to the terrain, green folded leaves and cream/brown tensioned cords forming a clear X. Avoid tangles of hair-thin string and realistic vines.

**Draft tuning (levels I / II / III):** cost 80 / 90 / 135; control reach 2.2 / 2.4 / 2.7 cells; activation interval 7.0 / 5.5 / 4.5 s; no direct damage. Ground foes are slowed by 22% / 30% / 35% for 1.6 s. Small foes may be briefly snagged; heavy foes and bosses are slowed only. Strongest slow wins and refreshes duration; slows must not stack indefinitely.

- **Tier IV A — Knotwarden's Snare:** active **Grand Knot** briefly roots non-heavy foes in a small area; passive adds a short snag to light enemies. Visual: thicker crossing cords and a knot motif.
- **Tier IV B — Thorn-Thread Weave:** active **Snarlburst** splays folded thorns and reapplies a short slow; passive adds a small paper-cut damage-over-time effect to snared foes. Visual: angular leaf/thorn folds.

**Synergy:** Thimble Mortar against grouped foes, Prism Spire against controlled targets, Guard Tent on a bridge. It should be weaker in open ground.

### T8 — Button Press (proposed)

**Role:** capped economic utility, trading immediate damage for delayed income.

**Model identity:** compact fantasy mint-house/press with two stacked wood/card plates, round stamp head, button-token tray and a small blue-and-gold guild pennant. Not a modern office machine or craft-desk prop.

**Draft tuning (levels I / II / III):** cost 110 / 110 / 150; radius 2.4 / 2.7 / 3.0 cells; +1 / +2 / +2 Buttons per eligible kill; per-wave caps 8 / 12 / 16. Only eligible non-summoned enemies count. Never pays on summoned adds or a kill already credited to another Press.

- **Tier IV A — Bounty Press:** active **Close the Books** triggers a limited payout after a wave condition; passive increases the cap and grants a modest elite-kill bonus. Visual: second stamping plate and ledger banner.
- **Tier IV B — Royal Seal:** active **War Writ** grants nearby towers +18% fire rate for five seconds; passive reduces adjacent tower upgrade costs by 10%. Visual: prominent blue-and-gold seal plate.

**Balance constraint:** several waves should be needed to repay the cost. It must not be a mandatory opening purchase or create recursive income.

### Tower role matrix

| Tower | Single target | Splash | Anti-air | Block | Control | Support | Economy |
|---|---:|---:|---:|---:|---:|---:|---:|
| Spool Guard | Strong | — | Yes | — | — | — | — |
| Thimble Mortar | — | Strong | No | — | Branch | — | — |
| Prism Spire | Strong magic | — | Yes | — | Freeze/pull | Debuff | — |
| Guard Tent | Melee | Limited | No | Yes | Branch | — | — |
| Kitchen Mess Tent | — | — | — | — | Branch | Guard aura | — |
| Quillwatch Beacon | Low | — | No | — | Mark | Focus-fire amp | — |
| Briar Loom | — | — | No | — | Strong | — | — |
| Button Press | — | — | No | — | — | Tower buffs | Capped income |

## Heroes

The initial release should allow one directly commanded hero at a time. Additional heroes are selectable/unlockable, not independently commanded by the player simultaneously.

### H1 — Knight of Cardboard (established in GDD)

**Role:** frontline, mobile blocker, emergency crowd clear.  
**Visual:** broad squarish head/torso; layered blue cardstock armour; cream tabs; kite shield with gold fold mark; short folded sword. Matte paper armour, not metal plate.

- **Passive — Rally Cry:** friendly units within 3 cells gain +15% attack speed and +10% HP regeneration.
- **Active — Blade Whirl:** area physical damage to adjacent ground foes; GDD cooldown 15 s.
- **Recovery (every hero, owner 2026-12-27, #764):** 3 s after the last blow that cost health, 2% of full health a second, or 8% within 4 cells of the Heartstone; never while fallen. Proposed numbers, not tuned.
- **Strength:** stabilises a breach, protects guards and clears light groups.
- **Weakness:** limited reach; must move to the threat; cannot answer distant flyers alone.

### H2 — Camp Cook (established in GDD; not in the game yet)

**Role:** support; controls a stretch of road and keeps guards standing.  
**Visual:** folded recipe-paper apron/cape, tied ration satchel, oversized matte ladle, cream/kraft/ochre and small blue details; wider silhouette than the Knight, no large shield.

The attack and the passive are the owner's decision of 2026-12-23 (`docs/lessons/2026-12-23-camp-cook-feeds-towers.md`), and so is the active's idea, a big stew throw on a long cooldown that damages and slows foes, of 2026-12-26 (`docs/lessons/2026-12-26-camp-cook-stew-throw.md`). The active's details below (three pools, target, refusal, cancel) are Claude's proposal, and all numbers are untested starting points.

- **Body:** 380 HP; armour 2; speed 1.5 cells/s; respawn 15 s.
- **Attack — ladle backhand:** 30 damage every 1.2 s to the held foe, 15 to other ground foes within 0.8 cells.
- **Passive — Rations and Morale:** guards within 2 cells heal 2% of their maximum HP a second, also while fighting.
- **Active — Boiling Stew Splash:** the Cook throws the ladle's stew at the road, at most 2.5 cells away; 20 s cooldown. It lands as three pools in a row along the road, not as one circle.
  - **Landing:** 40 damage to each ground foe in a pool, once per foe.
  - **Pools:** they stay 4 s. A foe in a pool takes 10 damage a second and is 30% slower. Overlapping pools do not add up, and the slow does not add to another slow (the strongest wins). Flyers are not hit.
  - **Target:** the pools centre on the ground foe in range that is furthest along its route. With no ground foe in range the throw is refused and no cooldown is spent.
  - **Cancel:** the Cook stops for the throw. Walking away before the release cancels it and spends no cooldown.
  - **Not set yet:** the damage type, the size and spacing of the pools, and the time to the release.
- **Strength:** holds a stretch of road, hits a group at once and helps a chokepoint hold.
- **Weakness:** about half the Knight's damage against a single foe, nothing against flyers, and one throw every 20 s.
- **Design distinction:** do not merge the Camp Cook with the Kitchen Mess Tent; reuse motifs, not silhouette or function. The throw is close to the Tent's Boiling Broth Splash: it covers a stretch of road, and the player aims it by where the Cook stands.

### H3 — Foldrunner (proposed)

**Role:** fast mobile hunter and responder.  
**Visual:** agile but still squarish paper scout, asymmetric moss-green folded hood/cloak, light kraft armour, twin broad paper blades and one kingdom-blue trail ribbon.

- **Passive — Roadwise:** moves faster along the route and reduces selected ground-control penalties.
- **Active — Severing Dash:** dashes toward a target and cuts foes along the line.
- **Strength:** intercepts fast threats and reaches support enemies.
- **Weakness:** fragile, limited boss damage without tower support.
- **Unlock:** later progression, after hero movement and collision are stable.

### H4 — Lantern Scribe (approved; not in the game yet)

**Role:** wizard who attacks from afar, hits flyers and answers the Ink Shaman.  
**Visual:** a big cream paper scroll carried crosswise on the back, a flat navy cap, a short navy coat with blue and gold trim, visible boots, and a straight staff with a large square cyan lantern. No hood, long robe, beard or pointed hat, and no violet.

The kit is the owner's decision of 2026-12-23 (`docs/lessons/2026-12-23-lantern-scribe-wizard.md`); its numbers are untested starting points.

- **Body:** 180 HP; armour 0; speed 1.5 cells/s; respawn 15 s.
- **Attack — magic bolt:** 28 damage every 1 s; range 2.5 cells; hits flyers. The Scribe holds no foe.
- **Passive — Clear Script:** the Ink Shaman's heal and speed (its aura today, its Ink Smoke once built) do not work on foes within 2 cells.
- **Active — Lantern Flare:** 50 magic damage within 2 cells, and flyers there are pinned for 3 s; 18 s cooldown. Bosses are not pinned.
- **Strength:** the only hero that reaches Razor Moths and breaks up Shaman formations.
- **Weakness:** fragile, and cannot stop a foe that breaks through.
- **Overlap to avoid:** the Prism Spire's beam, the Quillwatch's marks, the Eraser's stripping and the Glue Trap's slow.
- **Unlock:** built after the Camp Cook has been played.

## Enemies

### Established enemies and current simulation baselines

Values below are from `godot/content/foes.gd`; they are not new tuning proposals.

| Enemy | Role | HP | Speed cells/s | Armour | Reward | Leak | Behaviour |
|---|---|---:|---:|---:|---:|---:|---|
| Scrap Goblin | Swarm | 20 | 1.60 | 0 | 4 | 1 | Fast and fragile; blockable; weak to splash |
| Corrugated Orc | Armoured bruiser | 100 | 0.75 | 6 | 13 | 2 | Slow and durable; blockable |
| Ink Shaman | Support | 60 | 0.90 | 0 | 10 | 1 | 1.6-cell aura; heals 4% max HP/s and adds 25% speed; auras do not stack |
| Razor Moth | Flyer | 35 | 1.10 | 0 | 7 | 1 | Flies directly toward objective; only anti-air towers can hit it |
| Cardboard Golem | Boss | 850 | 0.50 | 6 | 110 | 6 | Heavy, un-blockable; spawns four Scrap Goblins on defeat |

### Approved foe changes (not in the game yet)

The Corrugated Orc's speed 0.75 and the Cardboard Golem's speed 0.50 are in the game (#683) and in the table above. The Orc has 100 HP, the approved fallback: at the approved 110 HP one build of the bot won only 2 games of 16.

The owner's decision of 2026-12-25 (`docs/lessons/2026-12-25-foe-roster.md`). The table above is what the game does today. All new numbers are starting values, to be tuned with headless runs; those marked *guess* have not been tried in any run. Distances are in map cells, centre to centre. Rewards do not change (from the approved proposal).

| Foe | Today | Approved |
|---|---|---|
| Cardboard Golem | no skill | Ink Slam |
| Ink Shaman | 60 HP, constant aura | 120 HP, Ink Smoke (no aura) |
| Razor Moth | flies into the Heartstone | hovers, then cuts |

- **Ink Smoke:** thrown up to 3 cells at the spot that covers most foes, at least 2. Radius 1.3, lasts 4 s. Foes in it heal 5% of max HP a second and walk 25% faster. Guards and heroes in it lose 8 health a second (*guess*), growing like foe blows, and never lose the last point. The Cardboard Golem, Razor Moths and Ink Shamans neither heal nor speed up in it (a hurt Shaman still counts as a reason to throw). Smokes do not add up.
- **When it throws:** the Shaman rests 7 s after a throw (1.5 s when new). It then needs a reason: it, or a foe within 3 cells, is hurt, and a valid spot exists. It waits a random 0.5 to 3 s (0.3 to 1.2 s the first time), stops, winds up for 1 s and throws; the bottle flies for 0.5 s. The spot is fixed when the wind-up starts. Death, a freeze or a hero's hold stops the wind-up.
- **Limits:** one wind-up at a time on the board, 3 s between throws, two smokes at most. Each Shaman has its own seeded random stream.
- **Heart cut:** the Razor Moth hovers 1 cell from the Heartstone's middle for 2.5 s, then cuts 1 health and is gone. Its flight is unchanged. Towers can shoot it while it hovers. Only Flash Freeze holds it today, and Lantern Flare will too once the wizard exists; guards, heroes and glue do not.
- **Ink Slam** (Golem; all *guess*): every 14 s, with a 1.5 s wind-up and 0.5 s to recover. Heroes within 2 cells are slowed by 30% for 3 s; guards are not. The nearest shooting tower within 3.5 cells is blotted for 4 s, or until a tap.
- **Control cap, for every foe** (from the approved proposal): one blotted tower at a time, which is then safe for 10 s. A slowed hero is then safe for 6 s. Slows never add up. Shamans, Moths and captains neither blot nor slow.
- **Wind-ups, for every foe skill** (Claude's design, Opus, not yet seen by the owner; `docs/lessons/2026-12-26-foe-wind-up-rules.md`):
  - A cancelled wind-up is followed by the full rest. Ink Slam's 14 s is measured from act to act.
  - A freeze cancels a wind-up. A hero's hold does so only when the skill's flag says so. A guard's hold never stops a skill.
  - A hold that would cancel, and a freeze, also block the start. A rest stops and carries on afterwards. A wait is dropped: after the release the foe asks again and draws a new one, so no skill fires in the tick of release.
  - Every skill needs a real rest.
  - A foe does not strike while it winds up or recovers, and its blow timer stands still meanwhile. An Ink Vortex may drag it, and the chosen spot stays fixed.
- **Goal:** a full game takes 33 minutes (median of the bot games); 34 or less passes a sweep.

### Proposed enemy additions

All numbers are draft starting points. New behaviour may require shared systems that do not yet exist.

| Enemy | Draft stats | Behaviour and counter |
|---|---|---|
| Tackrunner | 16 HP; 2.0 cells/s; 0 armour; 3 Buttons; 1 leak | Brief speed burst; counter with Spool Guard, Knight or Briar Loom |
| Glue Ooze | 85 HP; 0.55 cells/s; 1 armour; 8 Buttons; 1 leak | Leaves a short-lived sticky road patch that disrupts mobile defenders; counter with ranged/splash damage |
| Ink Acolyte | 70 HP; 0.78 cells/s; 0 armour; 11 Buttons; 1 leak | Gives a nearby foe a temporary shield worth 10% of max HP; counter with focus fire, magic or dispel |
| Waxbound Beetle | 180 HP; 0.43 cells/s; 4 armour; 30% magic resistance; 18 Buttons; 2 leak | Slow magic-resistant heavy; counter with physical damage and armour piercing |
| Paperwing Bomber | 90 HP; 0.95 cells/s; 0 armour; 14 Buttons; 2 leak | Heavy flyer; drops a telegraphed temporary ink hazard; counter with anti-air |
| The Binder | 1,500 HP; 0.32 cells/s; 5 armour; 160 Buttons; 8 leak | Un-blockable summoner boss; summons capped goblin groups; counter with focused damage and area coverage |
| Inkheart Colossus | 3,000 HP; 0.28 cells/s; 2 armour; 20% magic resistance; 250 Buttons; 10 leak | Proposed final boss; phases at 70% and 35% HP, telegraphed ink hazard and capped adds, brief exposed-core damage window |

### Captains (approved; not in the game yet)

The owner's decision of 2026-12-23 (`docs/lessons/2026-12-23-foe-captains.md`). Numbers are untested starting points, before wave scaling; the Warchief's HP and speed are the owner's of 2026-12-25 (*guess*; they replace 260 and 0.5). Both can be blocked and stand 1.25 times as tall as their group.

| Captain | HP | Speed | Armour | Reward | Leak | Blow | First wave |
|---|---:|---:|---:|---:|---:|---|---:|
| Orc Warchief | 220 | 0.75 | 6 | 35 | 3 | 20 per 1.8 s | 13 |
| Goblin Boss | 90 | 1.6 | 0 | 15 | 2 | 6 per 0.9 s | 6 |

- **Orc Warchief — Shield Plant:** stops and plants its shield; orcs within 1.5 cells gain +4 armour for 5 s; 12 s cooldown. Counter with magic damage. Visual: a torn rust and ochre back banner and a double-width shield.
- **Goblin Boss — Horn Charge:** goblins within 2 cells run 50% faster for 3 s and cannot be newly held; 10 s cooldown. Counter with splash and slows. Visual: one huge curled card horn held above the head.
- **Rules:** a 1 s wind-up; a freeze or a hero's hold stops the skill; its effect ends the instant the captain dies; speed takes the stronger of horn and Shaman (aura today, Ink Smoke once built), never the sum; at most one captain a wave, replacing a rolled foe, never in a Golem wave.

### Threat/counter principles

- Goblin packs test area damage; Tackrunners test response time.
- Corrugated Orcs and Waxbound Beetles test sustained physical damage and armour counterplay.
- Razor Moths and Paperwing Bombers test explicit anti-air coverage.
- Ink Shaman and Ink Acolyte test target priority and dispel choices.
- Glue Ooze changes defender positioning; its hazard must be telegraphed.
- The Cardboard Golem, The Binder and Inkheart Colossus are not blockable. Boss control is reduced; avoid long hard-stun loops.
- No enemy should require one specific tower to be defeated, but each should reward a sensible counter.

## Global craft spells and naming reconciliation

The three GDD-defined global spells are:

1. **PVA Glue Trap:** coats a route segment; slows ground foes by 60% for 8 seconds.
2. **Falling Thumbtacks:** damages a 2 × 2 target area and briefly makes light foes stumble.
3. **The Crafter's Eraser:** removes eligible non-boss armour, shields and positive magical buffs in a target radius.

These are distinct from tower and hero abilities. Later HUD concepts show **Ice Dart, Glue Patch, Ink Bomb, Reinforce and Confetti Blast**; treat these as unconfirmed UI-concept names until each card is classified as a tower skill, hero skill or global spell. Do not ship duplicate Glue Trap/Glue Patch effects under two names without a design decision.

## 20-wave introduction outline

This is a curriculum proposal, not a final spawn schedule; the waves the game plays, and when each foe first appears, are in `godot/content/waves.gd` and differ from it. Final counts/timing need simulation and difficulty testing.

| Wave | Lesson | Composition idea |
|---:|---|---|
| 1 | Single-target basics | Small Scrap Goblin pack |
| 2 | Quantity and splash | Two spaced Goblin groups |
| 3 | First armour check | Goblins + one Corrugated Orc |
| 4 | Anti-air | First Razor Moth with ground escort |
| 5 | Support priority | Ink Shaman behind Goblins |
| 6 | Reaction timing | Tackrunners in a small pack, or the first Goblin Boss |
| 7 | Ground hazard | Glue Ooze with Orcs |
| 8 | Shield support | Ink Acolyte protected by common foes |
| 9 | Damage-type trade-off | Waxbound Beetle and ordinary foes |
| 10 | First boss exam | Cardboard Golem with small escort |
| 11 | Air pressure | Paperwing Bomber + Razor Moths |
| 12 | Layered support | Shaman + Acolyte + Orcs, low counts |
| 13 | Speed versus armour | Tackrunners ahead of Orcs, or the first Orc Warchief |
| 14 | Control and crowding | Goblins + Ooze + Shaman |
| 15 | Summoning boss | The Binder, if campaign-unlocked |
| 16 | Combined roles | Armour, support and limited flyers |
| 17 | Upgrade/economy choice | Dense mixed wave with income opportunity |
| 18 | High pressure | Golem + airborne escort + support |
| 19 | Final preparation | Mixed elites; no new mechanic |
| 20 | Final boss | Inkheart Colossus with capped adds |

Fairness: introduce one new mechanic at a time; use the Messenger Crow for flyer/boss warnings; make boss phases visible through animation and ground decals; keep off-screen enemy indicators and minimap requirements on the backlog.

## Synergy recipes

- **Bridge Hold:** Guard Tent + Kitchen Mess Tent with Spool Guard behind them.
- **Marked Target:** Quillwatch Beacon + Prism Spire for focused damage against high-value foes.
- **Crowd Funnel:** Briar Loom + Thimble Mortar; control timing enables splash.
- **Anti-Armour Line:** Prism Spire or Crossbow Ballista plus area damage against escorts.
- **Economy Bet:** Button Press on a high-traffic segment covered by other towers; it must compete with a damage/control site.
- **Anti-Support:** Quillwatch marks the Shaman/Acolyte; hero responds while towers keep escort enemies under control.

## Implementation contract and phases

Keep simulation content data-first with stable IDs independent of display names. Store implemented numbers in `godot/content/`; keep proposals in this document until the feature is implemented and balance-tested.

**Phase A — core:** Spool Guard, Thimble Mortar, Prism Spire, Guard Tent, Knight, five established foes, Heartstone/Heartkeep, route and socket readability.

**Phase B — GDD completion:** Kitchen Mess Tent support, Camp Cook, existing Tier-IV branches, three global spells, shared status effects and guard/boss interactions.

**Phase C — enemy expansion:** Tackrunner, Ink Acolyte, Waxbound Beetle, Paperwing Bomber, then The Binder.

**Phase D — tactical towers:** Quillwatch Beacon and Briar Loom; implement marks/control in shared status code first.

**Phase E — long-term content:** Button Press, Foldrunner and Inkheart Colossus. The approved captains (#634, #635) and the Lantern Scribe (#636) come after the Camp Cook.

### Asset acceptance checklist

- [ ] Reads at the default 32 × 20 valley overview.
- [ ] Silhouette differs from every same-role unit.
- [ ] Matte paper/card materials; no voxel stacks or toy-plastic specular.
- [ ] Warm key light, cool fill and visible contact shadows.
- [ ] Friendly vs Blot palette is immediately legible.
- [ ] Animation/VFX communicate attack timing and area without hiding feet, route, guards or targeting.
- [ ] Sound table written with the sheet, every sound tied to a clip or event, voices wordless (`docs/art/units/`).
- [ ] Remains readable on the Godot Mobile renderer.
- [ ] Art-only changes preserve stable IDs and combat definitions.
