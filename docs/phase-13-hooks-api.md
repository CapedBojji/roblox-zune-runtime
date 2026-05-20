# Phase 13 — Pluggable hooks / mock control API

## Goal
Expose a single, ergonomic, pluggable surface that lets test/driver code mutate the simulated world over (virtual) time: advance frames, drag from A→B over N seconds, type text, inject network payloads, register custom services, etc. Make it composable (timelines) and extensible (user-registered hooks).

## Roblox surface
None — pure mock control. All symbols live under `mock` from `require("@self/test")`.

## Files added/changed
- `src/hooks/init.luau` — root `mock.hooks` table, registration API.
- `src/hooks/clock.luau` — `runFrames`, `advanceTime`, `setFrameRate`, `pauseLoop`, `resumeLoop`, `now`.
- `src/hooks/input.luau` — keyboard, mouse, touch, gamepad hooks; drag / swipe / multi-touch composites.
- `src/hooks/players.luau` — add/remove/swap players, simulate chat, character load/death.
- `src/hooks/world.luau` — spawn/move/destroy parts, raycast assertions, touched force-fire.
- `src/hooks/network.luau` — inject `FireServer`/`FireClient`/`InvokeServer`/`InvokeClient` from outside, intercept outbound, record traffic.
- `src/hooks/http.luau` — register URL pattern handlers; record requests.
- `src/hooks/datastore.luau` — seed values, snapshot/restore, force errors / throttling.
- `src/hooks/timeline.luau` — declarative scripted sequences (the "drag from 100→1000 over 2s" surface).
- `src/hooks/recorder.luau` — capture interactions to a replay file; replay them back.
- `src/hooks/registry.luau` — `mock.hooks.register(name, handler)` for user-defined hooks; `mock.hooks.call(name, ...)`.
- `tests/phase-13/*.luau`
- `examples/scripted_drag.luau`, `examples/chat_replay.luau`, `examples/network_injection.luau`.

## API surface — concrete signatures

### Time / scheduler
```lua
mock.runFrames(n: number, dt: number?)        -- step n frames; default dt = 1/60
mock.advanceTime(seconds: number, dt: number?) -- step ceil(seconds/dt) frames, fires task.delay timers
mock.now(): number                            -- virtual time in seconds since reset
mock.setFrameRate(fps: number)                -- changes default dt
mock.pauseLoop() / mock.resumeLoop()          -- toggle automatic ticking (default: paused — manual)
mock.waitForSignal(signal, timeout: number?): ...  -- yield until next fire, returns args
mock.waitFrames(n)                            -- yield-based sugar over runFrames
```

### Input
```lua
mock.input.press(keyCode)                     -- InputBegan
mock.input.release(keyCode)                   -- InputEnded
mock.input.tap(keyCode)                       -- press + release in one frame
mock.input.hold(keyCode, seconds)             -- press, runFrames, release
mock.input.type(text: string, opts?)          -- per-character press/release; opts.cpm or opts.dtPerChar

mock.input.mouseMove(x, y)                    -- snap mouse
mock.input.mouseClick(button, x?, y?)         -- click at current or given location
mock.input.scroll(delta)                      -- wheel
mock.input.drag(opts: {
    from: Vector2, to: Vector2,
    duration: number,         -- seconds
    steps: number?,           -- default ceil(duration*60); intermediate moves
    button: Enum.UserInputType?  -- default MouseButton1
    easing: ((t: number) -> number)?  -- default linear
})

mock.input.touch.start(id: number, pos: Vector2)
mock.input.touch.move(id, pos)
mock.input.touch.end(id)
mock.input.touch.pinch(opts: { centerStart, centerEnd, scaleStart, scaleEnd, duration })

mock.input.gamepad.connect(slot: Enum.UserInputType)
mock.input.gamepad.disconnect(slot)
mock.input.gamepad.button(slot, keyCode, state)
mock.input.gamepad.thumbstick(slot, side, Vector3)
```

