# Planning, Disruption & Powerups — Gameplay Ideation

**Purpose:** Capture the next layer of gameplay ideas building on the implemented bone keep-away loop: charged bark echoes that repel enemies, interactive environment devices (gates, spike traps, redirectable bounce pads), and a temporary powerup system delivered through Mario-style boxes. This is ideation, not an implementation spec; nothing here is built yet.

**Current foundation (implemented):**
- Bone keep-away: one enemy carries the bone in `KEEP_AWAY`; hitting any holder drops it; loose bones are physical items with pickup delays; reaching the doghouse delivers and wins.
- Foresight: holding `F` draws the carrier's cached flee path.
- Greed rule: loose bones within `AI.STEAL_RADIUS` (300px) pull enemies into `STEAL`; they grab it after 0.95s (player can grab after 0.45s) and become the new carrier.
- Carriers pick keep-away nodes by distance from player, line-of-sight breaks, travel cost, doghouse avoidance, edge/dead-end penalties.
- World primitives available: hazards (bounce/spike/water), tiles (solid, partial steps, one-way), moving platforms, editor + level save, archetypes with melee/ranged attacks, damage/knockback.

**Design intent:** The fun should come from planning and setup, not from adding raw combat power. Verbs stay small and legible; the world's rules (flee scoring, steal radius, pickup windows, nav routes) are the puzzle pieces.

---

## 1. Core Loop With Disruption

**Scout** (read intent) → **Shape** (cut/herd routes) → **Spring** (trigger traps / force a drop) → **Intercept** (grab or contest the steal) → **Escape** (carry to doghouse).

- **Disrupt routes:** cut edges, close gates, gate off safe nodes, redirect bounce pads, bark echoes that push the carrier's chosen flee node elsewhere.
- **Force drops:** steer carriers into spikes, off ledges, into walls via knockback, or catch them in timed traps.
- **Exploit greed:** bait enemies with the bone, decoys, or timed steals so they rush into prepared ground.

---

## 2. Bark Echo (Charged Repulsion)

**Fantasy:** The dog's bark is a physical pressure wave that rattles creatures and nearby contraptions.

- **Charge & release:** hold the bark input to charge (tiered rings/visual). Release emits one or more expanding echo rings; each echo grows to a maximum radius and dissipates over time. Higher charge = more echoes, larger reach, longer strain on enemies.
- **Repel:** each live echo adds a temporary threat zone (position, radius, strength) for enemy route scoring. Generalise the single `avoidPoint` used in keep-away scoring into a list of active threat zones so carriers pick new flee nodes away from the echo front — the foresight path visibly bends around it.
- **Push, don't kill:** echoes should displace intent and position (herding), not deal raw damage. Optional light knockback at the origin or on direct hit for non-carriers.
- **Application to stealers:** echoes can also interrupt `STEAL` target selection or push stealers off the bone, creating pickup windows.
- **Echo switches:** echo-sensitive devices (resonators, bells, echo plates) toggle or pulse when an echo front crosses them. One bark can therefore herd AND reconfigure a lane.
- **Readability:** echo rings fade with remaining life; error/fade state shown clearly; carriers that lose all good flee nodes enter a visible "cornered" panic (faster replans) so layered disruption feels intentional.
- **Controls & tuning:** hold/release bark key (suggest `Q` or right mouse; current `Q/E/Tab` archetype cycling is a debug affordance and can move). Charge meter in HUD. Tunables: max charge time, ring speed, max radius, lifetime, number of echoes, threat strength, echo sensor hit cooldown.

**Possible future evolution:** bark-induced "noise" alerts patrolling enemies (`INVESTIGATE`), echo-checks that reveal hidden stashes, or echo reflections off walls (advanced; avoid for first slice).

---

## 3. Environment Switches, Channels & Actuators

Model everything as `trigger → channel → actuator`:

- **Channels** group devices (colour/letter labelled, e.g., A/B/C or red/blue). A trigger toggles or pulses a channel; every actuator listening to that channel responds. This enables coordinated contraptions with one player action.
- **Actuator state** can be binary (on/off), toggled, pulsed for a timed window, or cycling between orientations.

### Trigger ideas

