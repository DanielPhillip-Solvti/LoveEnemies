# Enemies — Design Direction

**Pitch:** A slapstick tactical platformer in which a pet dog recovers stolen bones from woodland creatures. The bone remains the goal; the puzzle is getting to it and getting it home without fighting every creature in the yard.

**Tone:** Mischievous, readable, physical comedy.
**Win condition:** Recover the bone and carry it to the doghouse. No capture trial or separate puzzle mode is required.
**Planning spine:** Enemy position is the lock. Guards weigh plates, hold shutters, block corridors, and chase carriers; the player changes where they stand.

---

## 1. Design Pillars

1. **The bone is always the goal.** Every mechanic ultimately helps the player reach a carrier, force a drop, or escape with the bone to the doghouse.
2. **Position is the lock.** Strategic levels make where enemies stand the key to opening a route or escaping. Enemy placement and movement are puzzle state, not background noise.
3. **Herd, goad, catch.** Bark pushes and scares; a thrown squeak toy pulls; a catch net holds. These are the primary verbs for moving creatures around.
4. **Avoid the fight, don't ban it.** Attacks remain available, but tough guards make killing slow and unreliable. The intended solution is manipulation, not a no-combat rule.
5. **Readable contraptions.** Foresight, visible device state, and predictable reactions let players plan before acting.
6. **Small vocabulary, deep combinations.** A few verbs and the existing channel/trigger/actuator system should produce the puzzles; avoid adding a parallel power-up or combat system.

---

## 2. Core Loop

**Read** (whose position blocks the bone, which plates and channels matter) → **Prepare** (position yourself, throw a lure, set a channel) → **Herd / goad** (push with bark or pull with a lure) → **Catch** (hold the guard in a net or pin it on a plate) → **Retrieve** (reach the carrier, force the drop, take the bone) → **Escape** (use lure/net again to stop pursuers while carrying) → **Deliver** (doghouse).

A level may emphasize only one part of this loop. The first strategic levels isolate a single verb before combining them.

**First strategic level set:**

| Level | Lesson | Why brute force is not the intended answer |
|---|---|---|
| **Bait and Weight** | Throw the toy to pull a guard onto a netted pressure plate; the held guard keeps a gate open. | The plate cannot be held by the player while crossing the gate, and attacking the guard does not hold it there. |
| **Heel** | Bark-push a guard onto a netted plate without using a lure. | No lure is available, and shooting knocks the guard around without pinning it. |
| **Off the Post** | Goad a guard off a plate that closes a shutter, then catch it away from the plate. | The guard is too tough to remove quickly; catching it on the plate would keep the shutter closed. |
| **Fetch and Run** | Pull the lever to open the gate and arm the net in the passage; retrieve the bone, then retreat through the net while tough guards chase. | The carry slow lets faster guards catch up, and the armed net catches them as they follow through the choke. |

---

## 3. Player Verbs

| Verb | Input | Effect | Limits | Puzzle use |
|---|---|---|---|---|
| **Move / jump / carry** | `A/D`, `W/Space` | Traverse and carry the bone; carrying applies the existing speed penalty. | Normal platforming limits. | Reach devices, bait pursuit, deliver the bone. |
| **Bark echo** | Hold/release `Q` or right mouse | Expanding rings push enemies away, interrupt stealing, and create temporary threat zones that enemies avoid. | Charge time and ring lifetime; it does not kill. | Push a guard onto a plate/net; scare a carrier toward a route; keep a guard away from a spot. |
| **Squeak toy (lure)** | `G`, aimed at the cursor | A thrown toy lands and attracts non-carrier guards to investigate it. | One active toy, limited uses per attempt, expires after a short investigation window. | Pull a guard off a post, into a corridor, or onto a prepared plate/net. |
| **Catch net** | Level device, triggered by its channel | While its channel is on, enemy actors inside the net footprint are held in place. When the channel is off, they are released. | Only enemies are caught. Held enemies cannot attack, chase, or leave, but still weigh pressure plates and can be targeted. | Keep a guard on a plate, hold a pursuer during an escape, or pin a guard away from something. |
| **Interact** | `E` | Operate a nearby lever. | Must be near the lever. | Toggle a net, gate, shutter, or pulse device. |
| **Attack** | `J` / `Return` / left mouse | Damage and knock an enemy; hitting a carrier still forces the bone to drop. | Tough guards take little damage and resist attack knockback. | A quick way to force a drop when the carrier is already reachable; not a reliable way to move or remove tough guards. |

