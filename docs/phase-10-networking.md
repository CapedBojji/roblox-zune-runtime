# Phase 10 — Networking (BindableEvent / RemoteEvent / RemoteFunction)

## Goal
Mock the client↔server messaging classes so code calling `RemoteEvent:FireServer`, listening on `OnClientEvent`, etc. runs and can be tested with deterministic delivery.

## Roblox surface
- `BindableEvent` — local: `:Fire(...)`, `Event` signal.
- `BindableFunction` — local: `:Invoke(...)`, `OnInvoke` field (function).
- `RemoteEvent` — cross-boundary:
  - Server: `:FireClient(player, ...)`, `:FireAllClients(...)`, `OnServerEvent(player, ...)`.
  - Client: `:FireServer(...)`, `OnClientEvent(...)`.
- `UnreliableRemoteEvent` — same surface as `RemoteEvent`; identical in mock (no UDP loss simulated by default; can be toggled via `_dropRate`).
- `RemoteFunction` — round-trip:
  - Server: `OnServerInvoke = fn(player, ...)`; `:InvokeClient(player, ...)`.
  - Client: `:InvokeServer(...)`; `OnClientInvoke = fn(...)`.

## Files added/changed
- `src/classes/bindable_event.luau`
- `src/classes/bindable_function.luau`
- `src/classes/remote_event.luau`
- `src/classes/unreliable_remote_event.luau`
- `src/classes/remote_function.luau`
- `src/network/boundary.luau` — the in-process "wire" that delivers cross-side calls.
- `tests/phase-10/bindable_test.luau`
- `tests/phase-10/remote_event_test.luau`
- `tests/phase-10/remote_function_test.luau`
- `tests/phase-10/dual_mode_test.luau` — uses harness from Phase 12 to spin up both sides.

## Design notes
- **`BindableEvent`** is purely local; just wraps a Phase 1 Signal.
- **`BindableFunction`** stores a single `OnInvoke` field; calling `:Invoke(...)` synchronously calls it and returns its result (or errors if `OnInvoke` is nil — Roblox parity).
- **Dual-context model**: the Phase 12 harness can run "two worlds" — a server context and a client context — each with their own `game`, `Players`, `RunService` instances, sharing only the boundary. RemoteEvents created server-side appear in the client world via name lookup under their replicated parent (`ReplicatedStorage` typically).
- **Single-context fallback**: if only one context is active (default tests), `FireServer` calls `OnServerEvent` with a synthesised "fake" Player taken from `Players:_getLocalAsServer()`, and `FireClient/FireAllClients` calls `OnClientEvent` directly. This keeps simple tests one-line.
- **Argument copying**: arguments are deep-copied across the boundary to mimic Roblox replication; mutating a table after `:FireServer` does not affect the receiver.
- **Type restrictions** (Roblox parity): functions, threads, userdata that are not Instances or DataTypes are rejected with the Roblox error; Instances cross only if both sides see them (typically only for instances under `ReplicatedStorage`).
- **Delivery timing**:
  - `RemoteEvent` defers delivery (`task.defer`) — matches Roblox replication tick boundary.
  - `RemoteFunction` is synchronous in single-context; in dual-context it yields the caller's coroutine until the other side responds.
- **`UnreliableRemoteEvent._dropRate`** (number 0–1) — probability that a fire is silently dropped. Defaults to 0.

## Dependencies
- Phase 1 (Signal).
- Phase 2 (Instance).
- Phase 5 (RunService — `IsServer`/`IsClient` switches semantics).
- Phase 6 (Player — first arg to server-side handlers).
- Phase 9 (ReplicatedStorage — typical parent for Remotes).
- Phase 12 needed for the dual-context tests; single-context tests can land in this phase.

## Acceptance tests
- `BindableEvent:Fire(1,2)` invokes connected handlers with `(1,2)`.
- `BindableFunction.OnInvoke = fn`; `:Invoke(x)` returns `fn(x)`. Nil `OnInvoke` errors.
- `RemoteEvent:FireServer("hi")` in server-mode single-context triggers `OnServerEvent(player, "hi")` deferred.
- `RemoteEvent:FireAllClients("ping")` triggers `OnClientEvent("ping")` on each active client connection.
- Argument tables are deep-copied: mutating after fire does not affect the receiver.
- Disallowed value (a function) in remote args raises the Roblox-style error.
- `RemoteFunction:InvokeServer(...)` returns the server handler's return value.
- `UnreliableRemoteEvent` with `_dropRate = 1` never delivers.
- Dual-context (Phase 12 harness): server fires `:FireClient(playerA, ...)`; only playerA's client world sees it.

## Out of scope
- Real network sockets / actual replication over the wire.
- Bandwidth/throughput limits, reliability ordering between unrelated remotes.
- Roblox's per-player rate limiting.
- Argument size limits.
- Cross-process / cross-machine testing.