`mock.input.drag` is the headline feature: schedules `(steps + 1)` `mouseMove` events spaced by `duration / steps` of virtual time, each followed by `runFrames(1, stepDt)` so `InputChanged` fires at each waypoint. Easing function maps `t ∈ [0,1]` to `[0,1]` for non-linear paths.

### Players
```lua
mock.players.add(opts: { name, userId?, isLocal?, team? }): Player
mock.players.remove(player)
mock.players.chat(player, message)            -- fires Player.Chatted + Chat service signals
mock.players.loadCharacter(player, opts?)
mock.players.killCharacter(player)
mock.players.setLocal(player)                 -- swap LocalPlayer (client mode)
```

### World
```lua
mock.world.spawn(className, props): Instance  -- Instance.new + property apply + Parent=workspace
mock.world.move(part, cframeOrPosition)
mock.world.destroy(instance)
mock.world.touch(partA, partB)                -- force Touched on both, even without overlap
mock.world.untouch(partA, partB)              -- force TouchEnded
mock.world.raycast(origin, direction, params?): RaycastResult?
mock.world.snapshot(): { tree, attrs }        -- shallow tree snapshot for diffing
mock.world.restore(snapshot)
```

### Network
```lua
mock.network.fireServer(remote, ...)          -- as if a client fired
mock.network.fireClient(remote, player, ...)  -- as if server fired
mock.network.invokeServer(remote, ...)        -- blocking
mock.network.tap(remote): { calls = { ... } } -- intercept + record
mock.network.untap(remote)
mock.network.setLatency(seconds)              -- delay all remotes uniformly
mock.network.setDropRate(rate, only: "unreliable" | "all")
```

### HTTP
```lua
mock.http.on(pattern: string, fn(method,url,body,headers) -> { status, body, headers? })
mock.http.recorded(): { { method, url, body, response } }
mock.http.fail(pattern, opts?)                -- force timeout / 5xx
```

### DataStore
```lua
mock.datastore.seed(name, scope, key, value)
mock.datastore.snapshot(): table
mock.datastore.restore(snap)
mock.datastore.failNext(method: "GetAsync"|"SetAsync"|..., error: string)
mock.datastore.setThrottle(opts)              -- simulate budget exhaustion
```

### Timelines (declarative sequencing)
```lua
mock.timeline({
    { at = 0.0, do = function() mock.input.press(Enum.KeyCode.W) end },
    { at = 0.5, do = function() mock.input.release(Enum.KeyCode.W) end },
    { from = 1.0, to = 3.0, do = function(t) part.CFrame = CFrame.new(0, t*10, 0) end },
    { at = 2.0, drag = { from = V2(100,100), to = V2(1000,500), duration = 1.5 } },
    { at = 4.0, fire = { remote = re, args = { "hi" } } },
}):run()
```
- `at`: one-shot at virtual time t.
- `from`/`to`: continuous; `do(t)` called every frame in window with t ∈ [from, to].
- Sugar fields (`drag`, `fire`, `chat`, `spawn`, `destroy`) compile to existing hook calls.
- `:run()` is blocking under manual stepping (yields current coroutine while advancing the clock); returns when timeline completes.

### Recorder / replay
```lua
local rec = mock.recorder.start()
-- ... drive scenario ...
local script = rec:stop()                     -- serialisable table
mock.recorder.replay(script)                  -- re-runs verbatim on a fresh world
```

### Custom hook registration (extensibility)
```lua
mock.hooks.register("guild.invite", function(senderId, recipientId)
    -- user-defined behavior, can call other hooks
end)
mock.hooks.call("guild.invite", 1, 2)
mock.hooks.list(): { string }
mock.hooks.unregister(name)
```
- Hooks are namespaced (`a.b.c` allowed) and shadow nothing in the built-in tree.
- Useful when game code expects a custom service that doesn't exist in Roblox — register a hook to drive it.

