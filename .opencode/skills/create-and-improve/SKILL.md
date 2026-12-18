---
name: create-and-improve
description: Adversarial level-design loop for this repo: add a strategic built-in level that the headless playthrough bot cannot beat, verify the failure, improve the autoplayer/sim until it wins, repeat until the puzzle is interesting, then commit and push.
---

# Skill: create-and-improve

Build a new strategic level adversarially. The headless autoplayer in `src/autoplayer.lua` is the adversary: first design a level whose intended solution requires a strategy the bot does not have, prove the bot fails, then generalize the bot/simulation until it solves the level without cheating. Repeat the loop, layering or tightening mechanics until the level feels like a genuinely interesting puzzle. Finish by running the full test suite and committing and pushing the changes.

This skill is for adding built-in levels under `data/levels.lua` and improving the simulation/autoplayer (`src/autoplayer.lua`, `src/sim.lua`, `tests/playtest.lua`, and only when semantics require it, `src/ai.lua`/`src/objective.lua`/`src/hazards.lua`). Do not use it to tune an existing level merely until the current bot passes.

## Usage

Load this skill when asked to create a new built-in level that pushes the puzzle/autoplayer boundary, or to run an adversarial create-and-improve cycle on this repo. Pass the target level id/theme and any intended new verb or lock if the user has one.

## Workflow

### Step 0: Read the current state

1. Run `git status --short` and `git log --oneline -5`. Note any existing uncommitted edits; never discard or overwrite unrelated work.
2. Read:
   - `AGENTS.md` (test commands, level rules, simulation frame order, current playthrough expectations)
   - `docs/design.md` (level design rules: position is the lock, no clean brute-force bypass, readable devices, recoverable failure)
   - `data/levels.lua` (level data shape and recent strategic levels)
   - `src/autoplayer.lua`, `src/sim.lua`, `tests/playtest.lua`, and the playthrough cases in `tests/main.lua` around line ~1137
   - Relevant mechanics in `src/hazards.lua`, `src/ai.lua`, `src/objective.lua`, `src/lure.lua`, `src/bark.lua` as needed.

### Step 1: Design the next level's strategy

Choose one new or deeper strategic idea consistent with the design pillars. Treat "strategy" broadly and creatively: it can be a positioning/manipulation lock, but it can equally be a demanding traversal, a precise timing or routing challenge, a stealth/pursuit problem, a physics or platforming maneuver, a device sequence, an escape under pressure, or any combination the mechanics make possible. The examples above in `docs/design.md` are inspiration, not a menu — invent something that makes the level interesting to solve and to watch.

Design the central challenge first: name the required player sequence and/or enemy behavior that makes the level work, and why the obvious path is not enough. Ensure there is no clean bypass that trivializes it (e.g. simply walking to the bone, shooting the carrier or guards, outrunning pursuers, ignoring the core mechanic). Prefer existing mechanics and level-data tuning over new engine systems, but new mechanics or sim capabilities are fair game when the idea needs them.

### Step 2: Add the level as a built-in

1. Add a new entry at the end of `data/levels.lua` with a clear `id`, menu `name`, and complete `data` table in `Setup:toData()` shape. Use a nearby strategic level as the template and adjust:
   - ASCII tile layout and dimensions
   - player spawn and enemy spawns (archetype, tiles, `guard`, `anchored`, stats overrides)
   - `objective` (carrier index, doghouse tile, optional `startWithPlayer`)
   - `hazards` (gates normal/inverted, channels A–D, levers, plates, echo sensors, attack switches, nets, spikes, bounce pads, pulse timers)
   - `lure` config if the intended solution uses the squeak toy
   - platforms/decor only if needed.

2. Add a playthrough case in `tests/main.lua` (inside `"built-in levels are winnable by an automated playthrough"`):
   - add the level to the expectation list (required latched channels/active channels/captures as appropriate; use `{}` only if the strategy truly requires no device state)
   - add any minimum capture count for a catch/net or goad strategy.

3. Confirm the data is structurally valid and the level loads by inspecting the relevant test expectations and running the headless suite once if useful.

### Step 3: Verify the bot cannot beat the level

Run the headless suite:

```sh
/Applications/love.app/Contents/MacOS/love tests   # macOS
love tests                                         # Linux / LÖVE on PATH
```

