# Phase 8 — Physics events (Touched / Raycast)

## Goal
Make `Touched` / `TouchEnded` fire and `Workspace:Raycast` return correct hits, using axis-aligned bounding boxes — no real rigid-body simulation.

## Roblox surface
- `BasePart.Touched: RBXScriptSignal` — fires with the other `BasePart` when overlap begins.
- `BasePart.TouchEnded: RBXScriptSignal` — fires when overlap ends.
- `BasePart:GetTouchingParts() -> { BasePart }`.
- `Workspace:Raycast(origin, direction, params?) -> RaycastResult?`
- `Workspace:Spherecast(origin, radius, direction, params?)` (approximated as AABB-sweep — best-effort).
- `Workspace:Blockcast(cframe, size, direction, params?)` (AABB-sweep).
- `Workspace:GetPartsInPart(part, params?)`, `:GetPartBoundsInBox(cframe, size, params?)`, `:GetPartBoundsInRadius(pos, r, params?)`.
- `RaycastParams.new` with `FilterDescendantsInstances`, `FilterType` (`Enum.RaycastFilterType.Include`/`Exclude`), `IgnoreWater`, `CollisionGroup`, `RespectCanCollide`, `BruteForceAllSlow`.
- `OverlapParams.new` with the same filter surface.
- `RaycastResult` (table) with `Instance`, `Position`, `Normal`, `Material`, `Distance`.

## Files added/changed
- `src/physics/aabb.luau` — AABB build, overlap test, ray-AABB intersection, swept-AABB.
- `src/physics/raycast.luau` — ray test against workspace tree honouring params.
- `src/physics/touched.luau` — per-frame pass that maintains the touching-pairs set and fires `Touched`/`TouchEnded` deltas.
- Edits to `src/services/workspace.luau` and `src/classes/base_part.luau` to wire the above.
- `tests/phase-08/touched_test.luau`
- `tests/phase-08/touch_ended_test.luau`
- `tests/phase-08/raycast_test.luau`
- `tests/phase-08/overlap_params_test.luau`

## Design notes
- **AABB only** — `Size` is the box extents along the part's local axes, but we project to world-aligned for the test. Parts at non-axis-aligned orientations therefore over-report bounds; this is documented and tests assume axis-aligned setups by default. A flag `BasePart._useTightBounds = true` opts into OBB-vs-OBB SAT for tests that need it.
- **Touched tracking** lives in `src/physics/touched.luau` and runs as a `Heartbeat` hook registered by Workspace on first instantiation:
  - Maintain `currentlyTouching: Map<BasePart, Set<BasePart>>`.
  - Each frame, recompute overlaps for parts with active `Touched`/`TouchEnded` connections or `CanTouch = true`.
  - Diff vs previous frame; fire `Touched(other)` for new pairs, `TouchEnded(other)` for ended pairs (both directions).
- **Spatial index**: simple flat list initially; if test perf demands it, swap in a uniform grid keyed by `floor(pos / cell)`. Interface is `index:update(part)`, `index:query(aabb) -> iterator` — implementations swappable.
- **`CanCollide`** does not gate `Touched` in Roblox (only `CanTouch` does); mock matches.
- **`CanQuery`** gates `Raycast`/overlap queries.
- **`RaycastResult.Normal`** is the AABB face normal of the entry side; `Position` is `origin + dir * t_entry`; `Distance` is `t_entry * dir.Magnitude`.
- **Filtering**: `Include` keeps only parts under the listed ancestors; `Exclude` drops them. `Instance` ancestry uses Phase 2's `:IsDescendantOf`.

## Dependencies
- Phase 1 (Signal).
- Phase 3 (Vector3, CFrame, Enum).
- Phase 5 (Heartbeat hook).
- Phase 7 (BasePart, Workspace).

## Acceptance tests
- Two parts moved to overlap → `Touched` fires on both, once each, with the correct counterpart.
- Move one part away → `TouchEnded` fires on both, once each.
- Three-way overlap: A overlaps B and C; A.Touched fires twice across two frames with B and C respectively (order not asserted).
- `CanTouch = false` suppresses Touched on that part.
- `Anchored` does not affect Touched semantics (matches Roblox).
- Adding a `Touched:Connect` after parts are already overlapping does **not** fire retroactively (Roblox parity — Touched fires on transition, not on state).
- `Workspace:Raycast(origin, dir)` hits the nearest part along the ray; returns nil when nothing in range.
- `RaycastParams` with `FilterType=Exclude` and an ignored ancestor: ray passes through ignored subtree.
- `RaycastResult.Normal` matches the entered face (±X/Y/Z) for axis-aligned hits.
- `Workspace:GetPartBoundsInBox(cframe, size)` returns all overlapping parts; honours `OverlapParams`.

## Out of scope
- Continuous-collision detection at high velocities (tunnelling possible).
- Rotational dynamics, friction, restitution.
- Constraints (rope/spring/cylindrical/etc.) — they're parented data only.
- `Humanoid:MoveTo` pathing / NavMesh.
- Water / `IgnoreWater` actual behaviour beyond honouring the flag in API signatures.