### Assertion helpers
```lua
mock.expect(signal).toFire(args?, timeout?)
mock.expect(signal).notToFire(within: number)
mock.expect(remote).toReceive({ ... })
mock.expect.eventually(fn, timeout?)          -- poll-with-runFrames until fn() truthy
```

## Design notes
- **Single root table `mock`**: every hook hangs off it; discoverable in REPL with `for k in pairs(mock) do print(k) end`.
- **All hooks are pure functions over the world** — no hidden global state outside the harness. Calling the same sequence after `mock.reset()` produces identical output.
- **Manual stepping is the default**. Hooks that span time (`drag`, `hold`, `timeline`, `chat` with typing delay) all internally call `runFrames` against virtual time. Tests are deterministic regardless of host CPU.
- **Pluggable** — each phase exposes a `_reset(state)` and `_capture()` hook; `mock.reset()`, `mock.world.snapshot()`, and the recorder walk a phase registry rather than hard-coding. Adding a new phase = adding two functions, no edit to `mock` core.
- **Hook composition**: `mock.input.drag` is implemented atop `mock.input.mouseMove` + `mock.runFrames`. Users overriding `mouseMove` (e.g. to add jitter) automatically affect `drag`.
- **Coroutine ownership**: long-running hooks (`drag`, `timeline`, `chat`) spawn a coroutine that yields back to the test's coroutine when complete. They are cancellable: each returns a handle with `:cancel()`.
- **Recorder format** is a Luau table serialisable via `HttpService:JSONEncode` (after stripping non-JSON values) — same source-of-truth as a hand-written timeline, so recordings are editable.
- **Timeline scheduling** uses a min-heap keyed by virtual time; ranges (`from`/`to`) are bucketed into per-frame ticks.
- **Backpressure**: hooks that block (e.g. `mock.network.invokeServer` to a slow handler) honour `mock.network.setLatency` — they yield, advance virtual time by the latency, then resume.

## Dependencies
- All previous phases. Each phase ships its own thin adapter file (`src/hooks/<phase>.luau`) that the root `mock` table imports.

## Acceptance tests
- `mock.runFrames(3)` increments `Heartbeat` count by exactly 3.
- `mock.input.drag({ from = V2(100,100), to = V2(1000,100), duration = 2, steps = 120 })`:
  - `mock.now()` advanced by 2 s.
  - `UserInputService.InputChanged` fired 120 times, monotonically increasing X from 100→1000.
  - Final `UIS:GetMouseLocation()` == `(1000,100)`.
- `mock.input.hold(Enum.KeyCode.W, 1.0)`: `IsKeyDown(W)` is true for the full second; false after.
- `mock.timeline` runs all steps in virtual-time order; `at` events fire exactly once; `from/to` events fire each frame in the range.
- `mock.network.tap(remote)` captures every `FireServer` invocation including arg tables (deep-copied).
- `mock.http.on("^https://api%.example%.com/.*$", ...)` matches with Lua pattern; un-matched URL falls through to default error.
- `mock.datastore.failNext("SetAsync", "Throttled")` causes the next `SetAsync` to throw "Throttled" then revert to normal.
- `mock.hooks.register("custom.x", fn)`; `mock.hooks.call("custom.x", 1)` invokes `fn(1)`.
- `mock.recorder.start()` → drive scenario → `replay` on a reset world reproduces signal counts exactly.
- `mock.expect(signal).toFire({ "hi" }, 0.5)` returns true if signal fires within 0.5s of virtual time, false otherwise (advances the clock while waiting).

## Out of scope
- Wall-clock-synced playback (always virtual time).
- GUI rendering for visual drag inspection.
- Cross-machine recording (recordings are single-process).
- Property-based / fuzz harnesses (could be layered on top later).
- Time-travel debugging (no rewind beyond `world.snapshot`/`restore`).
