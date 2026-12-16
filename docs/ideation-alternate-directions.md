# Alternate Directions — Gameplay Ideation

**Purpose:** Explore concept directions that are distinct from the flagship keep-away design in `gameplay-brainstorm.md`, while staying aligned with the existing artwork: a pet dog protagonist, woodland creatures (hedgehogs, storks, chickens, squirrels), and boss art (underwater piranhas + biting shark, chicken-farmer in a plane with a chicken cannon, vampire bat that spawns smaller bats).

**Relationship to the flagship doc:** These are alternatives, spin-off modes, or plug-in systems — not replacements. The flagship remains the planning/pursuit game built on the "bone always stays away" spine.

---

## 1. Asset Inventory (what all concepts must use)

| Asset | Natural role | Boss / set-piece |
|---|---|---|
| Pet dog | Player avatar; expressive, physical, mischievous | Breeds as player variants |
| Hedgehog | Armored ball, spike hazard, rolling charger | Mini-boss potential |
| Stork | Aerial carrier, delivery rival, bomber | Aerial thief |
| Chicken | Flock, swarm, projectile, comic chaos | Chicken cannon ammo |
| Squirrel | Hoarder, climber, taunter, thief | Recurring rival |
| Piranhas | Swarm hazard, underwater relay | Boss support |
| Biting shark | Underwater chase, moving fortress | Boss 1: possession |
| Farmer in plane + chicken cannon | Aerial antagonist, strafing runs | Boss 2: altitude |
| Vampire bat + minions | Darkness, swarm, spawning | Boss 3: concealment |

**Constraint:** Every concept below should be playable with this cast, and each boss should have a home in it.

---

## 2. Concept Directions

### Concept A — Bone Courier
**Elevator pitch:** *Crazy Taxi* meets a platformer. The dog runs a bone-delivery service across the neighborhood, choosing routes, building momentum, and outrunning creatures who want the parcel.

**Core loop:** Accept delivery → pick a route → dodge or brawl through interceptors → deliver → combo bonus for speed and style → upgrade routes and breeds.

**Art fit:** The dog is the courier; squirrels and chickens are opportunistic interceptors; the stork is a rival courier; the shark guards the canal shortcut; the farmer's plane is an airborne rival; the bat is the night-shift thief.

**Key mechanics:** Route planning and shortcuts; momentum preservation (wall jumps, swings, bounce pads); timed deliveries; toss-and-catch parcel tech; score attack with replay ghosts.

**Why it works:** Turns traversal into a scoring system, gives the yard a "job" fantasy, and makes every creature a meaningful obstacle without requiring a combat rework.

**Risks:** Overlaps the keep-away DNA; needs strong level/route authoring; can feel repetitive without variety.

**Prototype slice:** One neighborhood block, three delivery routes, two interceptors, a timer and score.

---

### Concept B — Backyard Rumble (local party fighter)
**Elevator pitch:** A 2–4 player platform fighter where dog breeds and woodland creatures brawl over bones on stages built from the game's zones.

**Core loop:** Pick a fighter → pick a stage → knock opponents into hazards → steal and bank bones → last dog/creature standing.

**Art fit:** The existing 8 movement × attack archetypes become fighters (breeds and creatures). Bosses become stage bosses or stage hazards: the shark floods the pond stage, the plane strafes the farm stage, the bat darkens the barn stage.

**Key mechanics:** Knockback percentage, item play (bones, beehives, gnomes), stage transitions, local and (later) online multiplayer.

**Why it works:** Reuses archetypes and hazards almost entirely, adds immediate social fun, and gives bosses a second life as stage events.

**Risks:** Crowded genre; netcode and balance are expensive; asset rigging for multiplayer may expand scope.

**Prototype slice:** One stage, two fighters, local versus, one boss hazard.

---

### Concept C — The Sniff Files (cozy detective adventure)
**Elevator pitch:** The dog is the neighborhood's nose — a detective who follows scent trails, interviews woodland creatures, and solves bone mysteries. Bosses are the culprits of episodic cases.

**Core loop:** Accept a case → sniff the trail → gather clues → interview creatures → assemble a deduction → confront the culprit in a keep-away chase or quiet resolution.

**Art fit:** Squirrels, chickens, and storks are witnesses and suspects with motives. Bosses are case finales: the shark hides evidence underwater, the farmer smuggles goods by plane, the bat runs a night-time racket.

**Key mechanics:** Scent tracking and clue logs; dialogue and light deduction board; multiple resolutions (befriend, expose, brawl); day/night case structure.

