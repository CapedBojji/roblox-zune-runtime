# Phase 6 — Players service

## Goal
Mock `Players` and `Player` instances so multiplayer-aware code (`Players.PlayerAdded`, `LocalPlayer`, `:GetPlayerFromCharacter`) runs and is testable.

## Roblox surface
- `Players` service (singleton).
- `Players.LocalPlayer` — non-nil only when `RunService:IsClient()`.
- `Players.PlayerAdded: RBXScriptSignal`, `PlayerRemoving`, `PlayerMembershipChanged`.
- `Players:GetPlayers() -> { Player }`
- `Players:GetPlayerByUserId(id)`, `:GetPlayerFromCharacter(model)`
- `Players.MaxPlayers`, `Players.PreferredPlayers`, `Players.NumPlayers`.
- `Player` class (Instance subclass) with:
  - Properties: `UserId`, `Name`, `DisplayName`, `Character`, `Backpack`, `PlayerGui`, `PlayerScripts`, `Team`, `TeamColor`, `Neutral`, `AccountAge`.
  - Signals: `CharacterAdded`, `CharacterRemoving`, `CharacterAppearanceLoaded`, `Chatted`, `Idled`.
  - Methods: `:Kick(reason?)`, `:LoadCharacter()`, `:GetMouse()` (returns a stub Mouse instance), `:IsFriendsWith(uid)` (returns false unless mocked).
- Mock-only helpers (prefixed `_`):
  - `Players:_AddMockPlayer({ name, userId?, isLocal? }) -> Player`
  - `Players:_RemoveMockPlayer(player)`
  - `Players:_setLocalPlayer(player)`

## Files added/changed
- `src/services/players.luau`
- `src/classes/player.luau`
- `src/classes/mouse.luau` — minimal stub (X, Y, signals).
- `tests/phase-06/players_test.luau`
- `tests/phase-06/character_test.luau`

## Design notes
- `Player` is an `Instance` subclass; `Backpack`, `PlayerGui`, `PlayerScripts` are auto-parented children.
- `LoadCharacter` creates a `Model` named `Character` parented to `workspace` with a single `Part` named `HumanoidRootPart` and a `Humanoid` (Humanoid is registered as a class here; full Humanoid behaviour is stubbed — properties + `Died`/`HealthChanged` signals only).
- `PlayerAdded` fires deferred so `Players:_AddMockPlayer` does not synchronously invoke handlers inside the helper (Roblox parity).
- `:Kick` fires `Players.PlayerRemoving` then destroys the Player; if `LocalPlayer`, clears the slot.
- `MaxPlayers` defaults to `10`; `_AddMockPlayer` past `MaxPlayers` errors unless `force = true`.
- UserId auto-increments from `1` when not provided; names with duplicates auto-suffix `_2`, `_3` (mock convenience, not Roblox parity).

## Dependencies
- Phase 2 (Instance).
- Phase 4 (Service registry).
- Phase 5 (RunService — for `IsClient` to gate `LocalPlayer`).

## Acceptance tests
- `Players:_AddMockPlayer({ name = "Alice" })` returns a `Player` whose `Name == "Alice"`, UserId positive.
- `PlayerAdded` fires (deferred) with the new Player.
- `Players:GetPlayers()` includes the player; `:GetPlayerByUserId(uid)` finds them.
- `_RemoveMockPlayer` fires `PlayerRemoving` then removes from `:GetPlayers()`.
- In client mode (`ZUNE_ROBLOX_MODE=client`), the first `_AddMockPlayer({ isLocal = true })` sets `LocalPlayer`.
- In server mode, `LocalPlayer` is always nil.
- `LoadCharacter` creates a Character model under workspace; `CharacterAdded` fires with it; `:GetPlayerFromCharacter(model)` returns the player.
- `:Kick` fires `PlayerRemoving` and removes the player.

## Out of scope
- Real authentication / Roblox account lookup.
- `Player.UserId → username` resolution (no network calls).
- `Humanoid` simulation (movement, jumping, damage) — only the signal surface is stubbed.
- Avatar / Appearance loading from Roblox CDN.
- Team balancing logic in `Teams` service (added in Phase 9 if requested).