**Lure rules:** carriers ignore the toy because they prioritize keeping the bone away. Non-carrier guards within notice range path to the toy, investigate it for the configured lifetime, and ignore the player and loose-bone stealing until it expires. Taking damage, or being hit by a bark echo, ends the investigation. An `anchored` guard holds its patrol post and ignores the player until a lure or bark pulls it away.

**Net rules:** a net is a channel actuator with a rectangular footprint, like a gate or spike trap. Any enemy inside while the channel is active is captured; enemies entering afterward are captured too. A captured carrier drops the bone, and a captured enemy cannot pick a loose bone back up. Captured enemies are immovable bodies: a netted stack blocks a corridor until the player hops it. A captured enemy keeps its exact position, so a net placed over a pressure plate can deliberately latch that plate on: the held enemy continues to supply the weight.

**Tough guards:** a guard profile rather than a new archetype. Guards have very high health, sharply reduced damage from attacks, and sharply reduced knockback from attacks. Bark pushes them normally and lures attract them normally. They are still technically killable so no special rule is required.

---

## 4. Implemented Foundation

These systems already exist and should be reused rather than duplicated.

- **Bone keep-away:** `setup.objective` selects a carrier and doghouse. The carrier enters `KEEP_AWAY`, flees the player using navgraph scoring, and drops the bone when damaged. Loose bones obey pickup delays; nearby enemies can enter `STEAL`; the player carrying the bone is slowed; delivery at the doghouse wins. If the objective is disabled or no enemy exists, the legacy clear-all condition applies.
- **Foresight:** holding `F` draws the carrier's cached flee path.
- **Bark echoes:** charged tiers, expanding/lingering rings, push, steal interruption, temporary threat zones, and bark echo sensors.
- **Channels and devices:** channels `A–D`; levers, pressure plates, bark echo sensors, attack switches, and pulse timers; normal gates and inverted shutters; spike traps; bounce pads; water; moving platforms.
- **Pressure plates:** momentary weight triggers that can hold gates open while an actor stands on them. Verify that enemy and captured-enemy weight is covered when extending capture levels.
- **AI:** chase, vantage, evade, keep-away, steal, patrol/return, sight-based patrol aggro, projectile dodging, and navgraph traversal.
- **Authoring and simulation:** setup/editor tools, serialization, built-in levels, the headless simulation harness, the autoplayer, and screenshot tooling.

---

## 5. Pursuit Kit

These mechanics are implemented for the strategic levels; tune numbers through level data rather than adding parallel systems.

### 5.1 Squeak toy motivation

- `src/lure.lua` handles the thrown toy's arc, landing point, limited uses, cooldown, lifetime, notice radius, and drawing; `G` throws toward the cursor.
- AI `INVESTIGATE` state: non-carriers path to the active toy and stay near it until it expires, then resume their previous priorities. Carriers skip lure handling.
- Level data supplies lure availability, uses, cooldown, lifetime, range, notice radius, and flight speed. Not every level provides a toy.

### 5.2 Catch net device

- Hazard kind `net`: rectangle, channel, held-enemy list, captured state, drawing, serialization, and editor add/field support.
- While the channel is active, enemy actors overlapping the rectangle are added to the net and held. Captured actors do not move, attack, or run AI; they remain alive and continue to register for plate weight.
- When the channel becomes inactive, captured actors are released and resume normal AI.
- Capturing a bone carrier drops the bone through the existing objective drop hook.
- A net and a pressure plate on the same channel form a deliberate ratchet: an enemy held on the plate keeps the channel on. Other levels place the net away from its controlling plate so the capture is temporary; the armed net in *Off the Post* is on channel B while the guard's post plate is channel A.

### 5.3 Sturdy guard profile

- Per-enemy `guard` flag in level data (preserved by the editor): high maximum health, 10% incoming attack damage, and 12% attack knockback. Bark pushes and lure movement are unaffected.
- Optional `anchored` flag keeps a post guard in PATROL/RETURN and ignoring the player; it still responds to lures and is still scared off its post by bark echoes. This lets plate guards hold a position until the player deliberately manipulates them.
- Guard profile is for non-carrier blockers and pursuers. Avoid making the carrier tough as the main obstacle; carriers still drop the bone on the first hit, so toughness there does not discourage shooting.

---

## 6. Built Strategic Levels

The strategic levels are implemented as built-ins and auto-played in the test suite:

- **Strategy · Bait and Weight** — a net and plate on channel A hold the gate to the carrier closed until a guard is lured onto them and caught.
- **Strategy · Heel** — the same gate wiring, but the toy is unavailable; bark-push the guard onto the netted plate.
- **Strategy · Off the Post** — an anchored guard weighs plate A, which closes an inverted shutter. Pull the lever to arm net B, then lure the guard onto it. The guard is held away from the post and the shutter stays open.
- **Strategy · Fetch and Run** — pulling the lever opens the gate to the carrier and simultaneously arms a large net in the passage. Tough guards chase the slowed carrier on the way back and are caught crossing it.
- **Strategy · Bone Bait** — net B and plate A are on *different* channels. Pull the lever to arm the ground net on B, then shoot the carrier near the low-tunnel guard so the dropped bone's `STEAL` instinct pulls the guard across the armed net and onto plate A; the caught guard latches plate A's gate open. The ceiling prevents getting behind the guard to bark-push it.
- **Strategy · Echo Snare** — the net's channel B is armed only by an echo sensor placed closer to the player than the guard. One bark ring crosses the sensor first (arming net B), then shoves the anchored guard onto plate A inside that net; the captured guard holds plate A's gate open. Barking again toggles the sensor off and releases the guard.
- **Escape · Forked Yard** — starts with the player carrying the bone and offers a real route choice. On the ground route the player throws the toy away from the doghouse so the fast sturdy guard chasing from behind turns into `INVESTIGATE`; the upper route climbs three one-way tiers, crosses a catwalk broken by cover blocks and sight-based sentries (`requiresLOS = true`), and drops off the left edge into the doghouse. Without the lure the ground guard repeatedly knocks the slowed player down.
- **Strategy · Doorbell** — a remote-press lock. Pulse plate A (0.8s linger) holds gate A, but the plate sits a two-second run from the gate, so pressing it yourself never works: something else has to stand on it while you cross. The only candidate is an anchored sturdy guard posted at the far wall, outside the squeak toy's notice radius from the plate, so one toss onto the plate is ignored. Stand by the gate and *lead* the guard in hops (toy to a waypoint, then, once it settles there, toy onto the plate); it rings the doorbell for the 3s investigation plus the linger. The raid takes longer than that window, so the exit needs the same two-hop relay thrown back through the vault wall. Six toys for a four-throw minimum keeps a fumble recoverable.
- **Strategy · Night Watch** — three phases. Break in through a doorbell gate (relay-lure the far ringer onto its plate). Inside, two fast sturdy watchmen chase you, steal dropped bones, and shrug off shots. Lever B arms a wide net laid over a second plate wired to the vault door. Arm first and they are caught at the net's rim, off the plate, and you are out of toys for a relay out. Lure them onto the plate with the net *off*, then pull the lever: the netted watchman holds the door open for the escape. The lever releases them for a retry, and four toys exactly cover a single mistake. Insight bonus: toss the toy over the wall onto the inner plate and the watchmen ring you in.
- **Showcase · The Great Backyard Heist** — a five-act tour that strings the toolbox into one heist. Bark the garden bell; swim or hop the pond under a heron; in the yard, shoot the bell under a caged cup in the sky to arm two springs, then toss the toy in so the unbeatable yard dog catapults himself into his own cage and holds the vault door open; cross a hall of tiers, swing perch and spikes; arm the bone-room doorway net and let the watchmen (and the fleeing carrier) chase you into it; then ride the Pond Express spring onto the canopy road home. Choices with real costs: relay-lure the heron into the cage instead (all three toys, nothing left for the getaway), bark the yard dog onto a spring, or grab the bone before arming the net and lead the chase through it.
- **Strategy · Catapult Heist** — enemies can be launched. The vault door's plate sits inside a caged cup floating above the yard: no path leads in, and the net over the plate holds whatever lands there. Lever B arms two bounce pads aimed into the cup from either side. Toss the toy into the cup and the far ringer walks across the armed pad, is catapulted, steers toward the toy in mid-air and lands in the cage, holding the door open. Inside, a fast sturdy pursuer can't be outrun or shot down, so kite it over the other pad and spend the last toy to catapult it into the cage too. Two toys exactly: throwing one as a plain decoy leaves no way to deal with the pursuer.
- **Traversal · Spring Circuit** — a no-jump showcase using `walk_ranged`: the player cannot jump at all and must chain three lever-armed bounce pads. Lever A launches vertically onto a mid one-way platform; lever B on the mid platform arms a diagonal up-left pad into a walled vault where the carrier is confined; lever C in the vault arms a rightward pad across a gap onto the doghouse balcony. The diagonal launches require steering left then right in midair, and the return trip to the doghouse must be made while carrying the bone (slightly reduced air control). Falling is recoverable: the levers stay latched and the pads can be re-run. The autoplayer's bounce-pad planner performs a BFS over navgraph areas, matching pad launch edges with accessible latch triggers and predicting landings under fixed air-steering policies.

