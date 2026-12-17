# AGENTS.md

## Overview
- LÖVE 11.5 (LuaJIT) 2D platformer: "2D Platformer — Traversal & Tactical AI Showcase".
- Pure Lua, no build step, no third-party dependencies.
- Theme direction: pet dog vs. woodland creatures (see docs). Art/design docs live in `docs/`.

## Run
LÖVE 11.5 is installed at `/Applications/love.app` (no `love` on PATH):
```sh
/Applications/love.app/Contents/MacOS/love .
```
Or `love .` if LÖVE is on your PATH. Window is fixed 1280x720 (`conf.lua`).

Run an automated playthrough of every built-in level in a normal (non-headless) window:
```sh
./scripts/run_playthroughs.sh
# optional faster stepping: ./scripts/run_playthroughs.sh --autoplay-speed 4
```
The script launches the game with `--autoplay-all`; `main.lua` plays each built-in level with the autoplayer, prints `AUTO_PLAY_RESULT ...` lines and a final `AUTO_PLAY_SUMMARY`, and exits nonzero if any level fails or times out (60s). The same autoplayer powers the menu `Auto` button per level and the `A` shortcut; press `Esc` during a single auto playthrough to hand control back to the player.

## Test / verify
- Headless test runner (plain Lua assertions, exit code 1 on failure):
  ```sh
  /Applications/love.app/Contents/MacOS/love tests
  ```
  Covers setup objective/device defaults/serialization, editor goal helpers, carrier attach/flee, damage drops, pickup delays, player carry slow, delivery win, legacy/disabled fallback, hazard/channel/switch drops, gates + nav exclusion, inverted gates, timed pulse triggers, spike traps, redirectable bounce pads, bark echoes + threat zones + echo sensors, sight-based patrol aggro, water/OOB recovery, keep-away nav scoring, and **automated playthroughs of every built-in level** (asserts a real input-driven bot wins each level within 60s, keeps ≥20% health, and uses required latched channels).
- No linter or typechecker yet. Verify UI changes with the game or the screenshot harness recipe below.
- No system `lua`/`luac`/`luarocks` available; syntax/runtime errors surface in the LÖVE terminal output.
- Smoke checklist: menu opens, Enter starts default level, move/jump/attack work, `F1`/`V` shows navgraph + AI paths, `C` opens the editor, `R` resets; default level: enemy carries bone and flees (`KEEP_AWAY`), hit carrier to drop bone, `F` shows flee path, grab bone (player slowed), reach doghouse to win.
- `dist/` holds packaged builds and is not updated automatically when source changes.

### Headless testing (verified in LÖVE 11.5)
- LÖVE has no `--headless` flag, but a test-only `conf.lua` can disable the window and graphics modules:
  ```lua
  function love.conf(t)
      t.identity = "enemies_tests"
      t.modules.window = false
      t.modules.graphics = false
      t.modules.audio = false
      t.modules.sound = false
      t.modules.joystick = false
      t.modules.physics = false
  end
  ```
- Run a test app with `/Applications/love.app/Contents/MacOS/love <testdir>`. `love.load(arg)` receives custom args (e.g. `--test`). `love.math`, `love.timer`, `love.event`, `love.filesystem`, `love.data` stay available.
- Uncaught errors print a traceback and exit with code 1; `os.exit(n)` / `love.event.quit(n)` propagate exit codes. Use exit code 1 on test failure in CI.
- Test the simulation modules directly (`tilemap`, `collision`, `navgraph`, `platforms`, `hazards`, `combat`, `archetypes`, `actor`, `ai`, `levels`); confirmed loadable and runnable headlessly via `package.path = repoRoot .. "/?.lua;" .. package.path`. `main.lua` itself is not headless-safe (calls `love.graphics` in `love.load`/draw).
- `src/setup.lua` is UI/editor-heavy; test it only via the real game or with graphics enabled.
- Graphics/rendering tests cannot run headless on macOS: `SDL_VIDEODRIVER=dummy` fails with "Could not set window mode" (dummy driver has no OpenGL); LÖVE's own suite uses Xvfb on Linux. macOS needs a real display for graphics.
- LÖVE's own test suite (`testing/`) runs like a game: `love path/to/testing` with `--all`, `--modules a,b`, `--method module method`. For assertions, prefer a zero-dependency in-engine Lua runner (`pcall` + `print` + `os.exit`) since no system Lua is installed; `busted`/`luaunit` work only if Lua + luarocks are installed separately.

