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

## Test / verify
- Headless test runner (plain Lua assertions, exit code 1 on failure):
  ```sh
  /Applications/love.app/Contents/MacOS/love tests
  ```
  Covers setup objective defaults/serialization, editor goal helpers, carrier attach/flee, damage drops, pickup delays, player carry slow, delivery win, legacy/disabled fallback, hazard drops, water/OOB recovery, keep-away nav scoring.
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
- `src/archetypes.lua` — 8 archetypes = movement (`walk`, `jump`, `walk_jump`, `fly`) x attack (`melee`, `ranged`).
- `src/actor.lua` — movement/physics per archetype, wall/coyote/double jump, carrying platforms, attack triggering, drawing.
- `src/collision.lua` — tile/platform collision, step-up, LOS, raycast, actor overlap resolution.
- `src/navgraph.lua` — baked traversal graph (ground/wall/air/platform nodes; walk/hop/drop/jump/double_jump/wall_jump/fly edges), A*, vantage/evade/keep-away node scoring, live platform edges.
- `src/ai.lua` — enemy FSM (`CHASE`/`VANTAGE`/`EVADE`/`PATROL`/`RETURN`/`KEEP_AWAY`/`STEAL`), path following, projectile dodging, aim lead, separation, edge-failure blacklisting.
- `src/combat.lua` — projectiles + melee hitboxes, damage/knockback, team filtering, `target.onDamaged` hook.
- `src/objective.lua` — bone keep-away state machine: carrier attach, loose-bone physics, pickup delays, doghouse delivery, recovery guardrails, foresight path cache, drawing.
- `src/tilemap.lua` — tile definitions, layout parsing, ASCII layouts (`.#_-^~|=`).
- `src/platforms.lua` — glide and pendulum platforms with per-frame deltas.
- `src/hazards.lua` — bounce pads, spikes, water (buoyancy + surface simulation, `isPointInWater`).
- `src/decor.lua` — parallax background/midground/foreground decor.
- `src/levels.lua` — level save/load (Lua table serialization via `love.filesystem`).
- `tests/` — headless LÖVE test app (`tests/conf.lua` disables window/graphics; `tests/main.lua` runner).
- `docs/` — design ideation; `roadmap.md` — planned features.

## Architecture notes
- Geometry flow: `setup` edits mark level dirty -> `refreshGeometryFromSetup()` recreates tilemap/platforms/hazards/decor and sets `navgraphDirty` -> `ensureNavgraph()` rebuilds `NavGraph`. Rebuild after any tilemap/platform edit.
- Frame order in `main.lua:love.update`: `hazards:applyWater(actors)` -> player update -> enemy AI/movement (`AI:update(..., objective)`) -> actor overlap resolution -> `hazards:applyContacts` -> `hazards:update` -> `combat:update` -> `objective:update` -> camera.
- Objective/win rules: `setup.objective = { enabled = true, carrierIndex = 1, doghouse = { tx, ty } }` (defaults to player spawn tile, enabled by default for legacy saves). `Objective:bind(player, enemies, tilemap, platforms, navgraph)` attaches the bone to the chosen enemy (`KEEP_AWAY`, `carrier` flag on AI). Any `Combat.applyDamage` on the holder calls `onDamaged` -> drops bone; spikes/water damage use the same path. Loose bone reuses `Collision.resolveTilemap` on a small actor-shaped table; pickup delays (`PICKUP_DELAY` 0.45s, enemy regrab 0.95s); nearby enemies (within `AI.STEAL_RADIUS` 300px) break off into `STEAL` and path to the loose bone, entering `KEEP_AWAY` once they grab it; submerged bone respawns after 2.5s, unreachable/resting bone after 6s. Player carrying sets `player.speedMul = 0.9`; delivering at the doghouse wins (`BONE RECOVERED`). When disabled or no enemies exist, objective stays `disabled` and the legacy clear-all win condition applies.
- Foresight: holding `F` draws the carrier's cached flee path (`objective.foresightPath`, refreshed from `carrier.ai.path`).
- Archetype stats are cloned per actor in `Actor:setArchetype`; never mutate shared `Archetypes.MOVEMENT`/`ATTACK`. Stat overrides support only `maxHp`, `moveSpeed`, `damage`, `cooldown`, `projectileSpeed`.
- Navgraph includes live platform nodes; `navgraph:updatePlatforms(dt)` refreshes platform edge adjacency every 0.2s while geometry is clean.
- Tile IDs: 0 empty, 1 full, 2 step_half, 3 ledge, 4 step_qtr, 5 step_3qtr, 6 pillar, 7 one-way. Layouts are string rows; `Tilemap.validateLayout` bounds: 3–240 cols, 3–120 rows.
- Levels save to LÖVE save dir (`levels/<name>.lua`), not the repo. On macOS: `~/Library/Application Support/LOVE/traversal_ai_platformer/levels/`.
- `conf.lua` disables `audio`/`sound`; enable those modules before using `love.audio`.
- Fixed HUD regions: top strip y≈0–32, bottom archetype bar y≈704–720; play camera subtracts 16px HUD height.

## Controls
- Menu: `W/S` or `Up/Down` select, `Enter/Space` play, mouse click entries.
- Playing: `A/D` or arrows move, `W/Up/Space` jump, `J/Return/Left click` attack, mouse aim. `R` reset, `C` editor, `F2` spawn random enemy, `Q/E/Tab` cycle archetype, `1–8` pick archetype, `F1/V` debug navgraph, `L` toggle state labels, hold `F` foresight (carrier flee path).
- Editor: `Left/Right/Up/Down` pan, right-drag pan; `A` actors, `T` tiles, `P` platforms, `H` hazards, `G` decor, `O` goal/objective. `[`/`]` cycle brush/selection, `-`/`=` adjust fields, `Delete/Backspace` remove, `1–8` archetype (actors) or decor layer (decor), `Q/E/Tab` cycle archetype (actors), `X` clear enemies (actors), `D` reset defaults, `S` save prompt, `M` menu, `Enter/Space` start level, `Esc` deselect. Goal tool: LMB/drag moves the doghouse tile, RMB resets it to player spawn, `[`/`]` cycles the bone-carrier enemy, `E` toggles objective on/off.

## Packaging
```sh
zip -9 -qr dist/enemies.love main.lua conf.lua src -x '*.DS_Store'
cp dist/enemies.love dist/Enemies.app/Contents/Resources/enemies.love
```
`dist/Enemies.app` is the macOS LÖVE wrapper containing `Contents/MacOS/love`.
