# Phase 12 — Test harness + examples

## Goal
Wire all previous phases into a single entry-point library that installs Roblox globals into the caller's environment, plus a `mock` helper API for writing tests, plus runnable examples. The `mock` table defined here is the **minimal** surface; the full pluggable hook system (drag, timeline, recorder, custom hooks) lives in [Phase 13](phase-13-hooks-api.md) and extends this table.

## Roblox surface
None new — this phase composes the previous phases.

## Files added/changed
- `src/init.luau` — library entry. `require("@self")` returns a function `install(env?)` that injects `game`, `workspace`, `Instance`, `Enum`, `Vector3`, `CFrame`, `Color3`, `UDim`, `UDim2`, `Rect`, `Region3`, `NumberSequence`, `NumberRange`, `ColorSequence`, `task`, `BrickColor`, etc. into `env` (defaults to `getfenv(0)` / `_G`).
- `src/test.luau` — exposes `mock` table:
  - `mock.install(opts?)` — same as `init.install` but with mock-only overrides (e.g. `{ mode = "client" | "server", autoStartLoop = false }`).
  - `mock.reset()` — wipe every service, re-instantiate `game`, clear connections, reset DataStore, reset Players, reset time. Lets each test start clean.
  - `mock.runFrames(n, dt?)` — call `scheduler.step(dt)` `n` times. Default `dt = 1/60`.
  - `mock.advanceTime(seconds)` — equivalent to `runFrames(ceil(seconds/dt), dt)`; also advances any `task.delay` timers.
  - `mock.shutdown()` — invoke all `BindToClose` callbacks then `mock.reset()`.
  - `mock.players.add(opts)` — wrapper for `Players:_AddMockPlayer`.
  - `mock.players.remove(player)`.
  - `mock.input.press(keyCode)`, `.release(keyCode)`, `.click(x,y)`, `.move(x,y)`.
  - `mock.context(name)` — returns a fresh server- or client-side world for dual-context Remote tests; see Phase 10.
  - `mock.http.setHandler(fn)` — wires `HttpService` test responses.
  - `mock.expect(signal).toFire(args?)` / `.notToFire()` — small matcher built on Phase 1 signals; used in tests.
- `examples/heartbeat_counter.luau` — connects to `Heartbeat`, runs N frames, asserts count.
- `examples/touched.luau` — two parts overlap; assert `Touched` fires.
- `examples/remote_round_trip.luau` — `RemoteFunction:InvokeServer` round trip.
- `examples/tween.luau` — TweenService animating a part's Position.
- `examples/players_join.luau` — `PlayerAdded`/`PlayerRemoving`, character load.
- `scripts/test.sh` — `mise x -- zune test tests/`.
- `tests/integration/` — cross-phase smoke tests using only the public `mock` API.
- `tests/README.md` — how to write a new test (`require("@self/test")`, use `mock.reset` in `beforeEach`).

## Design notes
- **Single `install` call** is the public entry: `local install = require("@self"); install(_G); local mock = require("@self/test")`. Tests then read Roblox-flavoured code as if running in Studio.
- **Globals injection** is opt-in — power users can `require` the library without polluting `_G`.
- **`mock.reset` semantics**: must clear every signal connection across every instance, drop all DataStore data, clear DataModel children except built-in services, reset `RunService` mode flags to defaults. Each phase exposes a `_reset()` internal that this calls.
- **Determinism**: the harness defaults to **manual stepping** (`autoStartLoop = false`) so tests never depend on wall-clock time. `mock.runFrames` is the only way frames advance.
- **`task.delay` advancement** under manual stepping: the harness owns a min-heap of pending delays keyed by virtual time; `runFrames(n, dt)` advances virtual time by `n*dt` and resumes ready timers in order. This requires a `task` shim that intercepts `task.delay`/`task.wait` when manual stepping is enabled — implemented as a thin wrapper around Zune's `task`.
- **`mock.expect`** is a tiny matcher (not a full Jest port). Tests can equally use Zune's `testing` assertions directly.
- **Dual contexts**: `mock.context("server")` and `mock.context("client", { player = ... })` return objects with their own `game`/`workspace` aliases and a shared boundary (Phase 10). A test that exercises a Remote uses both.

## Dependencies
- All previous phases (0–11).

## Acceptance tests (integration)
- `tests/integration/full_install_test.luau`: `install(_G)`; `game:GetService("RunService").Heartbeat:Connect(...)`; `mock.runFrames(3)`; handler ran 3 times.
- `tests/integration/touched_full_test.luau`: create two parts, move to overlap, `runFrames(1)`, assert `Touched` fired.
- `tests/integration/remote_dual_context_test.luau`: dual contexts; server fires `RemoteEvent:FireAllClients`; client receives on `OnClientEvent` after `runFrames(1)` on both sides.
- `tests/integration/reset_test.luau`: build a scene, `mock.reset()`, assert `workspace:GetChildren() == {}` and all signal counts back to zero.
- `tests/integration/examples_test.luau`: run every file in `examples/`; each must complete without error.
- `bash scripts/test.sh` runs the full suite green.

## Out of scope
- Hot-reloading test files.
- Coverage reporting.
- Snapshot testing of the Instance tree.
- Plugin system for third parties to register custom Roblox classes (could be added later via the Phase 2 class registry).
- Continuous-integration config files (GitHub Actions) — separate follow-up.