### Automated playthrough testing (verified in LÖVE 11.5)
- Built-in levels must be playable, not just valid: every level in `data/levels.lua` (15 now, including four strategic levels) is driven end-to-end by a scripted player through the real simulation modules at 60 fps. The playthrough test prints one summary line per level (`PLAY <id> WON t=.. hp=.. enemiesLeft=.. latched=[..] drops=.. captures=..`) and fails on defeat/timeout, low final health (<20% max), missing required gate channels or active channels, or too few captures. Examples: `zoo_features` lever A; `puzzle_bone_vault` lever A + echo sensor B; `puzzle_lockstep` ratchet levers A+B; `puzzle_echo_relay` dual bark resonance A+B plus attack switch D; `escape_lockdown` shutter levers A–D; `strategy_bait_and_weight` active plate channel A + 1 capture; `strategy_heel` active A + 1 capture; `strategy_off_the_post` active A/B + lever B latched + 1 capture; `strategy_fetch_and_run` active A + lever A + 2 captures.
- Two reusable headless modules exist for this:
  - `src/sim.lua` (`Sim.new(data, opts)`, `Sim:step(dt, intent)`) builds the world exactly like `main.lua` start-up (setup data, tilemap/platforms/hazards/decor-free, enemy patrol boxes, navgraph, player, enemies, objective, bark, combat) and steps the real frame order: interact -> platforms/navgraph -> water -> player -> bark -> enemies -> actor overlaps -> hazard contacts/update -> combat -> objective. Intent fields mirror player input: `moveX/moveY`, `jumpPressed/jumpHeld`, `dropPressed`, `attackPressed`, `aimX/aimY`, `barkHeld`, `interact`. Keep this order in sync with `main.lua:love.update`; `main.lua` is not headless-safe.
  - `tests/playtest.lua` (`Playtest.run(data, { maxTime=60, seed=12345, dt=1/60, trace=nil })`) contains the autoplayer bot and returns `{ won, defeated, time, hp, maxHp, minHp, enemiesAlive, enemiesTotal, latched, events, log, sim, bot }`. `trace=true` (or a label string) prints once-per-second state (`p`, velocity, grounded, hp, objective holder/bone, mission, focus, device) — use it first when tuning a level or debugging a failed bot run.
- Bot strategy that actually works on these levels (also a good baseline for future levels):
  - Ground-run horizontally toward the current objective (carrier, loose bone, or doghouse) and jump over solid obstacles; jump over active bounce pads and armed spikes before overlapping them, using the air jump if still over one. Avoid relying on long navgraph/moving-platform path following on flat levels: it bounces around platforms and gets shot while airborne. Use navgraph waypoint climbing only when the objective is meaningfully **above** the player and horizontally close (bones knocked onto one-way platforms, carriers perched on towers), and drop through one-way platforms when the target is below.
  - When a gate blocks the objective (direct navgraph path to the goal node is nil), solve the nearest reachable device for a closed gate channel: walk to a lever and interact, stop within charged bark radius of an echo sensor and hold/release the bark, or get line-of-sight and shoot an attack switch. Re-evaluate periodically; don't open gate channels opportunistically near levers (that can activate unwanted bounce pads/spikes).
  - Combat: aim with projectile-travel-time lead and ballistic correction on airborne non-flyers; focus fire one target at a time. Clear a nearby enemy that is close to the loose bone/player before grabbing (kite at ~250–340px while shooting), but cap the clear attempt (~2.5s) because jump-capable enemies dodge repeated shots by jumping and can stall forever. When carrying, keep moving to the doghouse and shoot opportunistically; dodge incoming projectiles by jumping using **relative** velocity (player velocity minus projectile velocity), otherwise shots aimed ahead of a moving player appear to miss your static-position check and still hit. Projectile knockback, spikes, water buoyancy, and always-on bounce pads can launch the player onto high platforms — the bot must re-route from wherever it lands.