**Why it works:** Gives the narrative a strong vehicle, uses the cast as characters rather than targets, and offers a low-combat alternative in the same world.

**Risks:** Writing-heavy; deduction must be forgiving; combat assets underused unless cases escalate.

**Prototype slice:** One case, three witnesses, one scent trail, one culprit chase.

---

### Concept D — Hoard Defense (reverse tower defense)
**Elevator pitch:** The dog defends its bone stash and doghouse from escalating waves of woodland raiders, using yard props, traps, and its own verbs.

**Core loop:** Prepare traps → place props → survive waves → bank bones → unlock new breeds and defenses → face a boss assault.

**Art fit:** Chickens swarm in numbers; squirrels climb to bypass defenses; hedgehogs roll into barricades; the shark attacks the pond flank; the plane bombs from above; the bat raids at night.

**Key mechanics:** Wave planning and trap synergies (sprinklers + water, bounce pads + pits, beehives as area denial); bone economy; boss assault waves.

**Why it works:** Reuses hazards, platforms, and creature instincts; makes the "keep the bone away" idea literal and strategic.

**Risks:** Static gameplay; needs deep trap synergy and wave variety; the dog's action identity can get lost.

**Prototype slice:** One stash, three prop types, three waves, one mini-boss.

---

### Concept E — Yard Crawl (roguelite)
**Elevator pitch:** Procedural neighborhood runs. Choose a breed, collect boons, brawl through yards, and crack boss keep-away rooms — with permanent unlocks between runs.

**Core loop:** Pick breed → choose a route through yards → fight and loot → take boons → beat a boss → expand the neighborhood → repeat with new unlocks.

**Art fit:** Every creature becomes an encounter archetype; bosses anchor each biome (pond, farm, barn). Unlockable breeds and boss trophies.

**Key mechanics:** Procedural yard generation from authored chunks; boon synergies (bark, fetch, dig, morale); run modifiers; meta progression.

**Why it works:** Adds replayability to a compact asset set; lets the AI shine as varied encounters; gives bosses long-term value.

**Risks:** Procedural quality is hard; scope creep; balancing boons is ongoing work.

**Prototype slice:** Three authored chunks, two boons, one boss room, one run loop.

---

### Concept F — Mischief Sandbox
**Elevator pitch:** A physics playground in the spirit of *Goat Simulator*. The dog causes as much glorious chaos as possible across the neighborhood, with challenges and set pieces.

**Core loop:** Explore → improvise chaos → score stunts → complete challenge lists → unlock zones and toys.

