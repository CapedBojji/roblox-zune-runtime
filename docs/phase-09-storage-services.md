# Phase 9 — Storage / misc services

## Goal
Register the remaining "container-or-stub" services so `game:GetService` works for the common names and code that puts assets under `ReplicatedStorage` / `ServerStorage` / etc. runs unchanged.

## Roblox surface
- `ReplicatedStorage` — Instance container.
- `ServerStorage` — Instance container (in client mode, contents inaccessible: simulate by hiding from `:GetChildren` when `IsClient()`).
- `ReplicatedFirst` — container; `:RemoveDefaultLoadingScreen` no-op.
- `ServerScriptService` — container; in client mode `:GetChildren` returns `{}`.
- `StarterPlayer` (+ `StarterPlayerScripts`, `StarterCharacterScripts`) — containers.
- `StarterGui` — container; `:SetCore`, `:GetCore`, `:SetCoreGuiEnabled`, `:GetCoreGuiEnabled` (table-backed mock store, no rendering).
- `StarterPack` — container.
- `Lighting` — properties only: `Ambient`, `Brightness`, `ClockTime`, `TimeOfDay`, `FogColor`, `FogStart`, `FogEnd`, `GlobalShadows`. Signals: `LightingChanged`.
- `SoundService` — properties: `AmbientReverb`, `DistanceFactor`, `DopplerScale`, `RolloffScale`, `Volume` (no audio output).
- `TweenService` — `:Create(instance, tweenInfo, propertyTable) -> Tween` with `Tween:Play`, `:Pause`, `:Cancel`, `Tween.Completed`. Driven by `Heartbeat`; supports number, Vector2/3, CFrame, Color3, UDim/UDim2 interpolation. Easing styles per `Enum.EasingStyle` / `Enum.EasingDirection`.
- `TweenInfo.new(time, easingStyle?, easingDirection?, repeatCount?, reverses?, delayTime?)`.
- `HttpService` — `:GenerateGUID(braces?)`, `:JSONEncode`, `:JSONDecode`, `:UrlEncode`. `:GetAsync`/`:PostAsync` either error (default) or, behind a mock flag, route to a user-supplied handler table.
- `CollectionService` — `:AddTag`, `:RemoveTag`, `:HasTag`, `:GetTags`, `:GetTagged`, `GetInstanceAddedSignal(tag)`, `GetInstanceRemovedSignal(tag)`.
- `MarketplaceService` — stub: `:GetProductInfo` returns user-mocked table or errors; `PromptPurchaseFinished` signal for tests.
- `DataStoreService` — in-memory mock; `:GetDataStore(name, scope?)` returns store with `:GetAsync`, `:SetAsync`, `:UpdateAsync`, `:RemoveAsync`, `:IncrementAsync`. Persists for the duration of the test session only.
- `Teams` — container of `Team` instances; `Team.Name`, `.TeamColor`, `.AutoAssignable`, `.PlayerAdded`, `.PlayerRemoved`.
- `Debris` — `:AddItem(instance, lifetime)` schedules a `task.delay`-backed destroy.

## Files added/changed
- `src/services/replicated_storage.luau`, `server_storage.luau`, `replicated_first.luau`, `server_script_service.luau`
- `src/services/starter_player.luau`, `starter_gui.luau`, `starter_pack.luau`
- `src/services/lighting.luau`, `sound_service.luau`
- `src/services/tween_service.luau` + `src/classes/tween.luau` + `src/datatypes/tween_info.luau` (extends Phase 3 datatypes)
- `src/services/http_service.luau`
- `src/services/collection_service.luau`
- `src/services/marketplace_service.luau`
- `src/services/data_store_service.luau`
- `src/services/teams.luau` + `src/classes/team.luau`
- `src/services/debris.luau`
- `tests/phase-09/*.luau` — one test per non-trivial service.

## Design notes
- **Containers** are plain `Folder`-like instances with their service `ClassName` (e.g. `ReplicatedStorage` is its own class, not `Folder`).
- **Client/server visibility**: `ServerStorage`/`ServerScriptService` hide children when `RunService:IsClient()` — mirrors Roblox replication. Simply filter `:GetChildren`/`:FindFirstChild` results, do not actually remove instances.
- **TweenService** runs all live tweens on `Heartbeat`; supports cancellation, reverses, repeat counts. Easing functions implemented for `Linear`, `Sine`, `Quad`, `Cubic`, `Quart`, `Quint`, `Bounce`, `Back`, `Elastic`, `Exponential`, `Circular` × `In`/`Out`/`InOut`.
- **HttpService** is opt-in only: `HttpService:_setHandler(fn(method, url, body, headers))` plugs in test responses; without it, `GetAsync`/`PostAsync` error like real Roblox when HTTP is disabled.
- **DataStoreService** stores `{ store_name → { key → value } }`; values are deep-copied on read/write so callers can't mutate the backing store. `UpdateAsync` runs the transform function; nil result aborts the write.
- **CollectionService** stores tags in a `WeakMap<Instance, Set<string>>` so destroyed instances drop their tags.

## Dependencies
- Phase 1 (Signal).
- Phase 2 (Instance + attributes).
- Phase 3 (DataTypes for Tween interpolation; Enum for EasingStyle/Direction).
- Phase 4 (Service registry).
- Phase 5 (Heartbeat — TweenService, Debris).

## Acceptance tests
- `ReplicatedStorage` accessible in both server and client modes.
- `ServerStorage:GetChildren()` empty in client mode, populated in server mode.
- `TweenService:Create(part, TweenInfo.new(1), { Position = Vector3.new(10,0,0) }):Play()`; after `runFrames(60, 1/60)`, part's Position ≈ `(10,0,0)` and `tween.Completed` has fired.
- `Lighting.ClockTime = 14` updates `TimeOfDay` consistently.
- `HttpService:GenerateGUID(false)` returns a 32-hex-char string; with `true`, wrapped in braces.
- `HttpService:JSONEncode/Decode` round-trips a nested table.
- `CollectionService:AddTag(p, "Enemy")` → `:GetTagged("Enemy")` includes `p`; destroying `p` removes it from the tag set.
- `DataStoreService:GetDataStore("Coins"):SetAsync("u1", 100)` then `:GetAsync("u1") == 100`.
- `Debris:AddItem(part, 0.5)`; after `runFrames(40, 1/60)`, part is destroyed.
- `Teams`: adding a Team and assigning `player.Team` fires `Team.PlayerAdded`.

## Out of scope
- Real HTTP traffic (always mocked).
- Persistent DataStore across test runs.
- Tween yielding via `tween:Play()` returning the tween — already non-yielding; no `tween:Await` helper.
- Realistic Marketplace receipts.
- Audio playback in `SoundService` / `Sound` instances.
