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

## Next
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
- Alternate genres, modes, and boss campaigns