The new playthrough case must fail (timeout, defeat, low health, falling short of a traversal/timing requirement, or missing required channels/captures). If the bot already wins, do not proceed by weakening it: make the level's intended challenge harder or genuinely new until the bot fails for the intended reason.

Then debug the failure with `./scripts/trace_level.sh <id>` (add `--every 30` for finer steps, `--max 20` to cut it short). It prints per-second player/mission/device/channel/gate/lure state, every enemy's AI state, events, and the bot's decision log, with no repo edits. Fall back to `Playtest.run(entry.data, { trace = "<id>", ... })` only if you need the test harness itself. Identify the specific capability gap: the bot may lack a combat/puzzle tactic, but it may just as well be unable to execute a tricky traversal, jump timing, platform sequence, stealth route, or precise device timing. Within the test, temporary prints are fine, but remove debug noise before committing.

Record the failure reason in the workflow notes (not necessarily in code). This is the baseline that the next step must overcome.

### Step 4: Improve the simulation/autoplayer to beat the level

Improve capabilities generally, not level-specific hacks:

- `src/autoplayer.lua`: add/generalize the missing capability — whether that is tactical planning (lures, nets, plates, bark, pursuit, channels) or harder movement/traversal execution (precision jumps, timing windows, moving platforms, wall jumps, dodge/stealth routes). General heuristics and planner/search improvements are preferable to scripted per-level sequences.
- `src/sim.lua` / `tests/playtest.lua`: add missing observability/state plumbing or intent fields needed for the strategy, keeping the frame order in sync with `main.lua:love.update` and preserving deterministic seeds/timing.
- Only extend engine modules (`ai.lua`, `objective.lua`, `hazards.lua`, etc.) if the level revealed a real bug or a necessary mechanic gap. Keep changes principled and compatible with existing levels.

Hard rules:

- Never cheat: do not teleport the bot, grant invulnerability/damage, inject bone possession, directly set channels/levers/captures, skip collision/combat, or special-case the new level id in the autoplayer/sim.
- Do not weaken the level to fit the bot during this step. The level's intended challenge and any required channels/captures must remain.
- Keep the bot general and expressive through normal input intents so it also improves or preserves performance on all existing levels.
- Preserve determinism (`love.math.setRandomSeed` per level and `Actor.resetIds()` in `Sim.new`).

Re-run the suite after each meaningful bot change. The new level must pass for the intended reason (required latched/active channels, captures, healthier margin), and all existing tests must stay green.

### Step 5: Adversarially repeat until the level is interesting

Once the bot wins, act as a level designer again and iterate:

1. Ask whether the level is now solvable by an unintended shortcut or trivially (bot or human could brute-force the challenge, skip the intended mechanic, take a much easier route, or stumble through without understanding it). If so, tighten geometry/devices/timing/guards as appropriate.
2. Deepen or combine the challenge in whatever direction keeps it fun and readable: another layer of positioning or combat pressure, a harder traversal or timing sequence, a retreat or chase, a resource/route constraint, a new mechanical twist, etc.
3. Verify the bot now fails again for the new reason, improve the bot/sim generally, rerun the full suite, and check the bot wins under the level's intended constraints (required latched/active channels and captures where relevant) within the max time and ≥20% health.

Each loop should end with: failing test verified → bot/sim improved → passing test verified → all existing levels green. Stop when the level has a clear read, a non-trivial intended challenge (whether puzzle, traversal, timing, stealth, combat, or a blend), real failure/recovery states, and no clean trivial bypass.

Useful verification commands:

```sh
# Headless tests (all modules + every built-in playthrough)
/Applications/love.app/Contents/MacOS/love tests

# Optional real-window autoplay of all built-ins
./scripts/run_playthroughs.sh
```

Tune with `./scripts/trace_level.sh <id>` (or `Playtest.run(entry.data, { trace = "<label>", maxTime = 60, seed = 12345 })`), and inspect the `PLAY ... WON t=... hp=...` summary. Keep playthroughs deterministic and remove temporary trace/debug output before finishing.

### Step 6: Document and commit/push