**Player-driven (deliberate planning):**
- **Interact button** — levers, wall buttons, valves, winches. Contextual prompt; toggles/cycles a channel. Best for pre-positioning traps before grabbing bone or dropping bait. Needs a new player intent (e.g., `interactPressed`) and a free key (`E` is the natural prompt).
- **Attack-activated switches** — strike or shoot targets, bells, crystals, fuses. No new input; ranged powerups enable remote activation. Combat hit queries need to include switch targets; add a short retrigger cooldown.
- **Bark-echo sensors** — devices marked echo-sensitive flip when a bark echo front crosses them. The signature unification of bark with the environment.
- **Delayed / timed triggers** — a trigger arms a 1.5–2s telegraph, then the actuator fires for a window. Lets the player set a trap and kite a carrier into it; makes "contraption timing" a skill.
- **Held / tethered switches** — pressure plates that must stay weighted, or tug ropes the dog holds. Anchors the player, so pair with parked bait, a dropped bone, or throwable lure. Good for puzzle rooms, likely later.

**Emergent / world-driven:**
- **Pressure plates / floor buttons** — momentary (on while weight present) or latching. Triggered by player, enemies, or the loose bone. Placed on predicted keep-away lanes, carriers trip traps themselves and foresight makes the plan legible.
- **Tripwires / sensor beams** — line or zone crossed by actor, projectile, or bone. Ambush tools and corridor denial.
- **Momentum / impact targets** — a creature or object must be smashed into a target (bounce pad launch, knockback into a bell, thrown prop, or the player). High emergence, more physics work; great synergy with redirectable bounce pads.
- **Bone-on-plate** — intentionally drop the carried bone on a plate to hold a gate/trap open; nearby enemies in `STEAL` range rush it and change state when they take it. Strong bait-drop synergy.

### Actuator ideas

- **Gates / barriers** — solid collision plus navgraph exclusion while closed. Closing/sealing a corridor mid-chase should force a carrier replan; add a world-level edge/obstacle filter to nav pathing (not only per-AI failed-edge blacklists). Avoid crushing/closing on an actor; push out or refuse to close.
- **Spike traps** — currently spikes are always active. Add armed/telegraph/active/cooldown cycle driven by channels. Distinct visuals for off/armed/extended; spikes still call `Combat.applyDamage`, so they drop the bone via the existing hook.
- **Redirectable bounce pads** — runtime angle and strength; actuator rotates the pad toward a configured angle (smoothly), flips on/off, or pulses launch power. Existing bounce pads already expose angle/strength in configs. Launching a carrier or a stealer into spikes/water/off ledges becomes a route tool.
- **Stretch actuators (later):** retracting/rotating platforms, dog-door shutters, conveyor belts, sprinkler zones, lures/fans.
- **Channels in editor:** place devices, assign channel colour/ID, configure trigger type and timing; serialize in level data like the objective block; overlay channel state in editor and show activations/telegraphs in play. Debug overlay can show closed-edge exclusions.

---

## 4. Powerup System

Pipeline: `source → token → temporary effect`.

### Sources (how powerups are enabled/released)

1. **`?` box (Mario-style)** — solid block; hit from below while jumping (head-bump) or strike with an attack to pop it. Themed variants: Kong toy, picnic basket, piñata, treat jar, mailbox, birdhouse. Place slightly off main routes or near hazards so collecting is a route/risk decision.
2. **Popped token** — the box releases a bouncing/rolling pickup token that auto-collects on touch. Reuses the loose-item physics from `Objective`; lets the token drop, roll, or be chased; keeps the box as a trigger rather than the reward. Can be instant-grant if a box is in a tight corridor.
3. **Attackable containers / piñatas** — break under melee/ranged hits and burst a token; simplest box variant if head-bump underside collision is fiddly.
4. **Triggered dispensers** — pressure plate, bark-charged vending machine, or channel-driven treat jar releases a token; ties powerups into the same switch system.
5. **Risk/reward drops** — defeating or hitting carriers/stealers, or filling a small combo/disruption meter, spawns a token; delivery can spawn one at the doghouse as a comeback reward.
6. **Sniff-spotted buried tokens** — holding foresight/sniff reveals buried powerup spots; dig/interact to unearth. Reuses the foresight key and rewards exploration.

### Activation models (how abilities turn on)