- Level findings worth preserving when editing built-ins: `zoo_features` can be won by opening channel A (lever left of first wall) and fighting through; `puzzle_bone_vault` requires opening gate B via the bark echo sensor (bark crosses the gap; no need to stand on it) and gate A via its lever, then carrying back across both; `puzzle_echo_funnel`'s doghouse and carrier start on the same side as the player, so gate A is optional; `puzzle_bounce_lane`'s pillars are jumpable and its bounce/spike are optional; `zoo_traversal` is the noisiest playthrough (tall 5-tile pillars near tx22, always-on bounce pad, flyers/jumpers) and is a good canary for combat/dodge regressions.
- Newest strategic levels: `strategy_bait_and_weight` (lure a sturdy anchored guard onto a netted plate on channel A to hold the gate open; no plates+net=no gate), `strategy_heel` (same lock without a lure: the bot maneuvers to the far side of the guard and bark-pushes it onto the netted plate), `strategy_off_the_post` (anchored guard weighs plate A to close an inverted shutter; pull lever B to arm a net on the far side of its post, then lure the guard into it so A turns off and the guard cannot return), `strategy_fetch_and_run` (lever A opens the gate to the carrier and arms a tall net in the passage; two fast tough guards chase the slowed carrier back through it). Existing lockstep: `puzzle_lockstep` is a ratchet corridor (each lever opens a normal gate ahead and closes an inverted shutter behind; a pulse plate opens the last gate for 5s, and return trip toggles channels back off). `traversal_canopy` is a tall 44x40 climb with solid branches and a walled cup at the top; the carrier stays in the cup, so you must climb to get line of sight. `puzzle_echo_relay` uses bark passing through walls: one charged bark at the A/B sensor pair triggers both (radius/tier positioning), sensor C is a pulse timer embedded in a wall, and attack switch D opens the final gate. `escape_lockdown` starts with the player carrying the bone (`objective.startWithPlayer`) and runs right-to-left through four lever/shutter pairs while pursuers chase. `stealth_hush_hall` has pillars for cover, safe catwalks above ground sentries, and sentries whose patrol `requiresLOS = true` (sight-based aggro with a small hearing radius). All built-ins currently win in 5–37s with the bot, though margins vary; use the summary + trace when tuning stats/enemy placement.
- Keep the playthrough deterministic (`love.math.setRandomSeed` in `Playtest.run` plus `Actor.resetIds()` in `Sim.new` so enemy id parity doesn't leak from earlier tests) so tests are repeatable; reset the seed per level. The whole headless suite (including all fifteen playthroughs) currently runs in ~30s on this machine.
- The reusable harness lives in-repo (`src/sim.lua`, `tests/playtest.lua`) rather than as an editor skill; new levels should add cases to the playthrough test (and expected latched channels when a level's strategy depends on devices) instead of writing bespoke scripts.

### Visual / UI screenshot testing (verified in LÖVE 11.5)
- macOS `screencapture` fails with "could not create image from display" when screen-recording permission is unavailable; use LÖVE's own `love.graphics.captureScreenshot(filename)` instead.
- `captureScreenshot` takes the current 1280x720 frame at end of frame and writes the PNG to the LÖVE save dir, e.g. `~/Library/Application Support/LOVE/traversal_ai_platformer/<filename>`. Call it from `love.draw()` after the normal draw. It needs graphics/window enabled (not headless), but not OS screen-recording permission.
- To avoid modifying the repo, make a temp harness dir containing a symlink `src -> <repo>/src`, copies of `conf.lua` and `main.lua`, and append a driver to the copied `main.lua`:
  - Wrap `love.update`/`love.draw`; track elapsed time in update and fire scheduled steps (e.g. `love.keypressed("return")`, `love.keypressed("c")`, or mutate locals directly like `setup:setTool("tiles")`, `setup.selected = 1`, `setup:openSavePrompt()` — appended code shares the file's locals).
  - Set a pending filename in update, then call `love.graphics.captureScreenshot(name)` once in draw after the original draw.
  - End with `love.event.quit(0)`; check exit code and terminal output for Lua tracebacks.
- Run with `/Applications/love.app/Contents/MacOS/love <harnessdir>` and inspect PNGs with the Read tool (supports images). Example ephemeral harness: `/Users/daniel/Desktop/temp/flutter/opencode/ui_shots` (covers menu, play HUD, defeat banner, editor tools/panels, save prompt). Because `src` is symlinked, repo changes are picked up immediately.

## Project layout
- `main.lua` — orchestrator: modes (`menu`/`setup`/`playing`), camera, input, HUD, update/draw order.
- `conf.lua` — LÖVE config, identity `traversal_ai_platformer`; audio/sound/joystick/physics modules are disabled.
- `src/setup.lua` — level editor and setup state (tiles, actor spawns, platforms, hazards, decor, goal/objective tool, save prompts).
- `src/ui.lua` — shared UI helpers: color palette, cached fonts, panels, buttons, field rows, badges, key hints.
- `src/archetypes.lua` — 8 archetypes = movement (`walk`, `jump`, `walk_jump`, `fly`) x attack (`melee`, `ranged`). Per-spawn `guard` flags mark sturdy guards (high HP, 10% incoming attack damage, 12% attack knockback; bark/lure unaffected); `anchored` holds a guard's post. Both flags round-trip through setup.
- `src/actor.lua` — movement/physics per archetype, wall/coyote/double jump, carrying platforms, attack triggering, drawing.
- `src/collision.lua` — tile/platform collision, step-up, LOS, raycast, actor overlap resolution.
- `src/navgraph.lua` — baked traversal graph (ground/wall/air/platform nodes; walk/hop/drop/jump/double_jump/wall_jump/fly edges), A*, vantage/evade/keep-away node scoring, live platform edges.
- `src/ai.lua` — enemy FSM (`CHASE`/`VANTAGE`/`EVADE`/`PATROL`/`RETURN`/`KEEP_AWAY`/`STEAL`/`INVESTIGATE`), path following, projectile dodging, aim lead, separation, edge-failure blacklisting; patrols with `requiresLOS = true` only acquire targets by sight beyond a close hearing radius. Non-carrier guards acquire an active lure within its notice radius and investigate until it expires or they are damaged/barked; carriers ignore lures. `anchored` guards hold their patrol post and ignore player aggro unless lured or pushed by a bark echo.
- `src/combat.lua` — projectiles + melee hitboxes, damage/knockback, team filtering, `target.onDamaged` hook.
- `src/objective.lua` — bone keep-away state machine: carrier attach, loose-bone physics, pickup delays, doghouse delivery, recovery guardrails, foresight path cache, drawing; `startWithPlayer = true` attaches the bone to the player at bind time (escape/chase levels).
- `src/bark.lua` — charged bark echoes: charge/release, tiered expanding rings, enemy push/steal interrupt, temporary threat zones for keep-away nav scoring, echo-sensor callbacks, drawing.
- `src/lure.lua` — aimed squeak-toy lure (`G`): limited uses, cooldown, arced flight, landing reticle/lifetime, notice radius and drawing; level data `lure = { enabled, uses, cooldown, lifetime, range, noticeRadius, flightSpeed }` rounds-trips through setup.
- `src/sim.lua` — headless simulation harness (`Sim.new(data, opts)`: full world spawn + `Sim:step(dt, intent)` mirroring main's frame order), used by playthrough tests and future level tooling.
- `src/autoplayer.lua` — reusable input-driven autoplayer bot (`Autoplayer.new(sim)` -> `bot:update(dt)` returning player intent) used by `tests/playtest.lua`, the menu Auto button, and the non-headless all-levels runner.
- `src/tilemap.lua` — tile definitions, layout parsing, ASCII layouts (`.#_-^~|=`).
- `src/platforms.lua` — glide and pendulum platforms with per-frame deltas.
- `src/hazards.lua` — hazards + switchable devices: bounce pads (legacy or channel-redirected active angle), spikes (legacy or channel-gated trap with telegraph), water (buoyancy + surface simulation, `isPointInWater`), gates (dynamic solids synced to `tilemap.dynamicSolids`, nav exclusion; `invert = true` starts open and closes when its channel is active — used for shutters/ratchets), catch nets (channel-active rectangle that holds enemy actors, keeps captured enemies weighing plates, releases when off, and invokes the bone-drop hook for captured carriers), triggers (lever via `E`, momentary pressure plate that weighs all living actors including captured enemies, bark echo sensor, player-attack target switch; any trigger with `pulse > 0` activates its channel for that many seconds instead of latching, and a pulse plate lingers after release), channels `A–D` (`latched OR plate OR active pulse`), `syncSolids`, geometry-change flag.
- `src/decor.lua` — parallax background/midground/foreground decor.
- `src/levels.lua` — level save/load (Lua table serialization via `love.filesystem`) plus built-in example lookup from `data/levels.lua`.
- `data/levels.lua` — built-in example levels (feature/traversal/device zoos + strategic puzzle maps); loaded into the menu as `BUILT-IN` entries, saved levels remain under the LÖVE save dir.
- `tests/` — headless LÖVE test app (`tests/conf.lua` disables window/graphics; `tests/main.lua` runner; `tests/playtest.lua` `Playtest.run` harness using `src/autoplayer.lua`).
- `scripts/run_playthroughs.sh` — launches the real game windowed with `--autoplay-all` to play every built-in level with the autoplayer and report pass/fail.
- `docs/design.md` — current design direction (bone retrieval, herd/goad/catch, lure/net/tough guards, strategic level rules); `roadmap.md` — implemented and planned features.

## Architecture notes
- Geometry flow: `setup` edits mark level dirty -> `refreshGeometryFromSetup()` recreates tilemap/platforms/hazards/decor and sets `navgraphDirty` -> `ensureNavgraph()` rebuilds `NavGraph`. Rebuild after any tilemap/platform edit. Whenever navgraph is rebuilt, refresh references held elsewhere: `enemy.ai.navgraph` and `objective.navgraph` (both `main.lua:ensureNavgraph` and `src/sim.lua:rebuildNavgraph` do this so AI/objective use newly opened gate routes).
- Frame order in `main.lua:love.update`: `hazards:applyWater(actors)` -> player update -> lure update -> bark update -> enemy AI/movement (`AI:update(..., objective, threats, lure)`) -> actor overlap resolution -> `hazards:applyContacts` (plates, net capture, attack switches, bounce/spikes) -> `hazards:update` -> `combat:update` -> `objective:update` -> camera. `src/sim.lua` mirrors this order (plus platforms/navgraph and `interact` intent) for headless playthroughs; update both if the order changes. Captured enemies skip AI/movement and stay fixed, but still register on plates and in the actors list.
- Switch/device rules: channels are `A–D` (`Hazards.CHANNELS`). Levers (`interact`/`E`), echo sensors and attack switches toggle a channel's latched bit; plates contribute momentarily while weighted by any living actor, including captured enemies (`latched OR plate`). Nets capture enemy actors inside their rectangle while their channel is on, hold them (no AI/movement/attacks) and release them when the channel goes off; capturing a carrier calls its damage/drop hook. A net and plate on the same channel ratchet: the captured enemy keeps the plate pressed and the net active. Gates are closed when their channel is off and become solid via `tilemap.dynamicSolids` (main calls `hazards:syncSolids(tilemap)` and rebuilds navgraph on `consumeGeometryChanged`); closing on a living actor is refused. Spike traps with a channel telegraph (`TELEGRAPH_TIME` 0.35s) before damaging and are harmless while off; bounce pads with a channel only launch while on and smoothly rotate from `angle` to `redirectAngle`. Legacy bounce/spike configs with empty `channel` stay always active. Editor: `H` tool has add buttons for all devices including Net; `Channel` field cycles None/A/B/C/D; net fields expose Width/Height/Channel; bounce also exposes `Active Angle`. Lure config and guard/anchored flags are authored in level data and preserved on save; the editor UI does not yet expose them.
- Objective/win rules: `setup.objective = { enabled = true, carrierIndex = 1, doghouse = { tx, ty } }` (defaults to player spawn tile, enabled by default for legacy saves). `Objective:bind(player, enemies, tilemap, platforms, navgraph)` attaches the bone to the chosen enemy (`KEEP_AWAY`, `carrier` flag on AI). Any `Combat.applyDamage` on the holder calls `onDamaged` -> drops bone; spikes/water damage use the same path. Loose bone reuses `Collision.resolveTilemap` on a small actor-shaped table; pickup delays (`PICKUP_DELAY` 0.45s, enemy regrab 0.95s); nearby enemies (within `AI.STEAL_RADIUS` 300px) break off into `STEAL` and path to the loose bone, entering `KEEP_AWAY` once they grab it; submerged bone respawns after 2.5s, unreachable/resting bone after 6s. Player carrying sets `player.speedMul = 0.9`; delivering at the doghouse wins (`BONE RECOVERED`). When disabled or no enemies exist, objective stays `disabled` and the legacy clear-all win condition applies.
- Foresight: holding `F` draws the carrier's cached flee path (`objective.foresightPath`, refreshed from `carrier.ai.path`).
- Archetype stats are cloned per actor in `Actor:setArchetype`; never mutate shared `Archetypes.MOVEMENT`/`ATTACK`. Stat overrides support only `maxHp`, `moveSpeed`, `damage`, `cooldown`, `projectileSpeed`.
- Navgraph includes live platform nodes; `navgraph:updatePlatforms(dt)` refreshes platform edge adjacency every 0.2s while geometry is clean.
- Tile IDs: 0 empty, 1 full, 2 step_half, 3 ledge, 4 step_qtr, 5 step_3qtr, 6 pillar, 7 one-way. Layouts are string rows; `Tilemap.validateLayout` bounds: 3–240 cols, 3–120 rows.
- Levels save to LÖVE save dir (`levels/<name>.lua`), not the repo. On macOS: `~/Library/Application Support/LOVE/traversal_ai_platformer/levels/`.
- `conf.lua` disables `audio`/`sound`; enable those modules before using `love.audio`.
- Fixed HUD regions: top strip y≈0–32, bottom archetype bar y≈704–720; play camera subtracts 16px HUD height.

## Controls
- Menu: `W/S` or `Up/Down` select, `Enter/Space` play, `A` or the green `Auto` button runs an auto playthrough of the selected level, mouse click entries. Saved rows also have `Del`; built-in rows cannot be deleted.
- Playing: `A/D` or arrows move, `W/Up/Space` jump, `J/Return/Left click` attack, mouse aim. Hold/release `Q` or right mouse to charge and bark an echo; `G` throws the squeak-toy lure toward the cursor when the level provides one; `E` interacts with nearby levers. `R` reset, `C` editor, `F2` spawn random enemy, `[`/`]`/`Tab` cycle archetype, `1–8` pick archetype, `F1/V` debug navgraph, `L` toggle state labels, hold `F` foresight (carrier flee path). During a menu-started auto playthrough, `Esc` stops autoplay and returns control; `R` restarts the level with the bot still active.
- Menu: `W/S` or `Up/Down` select, `Enter/Space` play, mouse click entries; list scrolls when longer than the visible slots, and saved (`SAVED`) entries have a `Del` button / `Delete`/`Backspace` key to remove them. Built-in entries cannot be deleted.
- Editor: `Left/Right/Up/Down` pan, right-drag pan; `A` actors, `T` tiles, `P` platforms, `H` hazards/devices, `G` decor, `O` goal/objective. `[`/`]` cycle brush/selection, `-`/`=` adjust fields, `Delete/Backspace` remove, `1–8` archetype (actors) or decor layer (decor), `Q/E/Tab` cycle archetype (actors), `X` clear enemies (actors), `D` reset defaults, `S` save prompt, `M` menu, `Enter/Space` start level, `Esc` deselect. Hazard fields include gate Mode (Normal/Inverted) and a Pulse seconds field on triggers/plates. Goal tool: LMB/drag moves the doghouse tile, RMB resets it to player spawn, `[`/`]` cycles the bone-carrier enemy, `B` toggles whether the player starts with the bone, `E` toggles objective on/off.

## Packaging
```sh
zip -9 -qr dist/enemies.love main.lua conf.lua src data -x '*.DS_Store'
cp dist/enemies.love dist/Enemies.app/Contents/Resources/enemies.love
```
`dist/Enemies.app` is the macOS LÖVE wrapper containing `Contents/MacOS/love`.
