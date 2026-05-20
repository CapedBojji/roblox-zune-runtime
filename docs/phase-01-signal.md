# Phase 1 — Signal (RBXScriptSignal)

## Goal
Implement the event primitive every Roblox API is built on, so later phases (Instance events, RunService, Touched, Remotes) compose it instead of re-inventing it.

## Roblox surface
- `RBXScriptSignal:Connect(fn) -> RBXScriptConnection`
- `RBXScriptSignal:Once(fn) -> RBXScriptConnection`
- `RBXScriptSignal:Wait() -> ...`
- `RBXScriptSignal:ConnectParallel(fn)` — stubbed to behave like `:Connect` (real parallel Luau out of scope).
- `RBXScriptConnection.Connected: boolean`
- `RBXScriptConnection:Disconnect()`
- Internal `Signal.new()` constructor and `signal:Fire(...)` — used by the rest of the codebase; not part of the user-facing Roblox API.

## Files added/changed
- `src/signal.luau` — signal class + dispatcher.
- `src/connection.luau` — connection handle.
- `tests/phase-01/signal_test.luau`
- `tests/phase-01/connection_test.luau`
- `tests/phase-01/deferred_test.luau`

## Design notes
- **Dispatch model**: deferred by default (matches Roblox `SignalBehavior = Deferred`). Handlers run on the next resumption point, not synchronously inside `Fire`. Backed by `task.defer`.
- **Immediate-dispatch flag**: `Signal.new({ immediate = true })` for code written against legacy semantics; tests cover both modes.
- **Re-entrancy**: firing a signal during dispatch must not double-call handlers added mid-dispatch (snapshot the listener list at fire time).
- **Disconnect during dispatch**: removing a connection during its own handler must not break iteration of the remaining handlers.
- **`:Wait`**: implemented via a one-shot connection that resumes the calling coroutine. Returns whatever args were fired.
- **Error isolation**: a throwing handler must not prevent other handlers from running; errors are logged via `warn`, not re-thrown (Roblox parity).

## Dependencies
- Phase 0.

## Acceptance tests
- `:Connect` then `:Fire(a,b)` invokes the handler with `(a,b)`.
- Multiple connections each receive the fire.
- `:Disconnect` stops further invocations; `Connected` becomes `false`.
- `:Once` fires exactly once then auto-disconnects.
- `:Wait` resumes with fired args; multiple waiters all resume.
- Handler that throws does not block subsequent handlers.
- Deferred mode: handlers do not run synchronously inside `:Fire`; they run on the next `task.defer` flush.
- Immediate mode: handlers run synchronously.
- Disconnecting a connection inside its own handler is safe and idempotent.
- Connecting a new handler inside a handler does not invoke the new one for the in-flight fire.

## Out of scope
- True parallel dispatch / Actors.
- Signal serialization / cross-VM transport (covered in Phase 10 networking).
- Inheritance from `Instance` — `Signal` is a plain table, not an Instance.