- **Auto-timed on pickup (baseline recommendation):** collect token → ability active immediately for N seconds; HUD chip + countdown bar. Simple, supports speed and combat seamlessly, no extra key.
- **Stored single-slot + use key:** pickup goes to a HUD slot; press a dedicated key (e.g., `X`/`Shift`; remap debug archetype cycling to free `Q`/`E`) to consume it. Adds tactical timing ("save Zoomies for the escape, use Ranged to knock the bone loose from afar") at the cost of UI + input complexity.
- **Charge meter:** sources add charge; spend charge on abilities. Could unify with bark charge if desired, or stay separate.
- **Hybrid:** common timers auto-activate (Super Speed); rare/strong tokens go to a stored slot (Ranged burst, Decoy). Good path if we want both immediacy and choice.

### Effect candidates

- **Ranged unlock / upgrade:** grants a projectile attack to melee archetypes; for already-ranged archetypes, upgrades damage/cooldown/multishot for the duration. Enables shooting switches, carriers, and stealers at range.
- **Super speed (Zoomies):** move-speed multiplier for ~6–8s; offsets the 0.9× carry slow; optional small jump boost. Great for escaping stealers and closing on carriers.
- **Later:** bark charge rate / extra echo, fetch magnet (pulls loose bone), one-hit carry shield, slow-fall/bubble jump, decoy token, treat trail.

### Rules, balance, and UX

- Explicit stacking policy: refresh timer vs extend vs queue; carry slow and speed powerup multiply.
- Timers/effects clear on player death and level reset. HUD chips with icon + countdown bar; audio/visual pickup and expiry cue.
- Boxes: choose reusable-with-cooldown or single-use-per-attempt (reset with `R`); deterministic vs roulette type; editor-placeable and saved.
- Powerups should create windows, not dominate the loop: keep them temporary, place sources in contested/hazardous spots, and tie at least some to disruption/baiting so the planning spine stays central.
- Keep the input map small: suggested playing keys are `E` interact, hold/release bark (`Q` or right mouse), attack (`J`/left mouse), `F` foresight; powerup use key only if using the stored-slot model.

---

## 5. Example Set Pieces / Synergies

- **Echo gate funnel:** carrier flees along foresight path toward right exit; player charges bark aimed down the lane to repel it left, while a pressure plate or lever closes the right gate. Forced into a spike trap or a dead end with no `STEAL` targets nearby.
- **Carrier-triggered lane:** pressure plate sits on the carrier's best keep-away approach; plate rotates a bounce pad that launches the carrier into a hazard; spike contact drops the bone for the player's 0.45s window.
- **Bark-activated dispenser:** charge bark on a treat machine near the doghouse to pop a Zoomies token; use speed to outrun stealers while carrying.
- **Bone-on-plate bait:** drop bone onto a plate to open a gate; enemy within 300px enters `STEAL`, takes the bone, gate closes behind it, cutting it off from its escape route.
- **Mario box ambush:** box sits over spikes; hit it from below, token pops toward the safe side while the carrier is baited into the hazard side.

---

## 6. Suggested Implementation Slices

1. **Bark echo + threat zones:** charge/release state, expanding fading rings, generalised threat list in nav keep-away scoring, echo sensor trigger, sound/FX placeholder. (Also remap archetype debug cycling if reusing `Q`/`E`.)
2. **Channel switch core + interact/attack/plate triggers:** actuator state, channel wiring, editor tool + serialization, gate + spike trap + redirectable bounce pad, world-level nav avoidance for closed gates.
3. **Powerup pipeline + `?` box:** box object (hit/attack), popped token reusing item physics, auto-timed Ranged and Super Speed, HUD timer chips, editor placement + save data.
4. **Follow-ons:** delayed/pulse timings, tripwires, momentum targets, stored-slot activation, extra powerups, echo reflections, bone-on-plate interactions.

---

## 7. Open Questions

- Powerups: auto-timed on pickup, stored slot + use key, or hybrid for the first pass?
- Boxes: reusable-with-cooldown vs single-use per attempt? Deterministic contents vs roulette?
- Bark echoes and switches: share one charge/cooldown resource or keep independent?
- Channels from day one (multi-device wiring in editor) or first pass one-switch-one-actuator with a channel field ready?
- Which actuators are in the first slice: all three (gate, spike trap, bounce pad) or gate + bounce pad first?
- Should `E` become interact and move archetype cycling off `Q/E/Tab`, and should bark be `Q` hold or right mouse?
