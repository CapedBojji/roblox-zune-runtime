# Phase 7 — Workspace + Parts

## Goal
Provide `Workspace`, `BasePart`/`Part`, and the `Model` container so the world tree exists and Phase 8 can layer physics events on top.

## Roblox surface
- `Workspace` service (alias `workspace` global).
- `Workspace.CurrentCamera` (Camera class — minimal stub here, fleshed out in Phase 11).
- `Workspace.Gravity`, `Workspace.FallenPartsDestroyHeight`, `Workspace.StreamingEnabled`.
- `Workspace:GetPartsInPart(part, params?)`, `:GetPartBoundsInBox`, `:GetPartBoundsInRadius` (use AABB; full Phase 8 work but stubbed signatures here).
- `BasePart` properties: `Position`, `Size`, `CFrame`, `Orientation`, `Rotation`, `Anchored`, `CanCollide`, `CanTouch`, `CanQuery`, `Transparency`, `Reflectance`, `Material`, `Color`, `BrickColor`, `Massless`, `AssemblyLinearVelocity`, `AssemblyAngularVelocity`, `Velocity` (deprecated alias).
- `BasePart` methods: `:GetMass()`, `:GetTouchingParts()` (returns `{}` until Phase 8), `:ApplyImpulse`, `:PivotTo`, `:GetPivot`.
- `Part` (= `BasePart` with shape `Block`); `WedgePart`, `CornerWedgePart`, `TrussPart`, `MeshPart`, `UnionOperation` (all subclasses with identical surface).
- `Model`: `PrimaryPart`, `:GetBoundingBox`, `:GetExtentsSize`, `:PivotTo`, `:MoveTo`, `:TranslateBy`, `:GetDescendants` etc. (inherits Instance).
- `Attachment`, `Weld`, `WeldConstraint`, `Motor6D` — instance-only (properties + parenting; no joint solver).

## Files added/changed
- `src/services/workspace.luau`
- `src/classes/base_part.luau`
- `src/classes/part.luau`, `mesh_part.luau`, `wedge_part.luau`, `truss_part.luau`, `union_operation.luau`, `corner_wedge_part.luau`
- `src/classes/model.luau`
- `src/classes/attachment.luau`
- `src/classes/welds.luau` — Weld, WeldConstraint, Motor6D.
- `src/classes/camera.luau` — stub for `Workspace.CurrentCamera`.
- `tests/phase-07/part_test.luau`
- `tests/phase-07/model_test.luau`
- `tests/phase-07/cframe_position_sync_test.luau`

## Design notes
- **`Position` ↔ `CFrame` sync**: setting one updates the other consistently. Storage canonicalises on `CFrame`; `Position` is a derived getter that builds a `Vector3`.
- **`Orientation` (degrees) vs `Rotation` (degrees)**: both are derived from CFrame's rotation matrix; setting either updates CFrame's rotation while preserving translation.
- **`Size`** is a `Vector3`; assigning a non-Vector3 errors with Roblox-style message.
- **`Material`** uses `Enum.Material` items (from Phase 3); default `Enum.Material.Plastic`.
- **`Color` ↔ `BrickColor`**: setting one updates the other (BrickColor → nearest palette entry).
- **`Model:GetBoundingBox`** returns `(CFrame, Vector3 size)` covering all descendant BaseParts; respects `PrimaryPart` orientation if set.
- **`Model:PivotTo(cf)`** moves all descendant BaseParts so the model's pivot lands at `cf`; preserves relative offsets.
- **`Attachment.WorldCFrame`** computed lazily from parent BasePart's CFrame.
- **Welds/Motor6D** are pure data — no constraint solver. Useful so code that constructs/configures joints does not crash; movement of joined parts is not simulated.

## Dependencies
- Phase 2 (Instance).
- Phase 3 (DataTypes — Vector3, CFrame, Color3, Enum).
- Phase 4 (Service registry).

## Acceptance tests
- `Instance.new("Part")` returns a Part with default Size `(4,1,2)`, Position `(0,0,0)`, Anchored=false, CanCollide=true.
- Setting `.Position = Vector3.new(1,2,3)` updates `.CFrame.Position` to match.
- Setting `.CFrame` updates `.Position` and `.Orientation`.
- `workspace == game:GetService("Workspace")`; both refer to same instance.
- Parenting a Part to `workspace` fires `workspace.ChildAdded`.
- `Model:GetBoundingBox()` covers all child BaseParts; size grows when a part is added.
- `Model:PivotTo` translates all descendant parts by the pivot delta.
- `BasePart:GetTouchingParts()` returns `{}` (placeholder until Phase 8).
- Setting `.BrickColor = BrickColor.new("Bright red")` updates `.Color` to the corresponding RGB.
- Welding two parts (`Motor6D.Part0/Part1`) does not error; setting `Motor6D.C0` stores the CFrame.

## Out of scope
- Actual physics (joint solving, gravity integration, collision response) — only the data model.
- Streaming/`StreamingEnabled` behaviour beyond storing the flag.
- `Terrain` service — registered as a stub Instance under workspace; voxel API later if needed.
- `MeshPart` mesh loading from asset id (just stores the id).
