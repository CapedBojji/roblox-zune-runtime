# Phase 5 — RunService + scheduler tick

## Goal
Drive a Roblox-style frame loop on top of Zune's event loop, exposing `RunService` signals (`Heartbeat`, `Stepped`, etc.) so Roblox code that hooks into the frame works unchanged.

## Roblox surface
- `RunService.Heartbeat: RBXScriptSignal` — fires every frame with `(deltaTime: number)`.
- `RunService.Stepped: RBXScriptSignal` — fires every frame with `(time: number, deltaTime: number)`.
- `RunService.RenderStepped: RBXScriptSignal` — client-only; fires only when `IsClient()` is true.
- `RunService.PreSimulation`, `RunService.PostSimulation`, `RunService.PreRender`, `RunService.PostRender` — modern names; aliases over the same dispatch slots.
- `RunService:IsServer() -> boolean`
- `RunService:IsClient() -> boolean`
- `RunService:IsStudio() -> boolean`
- `RunService:IsRunMode() -> boolean`
- `RunService:IsEdit() -> boolean`
- `RunService:BindToRenderStep(name, priority, fn)`
- `RunService:UnbindFromRenderStep(name)`

## Files added/changed
- `src/services/run_service.luau`
- `src/scheduler.luau` — owns the frame loop coroutine, exposes `step(dt)` for manual stepping in tests.
- `tests/phase-05/heartbeat_test.luau`
- `tests/phase-05/stepped_order_test.luau`
- `tests/phase-05/bind_to_render_step_test.luau`
- `tests/phase-05/mode_flags_test.luau`

## Design notes
- **Frame loop** runs in a coroutine started lazily on first `RunService` access. Uses `task.wait(1/60)` to target ~60 fps in "real-time" mode.
- **Manual stepping** for tests: `scheduler.step(dt)` advances one frame synchronously without sleeping. The Phase 12 harness exposes this as `mock.runFrames(n, dt?)`.
- **Frame ordering** (Roblox parity):
  1. `RenderStepped` / bound render-step callbacks (priority asc) — client only.
  2. `Stepped(time, dt)` / `PreSimulation`.
  3. *(physics step — Phase 8 wires Touched into here)*.
  4. `Heartbeat(dt)` / `PostSimulation`.
- **Mode flags** read from env / harness config:
  - `ZUNE_ROBLOX_MODE` ∈ `"server" | "client" | "studio" | "edit"` (default `"server"`).
  - `IsServer`/`IsClient` derived; `IsStudio` true for `studio`; `IsEdit` true for `edit`.
- **`BindToRenderStep`** uses a sorted list keyed by `priority` (lower runs first), stable for ties.
- **No drift correction** — `dt` passed to handlers is the actual coroutine wait result, not a fixed `1/60`. Tests use manual stepping with explicit `dt`.

## Dependencies
- Phase 1 (Signal).
- Phase 2 (Instance).
- Phase 4 (Service registry — RunService registers here).

## Acceptance tests
- `RunService.Heartbeat:Connect(cb)`; `scheduler.step(1/60)` invokes `cb` once with `dt ≈ 1/60`.
- Running 10 manual steps invokes the handler 10 times.
- Order within a frame: `Stepped` fires before `Heartbeat`; `RenderStepped` before `Stepped` (in client mode).
- In server mode, `RenderStepped:Connect` never fires.
- `IsServer`/`IsClient` reflect `ZUNE_ROBLOX_MODE`; flipping the env between test cases works (via harness API, not env mutation mid-process).
- `BindToRenderStep` callbacks run in priority order; `UnbindFromRenderStep` removes them.
- Throwing handler does not stop the loop (Phase 1 error isolation carries through).
- `Heartbeat:Wait()` resumes after the next manual step with the correct `dt`.

## Out of scope
- Real-time frame pacing accuracy — tests use manual stepping.
- Physics simulation (just the *hook point* for Phase 8 is defined here).
- Network replication ticks.
- Variable timestep / fixed timestep modes (always variable).