## 6b. Boss Levels

Decision: boss levels are in scope, inspired by Monster Hunter's read, tire, trap and capture. They sit beside ordinary levels in the menu. The bone is still the goal and no new verbs are added.

**Loop:** *Read* the wind-up and its marked lane, *tire* the boss by making it crash (each crash costs one **puff**; one hit or bark while it is dizzy costs one more), *follow* it as it retreats with a new habit, *net* it once it is worn out in its lair, then *escape* with the bone before the net gives out.

**Rules for every boss**
- It cannot be shot down, and hits do not shake the bone loose. Only a net does, and only when it is worn out.
- Every attack has a visible wind-up of about 0.6s or more.
- Every habit has an answer that cannot run out. Bark always works; the toy is a second option.
- Mistakes are recoverable: miss the net or lose the bone and it is back with one puff.
- No gear, loot or long health bars.

**The Charger** (`boss_charger`): round 1 charges straight; round 2 brakes before walls unless barked at mid-charge or excited by the toy; round 3 charges twice, and only the second fails to brake. Two-tile stumps stop a charge but both sides can hop them, so the arena you fought through is also the way home. A charge needs a run-up to count as a crash.

Each boss asks one question, taught in round 1 and complicated twice:

| Boss | Question | Round 1 | Round 2 | Round 3 | Lair net |
|---|---|---|---|---|---|
| **Charger** | Where do you stand? | Bait it into a stump | Brakes: bark mid-charge, or toy | Charges twice | Lever |
| **Leaper** | What is under it when it lands? | Lead it onto a spring | Springs are off: shoot the bell once it is airborne | Lands short of springs and leaps twice: a bark while it is airborne near one drops it on the spring, or toy | Shoot a bell |
| **Burrower** | Where will it come up? | Pull the lever by the rumbling hole | Feints to another hole; bark at the bell | Strikes twice over three holes; shoot the bell | Bark at a bell |
| **Swooper** | Who else is in the way? | Keep a hedgehog in its lane | Looks first: the hedgehog must arrive after it commits | Swoops twice and looks only once | Stand on the plate, or toy a hedgehog onto it |

**Variety.** Each round mixes its signature attack (the one that can be turned against the boss) with specials that must simply be read and dodged. A round opens with the signature so the lesson is seen first, a special always comes second, and the signature keeps coming round so there is always a way to win.

| Boss | Specials | How to tell them apart |
|---|---|---|
| **Charger** | *Stomp*: shockwaves on a beat, two or three times; jump in rhythm. *Lunge*: a false start, then a faster charge that cannot brake; hold the jump, then go early. *Horn swipe*: stalks you, then swipes too tall to jump; back away or slip behind it. *Pounce*: a high arc; stay low and leave the marker | Low band along the ground; a short lane; a tall box in front of it; a square on the ground that follows you until takeoff |
| **Leaper** | *Leap* lands where you stood: leave the marker. *Skip*: three quick hops, each re-aimed, so keep running. *High leap*: the marker follows you until it starts to fall, so move late, then jump the shockwaves. *Tongue*: too fast to outrun, so jump it or put a stump in the way. A spring catches any leap | Marker size; a marker that follows you; a long low strip for the tongue |
| **Burrower** | *Ambush*: two or three strikes in a row under you, no lid stops them, so keep running. *Quake*: a hole eruption with shockwaves to jump. *Rockfall*: a hole eruption that drops a row of rocks, one right over you, so step into a gap and stay put. The lid stops both hole eruptions. Zero to two feints | Rumble away from any hole; low band; a thin column above the hole, then a mark under each rock |
| **Swooper** | *Drop*: straight down, so sidestep once the mark stops; a hedgehog underneath still knocks it out. *Feathers*: a stream of five, each aimed where you are, so keep running. *Loop*: a high pass that catches jumpers, then a low one back, so stay down and then jump | A column; an aiming line with a closing ring; a raised lane |

A boss's attacks should differ in the *movement* they ask for and in their *beat*, not only in how they look. The Charger is the model: one jump beats only its charge and lunge, at times that do not overlap, and a test (`every attack needs its own dodge and timing`) tries each dodge against each attack.