1. Update `AGENTS.md` and `docs/design.md` where appropriate: built-in level count/list, new strategic level's lesson, expected latched/active channels/captures, and any new bot capability or mechanic notes. Update `roadmap.md` if it tracks implemented levels.
2. Run the full headless suite one final time and confirm all tests pass.
3. Review `git status --short` and `git diff`; ensure no temp harness files, debug prints, or `.DS_Store`/build artifacts are staged.
4. Commit only the intended source/data/test/doc/skill changes with a concise repo-style message, then push the current branch:

```sh
git add <intended files>
git commit -m "<concise message>"
git push
```

If the branch has an upstream, push normally; if not, push to the current branch's appropriate remote or report the blocker to the user. Do not force-push, amend existing commits unless asked, or push secrets.

## Lessons from previous runs

- **A win is not the intended win.** The first passing run often takes a shortcut, e.g. one lure throw held a gate open for the whole round trip. Encode the intended verb in the playthrough expectations (required channels, captures, minimum lure throws via `expectedLureUses` in `tests/main.lua`), and add a small focused test asserting the obvious bypasses fail (see the Doorbell "cannot be pressed solo or rung with a single direct toss" test).
- **Fix shortcuts in the level, not the bot.** Lengthen distances, shorten windows (lure lifetime, plate `pulse`), move posts out of notice/aggro range.
- **Read enemy states in the trace.** Most bot bugs show up as an enemy state the bot didn't expect: a ringer `RETURN`ing during a toy's flight, a guard stopping ~30px short of a toy, an enemy still walking when the bot assumed it had arrived. Check the `e#(x,y STATE)` columns before changing heuristics.
- **Generic bot changes move other levels.** A movement post-pass (e.g. hopping captured enemies) shifts trajectories everywhere, and a shifted trajectory can expose latent engine bugs (a netted enemy picking up a bone). When an unrelated level regresses, trace it before reverting: fix real engine bugs with a focused test (check the test fails without the fix), and make the bot change goal-aware rather than level-aware.
- **Budget resources to make ordering matter.** Limiting lure uses so the wrong order can't be paid for afterwards turns a sequencing idea into a real lock; leave exactly enough slack for one recovery.
- **Seed every sim-driven unit test.** LÖVE seeds `love.math` from the clock, so a focused test that builds a `Sim` without `love.math.setRandomSeed(...)` is flaky (patrols and AI choices vary). Run the suite several times before committing, and check the test command's exit code, not just grepped output.
- **Sweep seeds before calling a level done.** One seed's win can hide a 7/12 level. Run `Playtest.run` over ~12 seeds for each new level (a throwaway harness in the scratchpad is fine) and trace the failing seeds; the fixes this exposes (e.g. kiting a chaser into a trap instead of hoping it wanders in) are usually the real bot improvement.
- **Check movement assumptions against the physics.** Variable jump height (gravity x1.65 while rising without `jumpHeld`) silently shortened every bot bounce launch; a planner that predicts trajectories must hold the inputs the prediction assumes.
- **Big levels: design for humans first, then check fairness.** A geometry flaw the bot hits is often one a player would hit too (a pond bank level with the waterline traps swimmers; a dead-end ledge against a wall; a route reachable only one way strands a dropped bone). Fix those in the level, not the bot. Give multi-act levels `autoplayTimeLimit` in their data rather than squeezing them under 60s.
- **Watch it at speed.** After the headless sweep passes, drive the real game (`autoSpeed`) with the screenshot harness; tests can't tell you whether a set piece reads well on screen.
- **Log bot decisions.** Append to `bot.log` when the bot commits to a plan step (device pick, lure hop) with the relevant positions; `trace_level.sh` prints it.

## Rules

- The adversarial loop is mandatory: create a level the bot cannot solve, prove it, then make the bot genuinely smarter; do not author the bot and level together so the first attempt passes.
- Never modify tests to weaken assertions just to pass; required latched/active channels and capture counts (where the level's intended challenge uses them) must encode the intended solution.
- Never special-case the new level id in production/sim code or give the bot privileged state.
- Keep the frame order and intent semantics aligned with `main.lua:love.update` when changing `src/sim.lua` or `src/autoplayer.lua`.
- Preserve unrelated uncommitted changes.
- Every loop iteration must leave all existing tests green before starting the next tightening.
