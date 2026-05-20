# Phase 4 — `game` global + Service registry

## Goal
Provide the `game` (DataModel) singleton and the lazy `:GetService` lookup, plus a registry pattern so later phases plug in services without editing this file.

## Roblox surface
- `game` global (a `DataModel` instance, itself an `Instance`).
- `game:GetService(name) -> Instance` — instantiates on first call, caches, returns same instance thereafter.
- `game:FindService(name) -> Instance?` — returns nil if not yet instantiated AND not registered.
- `game.JobId`, `game.PlaceId`, `game.GameId`, `game.CreatorId`, `game.CreatorType` — mock-configurable strings/numbers.
- `game:BindToClose(fn)` — stored callbacks, invoked by `mock.shutdown()` (Phase 12).
- `workspace` global alias for `game:GetService("Workspace")` (set in Phase 7 once Workspace exists; this phase reserves the name).

## Files added/changed
- `src/game.luau` — DataModel class + global instance.
- `src/services/init.luau` — re-exports the registry.
- `src/services/registry.luau` — `register(serviceName, ctor)` / `instantiate(name)` / `find(name)`.
- `tests/phase-04/get_service_test.luau`
- `tests/phase-04/registry_test.luau`

## Design notes
- `DataModel` is a singleton; constructing a second one is an error.
- Service constructors are **deferred functions**, not pre-built instances — this prevents a circular-import explosion when Phase 5+ services pull in DataTypes/Instance which already exist.
- `:GetService` is case-sensitive and matches Roblox's exact service names ("RunService", "ReplicatedStorage", not "Run Service").
- Services are parented to `game` on instantiation, so they appear in `game:GetChildren()`.
- The registry stores `{ name, className, ctor, singleton }`. Most services are singletons; tests assert that two `GetService` calls return the same instance.
- Calling `:GetService("Unknown")` mirrors Roblox: errors with `"Unknown service Unknown"`.

## Dependencies
- Phase 1 (Signal).
- Phase 2 (Instance).

## Acceptance tests
- `game:GetService("RunService")` returns an instance whose `ClassName == "RunService"` once Phase 5 registers it; until then a placeholder stub class registered in this phase suffices for the test.
- Two calls to `game:GetService("RunService")` return the same table (`==`).
- `game:FindService("RunService")` returns nil before first `GetService`; returns the instance after.
- `game:GetChildren()` includes every instantiated service.
- Attempting `Instance.new("DataModel")` errors (DataModel is not user-constructible).
- `game:BindToClose(fn)` stored; invoking `mock.shutdown()` (or a Phase-4 internal `_close()` placeholder) calls `fn`.

## Out of scope
- Actual service implementations beyond a placeholder — those land in Phases 5–11.
- Cross-place teleport state (`game.PlaceVersion`, teleport data).
- `game.Loaded` event semantics — added in Phase 12 with the harness.
