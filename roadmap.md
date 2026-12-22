# Roadmap

## Current design direction
- Bone heist platformer: recover the stolen bone and carry it to the doghouse.
- Strategic levels make enemy position the lock: herd with bark, goad with a squeak toy, catch with a net.
- Tough guards make fighting slow and unreliable without banning combat.

## Implemented
- Squeak-toy lure (`G`) with `INVESTIGATE` AI, limited uses, cooldown, and expiry.
- Catch-net channel device: holds enemies while active, keeps them weighing pressure plates, releases when off, and drops a captured carrier's bone.
- Sturdy guard profile (`guard` flag) with high health and reduced attack damage/knockback; bark and lures still move guards.
- Post guards (`anchored` flag) that hold their patrol position until lured or bark-scared away.
- Built-in strategic levels: Bait and Weight, Heel, Off the Post, Fetch and Run, Bone Bait, Echo Snare, Doorbell (multi-hop lure relay onto a remote pulse plate), Night Watch (doorbell break-in, then bait watchmen onto a netted door plate before arming), Catapult Heist (lure enemies across armed bounce pads to catapult them into a caged plate cup), and the five-act showcase The Great Backyard Heist.
- Branching escape level: Forked Yard (decoy lure on the ground route or sight-sentry catwalk climb above).
- No-jump traversal showcase: Spring Circuit (three lever-armed bounce pads form a climb-and-return circuit with midair steering).
- Headless tests for lure, net/plate latching, guard resistance, serialization, and intended-solution captures.
- Autoplayer strategy support for luring guards onto netted plates, bark-pushing guards, the lever-armed escape net, two-channel plate/separately-armed-net locks (STEAL bone-bait and echo-sensor bark snare), decoy lure throws while carrying the bone, multi-hop bounce-pad route planning with predicted landings and midair steering (including a no-jump player), and enemy catapults (predicting an enemy's launch to press an unreachable plate or trap a chaser, kiting chasers across pads).

- Boss levels: a reusable boss brain (`src/boss.lua`, tuned in `data/bosses.lua`) and four fights: The Charger (crash it into stumps), The Leaper (land it on springs), The Burrower (shut the lid on its hole) and The Swooper (put a hedgehog in its path). Each is tired out, netted in its lair, then outrun on the way home.

## Next
- Playtest the four bosses by hand (dodge timing, puff counts, how tense each escape is) before building more.
- Playtest the four strategic levels by hand and tune guard health, lure lifetime/range, and net sizes.
- Surface lure/guard settings more clearly in the editor UI (values currently round-trip through level data; net geometry/channel are editable).
- Add new puzzle topologies one at a time, each with its own intended-solution assertions and autoplayer support.

## Later presentation
- Particle effects
- Sound effects
- Spritesheet animations

## Excluded from the current direction
- Power-ups, Mario-style boxes, and temporary ability unlocks
- Mayhem/Notoriety meters and prop-chain physics
- Alternate genres and modes

## Ideas to revisit
Discussed and set aside while boss levels are the focus. None of these is committed.

- **Befriending creatures.** Sniff out hidden biscuits with a bark, then feed a creature that is netted, distracted by the toy or startled; it follows you home once the bone is delivered. Feeding a netted boss could win it over too. *Appeal:* the enemies become the thing you collect. *Open:* a fed creature must keep behaving normally so puzzles can't be skipped.
- **Walkable yard hub.** Won-over creatures and the family's stolen keepsakes gather in a yard you walk around to pick levels. *Open:* pathfinding cost with many residents.
- **Paw prints, tricks and chapters.** Per-level goals (bone home, friend made, a level-specific trick) that open boss levels in story order. Levels stay fixed and authored. *Open:* story, names and thresholds.
- **Saved progress.** Needed by all of the above. *Open:* whether the web build keeps saves across a reload.
- **The Ringleader.** A final boss mixing the other four. *Open:* match all bosses to the existing artwork; decide after playtesting which habits are worth repeating.
- **Boss artwork, sound and animation.** Artwork exists in another repo. Boss size and hit areas are data, so it can be added without changing the fight.
- **Endless play.** Zoomies (bone keep-away in the yard with befriended creatures), Night Prowl (a run through cleared levels with stacking twists), or boss rematches. *Open:* which one stays fun; rematches fit the current focus best.
- **Collars.** Equippable perks with drawbacks. *Open:* never change toy count or base speed; Doorbell, Night Watch and Catapult Heist depend on them.
