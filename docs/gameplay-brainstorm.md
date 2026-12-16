# No Take, Only Throw — Gameplay Mechanics Brainstorm

**Working pitch:** A slapstick tactical platformer where a mischievous pet dog battles woodland creatures to reclaim stolen bones. The bone is always one step ahead, so you win by planning — cutting off escape routes, chaining yard-wide chaos, and forcing keep-away champions to drop the prize.

**Tone:** Mischievous chaos. Slapstick, property damage, emergent comedy.
**Combat model:** Full combat retained — reskinned to dog verbs, used as a tool inside pursuit puzzles.
**Planning spine:** The bone is deliberately kept away from the protagonist.

---

## 1. Design Pillars

1. **The bone stays away.** Every encounter is a keep-away problem, not a grab-and-go.
2. **Plan, don't chase.** Read intent, predict routes, cut edges, herd, intercept.
3. **Combat is a crowbar.** Fighting forces drops, opens lanes, and sets up cascades — it is not the win condition.
4. **The yard is a machine.** Props, creatures, hazards, and platforms chain into slapstick domino runs.
5. **Dog fantasy + woodland ecology.** Sniff, dig, fetch, bark, herd — mapped to existing systems.

---

## 2. Core Loop

**The Bone Heist** (per encounter):
**Case** (sniff/scout hoard and guards) → **Distract** (start a cascade, pull guards) → **Brawl** (fight through defenders) → **Grab** (force the drop, carry the bone) → **Escape** (pursuit gauntlet) → **Return** (doghouse/owner, grow Bond).

**The Long Fetch** (per level):
The bone is relayed across zones; each chokepoint has a different creature's keep-away rule. Success is a sequence of short pursuits (20–40s legs), not one marathon.

**Mayhem escalation:**
Chaos fills a **Mayhem meter** → unlocks **Zoomies** and stronger verbs → raises **Notoriety** → the world responds (cat, mailman, hawk, neighbor, owner).

---

## 3. Signature Systems

### 3.1 The Pursuit Graph (keep-away planning)
- **The Bonekeeper:** a recurring rival (squirrel, later fox) who owns keep-away — flees via `EVADE` paths, relocates to hoards, taunts from `VANTAGE` perches.
- **Foresight:** sniffing reveals a ghost of the bearer's intended flee path (derived from evade scoring) so the player can pre-position. This makes the AI legible and is the heart of "plan, don't chase."
- **Edge control:** close gates, collapse tunnels, drop bridges, sever path edges to funnel the bearer — Pathweaving-lite in service of the chase.
- **Herding:** steer `EVADE` pathing into spikes, bounce pads, water, or dead ends.
- **Pass interception:** creatures toss the bone between each other; tail-spin parries or pounces intercept the pass.
- **Feints and distraction:** bark, junk-throws, and fake directions relocate the bearer into a blocked lane.
- **Stamina/sprint budget:** limited sprint and sniff encourage efficient routes over brute pursuit.
- **Stash network:** bones move between stashes when threatened; hit the hand-off, not the stash.
- **Bait inversion:** sometimes the offered bone is a trap; read intent and refuse the obvious path.

### 3.2 Mayhem Cascade (slapstick combat engine)
- Every prop (bin, pot, gnome, laundry, beehive, trampoline, hose) is a physical, throwable, chainable object.
- Cascades score and fill the **Mayhem meter**; spend it on Zoomies and bigger verbs.
- **Notoriety** escalates threats and events as chaos grows.
- Reuses AI panic (`EVADE`), knockback, hazards, and navgraph for domino logic.

---

## 4. Dog Combat Verbs

| Verb | Fantasy | Reuses | Chaos payoff |
|---|---|---|---|
| Bark blast | Cone shockwave | Ranged projectile → cone | Topple bins, scatter flocks |
| Bite & shake | Grab/ragdoll | Melee hitbox + carry/DOT | Throw creatures into each other |
| Fetch-throw | Hurl junk/bones | Mass projectile + ricochet | Gnomes/boots as ammo |
| Pounce | Leap attack | Jump physics + melee | Chain wall-jump pounces |
| Tail spin | 360° parry | Circular melee hitbox | Deflect acorns/eggs/chickens |
| Dig | Unearth/collapse | `tilemap:setTileId` + rebake | Collapse tunnels mid-fight |
| Growl | Taunt/CC | AI state manipulation | Lure guards off a hoard |
| Zoomies | Super mode | Mayhem-gated buff | Bowling-ball through a brawl |

---

## 5. Creature Roster