**Escalation.** Pauses shrink from round to round, again as puff drops within a round, and again as the chase home goes on. They vary by 30% either way so attacks cannot be timed by rote. Wind-ups shorten too, but never below 0.6s. Round 3 chains one or two extra attacks.

The chase home changes too: the Charger runs you down, the Leaper lands ahead of you (springs still throw it), the Burrower comes up where you will be if you keep running, and the Swooper can be led into a stump.

## 6c. Chase Levels

Decision: chase levels are in scope as a proof of concept: **Hellhound Run** (terrain only) and **Stampede** (terrain and creatures). They are escape levels with the same goal (carry the bone to the kennel), not a separate runner mode, and add no new verbs.

**The chase demon** cannot be fought, scared or trapped; the only answer is to move. It runs a little slower than a clean run and speeds up when left behind, so it is always close. It destroys the ground behind it.

- **Mistakes cost distance.** Lava, fireballs and spikes make the dog fumble the bone forward onto safe ground. Grab it again before the demon does. One fumble is recoverable; several are not.
- **Being caught ends the run**, and `R` starts it again from the beginning (about half a minute).
- **Everything that moves is learnable.** Fireballs keep a fixed beat, and shifting ground, slamming doors and crumbling platforms shake before they go. Nothing is random.
- **Fast and slow lines.** Springs, swing perches and crumbling platforms keep full speed; the ferry, climbing a shut door and wall-jumping are slower ways through for whoever missed the first.
- **The demon is a weapon too.** It destroys every creature it touches, including guards too sturdy to shoot. Outrun them, hop them or bark them back into it.
- **Creatures want the bone.** A fumbled bone near one gets stolen. Shoot the thief or let the demon eat it; either way the bone flies out ahead.
- **Teach, then combine:** jumps, crumbling platforms, fire, moving ground, then all of them.

## 7. Level Design Rules

- **The level must require enemy positioning to reach or escape with the bone.** Decorative guards or optional traps are not enough.
- **Design the lock before the room.** Decide which plate, shutter, corridor, or chase requires a guard to be somewhere, then build geometry and channels around that.
- **No clean brute-force bypass.** The intended manipulation should be faster and more reliable than attacking guards, shoving them with projectiles, or simply outrunning them.
- **Teach one verb at a time.** Bait-and-catch first, bark-push without a lure second, goading off a post third, then a retrieval-plus-escape combination.
- **Make device state visible.** A player should be able to tell which plate is pressed, which net is active, which gate it controls, and where a lure landed.
- **Keep failure recoverable.** Reset is cheap; nets release when channels turn off; bone respawn recovery still applies. Avoid layouts where a wrong capture permanently blocks the only route.
- **Verify the intended solution.** Tests should assert lure use, guard capture, and the relevant channel states, not merely that some bot reached the doghouse.

---

## 8. Deferred / Out of Direction

The following are intentionally not part of the current design and should not be added without a new decision:

- Power-ups, Mario-style boxes, temporary super-speed or ranged unlocks, and reward-token pipelines.
- Mayhem/Notoriety meters, chain-reaction prop physics, and physics-sandbox scoring.
- Separate game modes or genres (delivery scoring, party fighter, detective adventure, tower defense, roguelite, runner (the chase levels in 6c are escape levels, not a mode), turn-based tactics, cozy mission game).
- District campaign structure and a fictional creature roster. (Boss levels are now in scope, see 6b; parked ideas are in `roadmap.md`.)
- Capture-only or no-attack trial rules, alternate win conditions, and a second objective type.
- Expanding the verb set beyond bark, lure, net, interact, and ordinary attacks until the four strategic levels prove the current loop.

---

## 9. Open Tuning Questions

- Guard health, damage multiplier, and knockback multiplier values that make force impractical without feeling invincible.
- Lure uses per attempt, cooldown, throw range, notice radius, and lifetime per level.
- Whether a captured guard should remain targetable and whether attacking a captured guard should break the net (currently it remains targetable, but sturdy guards make this impractical).
- How the editor should surface the net/plate latch combination; it currently edits net geometry and channel but does not explain the ratchet.
- Further autoplayer coverage: the current bot handles lure throws, bark-pushing guards, lever-armed nets, remote plate presses via multi-hop lure relays, pursuer traps for sturdy chasers, and bait-then-arm ordering for nets over route plates; new puzzle topologies will need new strategy checks.