**Art fit:** All creatures react to chaos (panic, flee, retaliate); bosses become interactive set pieces (ride the plane, topple the bat's chandelier, tease the shark).

**Key mechanics:** Prop physics and chaining; stunt scoring; challenge checklists; free-play mode with no fail state.

**Why it works:** Maximizes the mischievous tone, showcases the AI's reactive behavior, and is highly shareable.

**Risks:** Needs a robust physics/content pipeline; can lack direction; tuning comedy is expensive.

**Prototype slice:** One yard, ten props, a stunt score, three challenges.

---

### Concept G — Chase Run (endless chase)
**Elevator pitch:** A fast, one-button chase game: the dog pursues a bone-bearer through an endless, procedural neighborhood. Simple to pick up, hard to master.

**Core loop:** Chase → jump/dodge/pounce with minimal input → close distance → grab the bone → new bearer appears further ahead → score and speed escalate.

**Art fit:** The squirrel, stork, plane, and bat become successive escapees; the shark is a water-section chase; chickens flood the lane as obstacles.

**Key mechanics:** Procedural chase lanes; near-miss style scoring; boss chase set pieces; mobile/touch-friendly controls.

**Why it works:** Cheap to build on the existing traversal, instantly readable, and a strong companion/mobile spin-off.

**Risks:** Shallow if not expanded; repetition; less room for narrative.

**Prototype slice:** One endless lane, three obstacle types, one chase boss.

---

### Concept H — Kennel Tactics (turn-based tactics)
**Elevator pitch:** A grid tactics game where a squad of dog breeds faces woodland factions. Elevation, lines of sight, and traversal abilities matter.

**Core loop:** Deploy squad → spend action points → use terrain and abilities → complete objectives → recruit breeds → defeat faction bosses.

**Art fit:** Breeds map to classes (jumper, flyer, bruiser); creatures map to enemy factions; bosses lead factions (shark = aquatic, plane = aerial, bat = night).

**Key mechanics:** Grid movement, action points, elevation and LOS (the navgraph becomes a tactics map), ability cooldowns, objective variety (steal, hold, escape).

**Why it works:** Turns the AI and navgraph into tactical systems; gives bosses a strategic framing; slower, planning-first tone.

**Risks:** Pacing; UI-heavy; a different audience; significant design work.

**Prototype slice:** One skirmish map, three units, one enemy faction, one objective.

---

### Concept I — A Dog's Day (cozy mission adventure)
**Elevator pitch:** A gentle, mission-based neighborhood adventure: the dog helps its owner and befriends woodland creatures across a day cycle, with light combat and optional mischief.

**Core loop:** Get a request from the owner or a creature → travel the neighborhood → solve with fetch/dig/sniff/herd → return → strengthen bonds → new request.

**Art fit:** Every creature has a small story; bosses are misunderstood neighbors resolved through understanding or a final brawl.

**Key mechanics:** Day cycle, relationship meters, request board, light combat, optional chaos.

**Why it works:** Closest to the "adventures of a pet dog" narrative; broad audience; low asset risk.

**Risks:** Tone drift from the flagship; may feel small without strong writing.

**Prototype slice:** One day, three requests, two creatures, one optional boss truce.

---

## 3. Cross-Cutting Mechanic Modules

These can plug into almost any concept:

- **Time-loop ghost:** record a run, then race or cooperate with your own ghost. Great for Chase Run, Bone Courier, and Yard Crawl.
- **Bark rhythm:** timed bark combos that build a metre or trigger stuns — adds skill expression cheaply.
- **Scent weather:** wind and rain change trail visibility, pacing, and routes.
- **Property-damage reputation:** the owner, neighbor, and mailman react to chaos over time.
- **Bone economy:** bones as currency, keys, and collectibles across modes.
- **Stunt replay and ghosts:** shareable clips of cascades and runs.
- **Breed evolution:** breeds level and unlock verbs, giving run-to-run or level-to-level progression.
- **Asymmetric co-op:** one player is the dog, the other a creature (or the plane/bat) in tag and keep-away modes.

---

## 4. Concept Comparison

| Concept | Genre | Players | Art reuse | Code reuse | Scope | Risk | Best boss fit |
|---|---|---|---|---|---|---|---|
| Bone Courier | Delivery / score attack | 1 | High | High | Medium | Medium | Plane rival, shark shortcut |
| Backyard Rumble | Party fighter | 2–4 | High | High | High | High | All bosses as stages |
| Sniff Files | Detective adventure | 1 | High | Medium | Medium | Medium | Bat, shark, plane as culprits |
| Hoard Defense | Reverse tower defense | 1 | High | Medium | Medium | Medium | All bosses as assault waves |
| Yard Crawl | Roguelite | 1 | High | High | High | High | Boss rooms per biome |
| Mischief Sandbox | Physics sandbox | 1–2 | Very high | Medium | High | High | Boss set pieces |
| Chase Run | Endless runner | 1 | High | High | Low | Low | Chase finale |
| Kennel Tactics | Turn-based tactics | 1 | High | Medium | High | High | Faction leaders |
| A Dog's Day | Cozy adventure | 1 | High | Medium | Medium | Low | Resolved through story |

---

## 5. Recommendations

1. **Keep the flagship** (`gameplay-brainstorm.md`) as the primary game: it is the most distinctive use of the AI, navgraph, and planning fantasy.
2. **Bone Courier** is the strongest standalone alternative — it converts traversal into a scoring game and uses every asset naturally.
3. **The Sniff Files** is the strongest narrative companion — it makes the woodland cast characters and reuses the scent system.
4. **Hoard Defense** and **Mischief Sandbox** are compelling side modes — they extend the same world with different play rhythms.
5. **Backyard Rumble** and **Kennel Tactics** are high-upside but high-scope bets; treat them as stretch goals or separate projects.
6. **Chase Run** is the best low-cost mobile/spin-off candidate.

**Suggested combination:** flagship campaign plus **Bone Courier** challenge mode plus **The Sniff Files** story interludes. That trio uses the full cast, gives players three distinct moods, and shares the same traversal, AI, and scent foundations.

---

## 6. Open Questions

- Is the priority a deeper single-player campaign, replayability, or multiplayer?
- How much writing is acceptable for the narrative companion concepts?
- Should bosses always be combat encounters, or can some resolve through planning or story?
- Which concept best supports a short, shippable vertical slice?