| Creature | Instinct | Combat role | Signature | Reuse |
|---|---|---|---|---|
| Squirrel | Hoard + climb | Acorn skirmisher | Taunts from treetops | jump/fly + `VANTAGE` |
| Hedgehog | Curl + roll | Armored charger | Invulnerable curled; bait into hazards | spike persona + roll |
| Stork | Carry + bomb | Aerial bomber | Steals bones, drops eggs | fly + ranged |
| Chicken | Flock + panic | Swarm pecker | Scatters; herd into traps | `EVADE` + separation |
| Woodpecker | Drill | Terrain destroyer | Pecks holes in platforms | tilemap edit |
| Badger | Burrow | Ambush tank | Tunnels up under you | dig + melee |
| Fox | Rival thief | Elite duelist | Counter-feints, ambushes | walk_jump + `VANTAGE` |
| Cat | Nemesis | Chaos mirror | Knocks props off ledges | agility + prop use |

---

## 6. Bosses as Keep-Away Kings

**Template:** keep-away rule → arena verb → phases → environmental drop-forcer → minion hand-off. Combat forces the drop; the environment is the puzzle.

**The Sunken Hoard (Shark + piranhas)** — keeps the bone **inside**.
Water level; swim control + air meter. Bait the piranha swarm, make the shark charge into rocks/nets, retrieve the swallowed bone, then chase it as piranhas relay it in a whirlpool. Signature: underwater hot-potato timed by air.

**Chicken Cannon Skies (Farmer in plane)** — keeps the bone **above**.
Rooftops, gliders, updrafts, windmills. Learn the strafing loop, jam the chicken cannon with junk/beehive, force a low pass, pounce the farmer, escape the flock. Signature: redirect chickens into the cannon for a comedy crash.

**The Midnight Brood (Vampire bat)** — keeps the bone **in the dark**.
Barn/cave; darkness, lamps, moonbeams, mirrors. Navigate by scent, light the arena, ground the bat, chase the minion relay through shadow. Signature: darkness inverts play to nose-over-eyes; bark jams echolocation.

**World structure:** three districts — Pond (swim/air), Farm & Rooftops (aerial routes), Old Barn/Cave (darkness/scent) — each a heist gauntlet ending in a boss keep-away finale.

**Boss design template (five beats):**
1. **Keep-away rule** — how the bone is held/protected.
2. **Arena verb** — the environmental tool the player plans around (water/air/light).
3. **Phases** — the rule changes as the fight escalates.
4. **Drop-forcer** — a setup finisher that makes the boss relinquish the bone (not just HP).
5. **Hand-off** — minions steal the bone, forcing a mini-pursuit, so victory is a relay.

---

## 7. Meta and Narrative

- **Breeds = archetypes:** the 8 movement×attack combos become dog breeds (Terrier, Husky, Corgi, Dachshund…).
- **Good Boy / Bad Boy reputation:** actions shift the owner's mood; dual tone paths.
- **Bone Album / Bestiary:** collectible hoards and creature lore.
- **Yard expansion:** bigger heists unlock new districts.
- **Recurring rival:** the fox as the "one who always gets there first."
- **Stunt replays/ghosts:** share the funniest cascades.

---

## 8. Systems Mapping to Existing Code

| New system | Existing foundation |
|---|---|
| Scent/foresight | `tilemap`, `collision` LOS, water polygons in `hazards.lua`, new `scent.lua` |
| Creature instincts | `ai.lua` states + `navgraph.lua` pathing/vantage/evade |
| Bone relay/hand-offs | `combat.lua` projectiles, carrying in `actor.lua` |
| Dig/collapse | `tilemap:setTileId`, `navgraphDirty` rebake in `main.lua` |
| Edge control | `navgraph` edge avoid/dynamic adjacency |
| Breeds | `archetypes.lua` LIST + `main.lua` switcher |
| Boss arenas | `setup.lua` editor + `levels.lua` save/load |
| Props/cascades | new prop layer over `combat` knockback + `hazards` |

---

## 9. Guardrails and Risks

- **Readable foresight** — predicted routes must be clear, not clairvoyant.
- **Recoverable failure** — losing the bone relocates it; never soft-locks.
- **Short legs** — 20–40s pursuits; avoid marathon chases.
- **One "aha" finisher per boss**, taught in a safe phase first.
- **Balance chaos vs. challenge** — Mayhem should reward planning, not button-mashing.
- **Performance** — dynamic edges/props need pooling and periodic rebuilds.

---

## 10. Next Steps / Prototype Slices

1. **Scent + one thief:** one yard, three buried bones, one squirrel using existing `EVADE`; sniff overlay with trail and predicted flee path.
2. **Mayhem slice:** three chainable props + a Mayhem meter + Zoomies.
3. **Keep-away boss:** shark encounter with air meter and piranha relay.
4. **Breeds reskin:** map the 8 archetypes to dog breeds and validate feel.
