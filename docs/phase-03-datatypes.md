# Phase 3 — DataTypes + Enums

## Goal
Provide the value-type primitives that Roblox APIs accept/return (`Vector3`, `CFrame`, `Color3`, etc.) plus the `Enum` global, so later phases can type their properties accurately.

## Roblox surface
- `Vector3.new(x,y,z)`, `Vector3.zero`, `Vector3.one`, `Vector3.xAxis`, `Vector3.yAxis`, `Vector3.zAxis`, `:Cross`, `:Dot`, `:Lerp`, `:Magnitude`, `:Unit`, `:FuzzyEq`, arithmetic.
- `Vector2.new(x,y)` + arithmetic + `:Lerp` + `:Magnitude` + `:Unit`.
- `Vector3int16.new`.
- `CFrame.new(...)` (all overloads), `CFrame.lookAt(eye, target, up?)`, `CFrame.fromEulerAnglesXYZ`, `CFrame.fromMatrix`, `:ToWorldSpace`, `:ToObjectSpace`, `:Inverse`, `:Lerp`, `:Components`, `:GetComponents`, `:VectorToWorldSpace`, `:VectorToObjectSpace`, `:ToEulerAnglesXYZ`, multiplication `CFrame * CFrame`, `CFrame * Vector3`, `+ Vector3`, `- Vector3`.
- `Color3.new`, `Color3.fromRGB`, `Color3.fromHSV`, `Color3.fromHex`, `:Lerp`, `:ToHex`.
- `UDim.new`, `UDim2.new`, `UDim2.fromScale`, `UDim2.fromOffset`, arithmetic, `:Lerp`.
- `Rect.new`, `Region3.new`, `Region3int16.new`.
- `NumberSequence.new`, `NumberSequenceKeypoint.new`, `ColorSequence.new`, `ColorSequenceKeypoint.new`, `NumberRange.new`.
- `Enum` global with all known enum types (e.g. `Enum.KeyCode`, `Enum.Material`, `Enum.NormalId`, ...).
- `Enum.X:GetEnumItems()`, `EnumItem.Name`, `EnumItem.Value`, `EnumItem.EnumType`.

## Files added/changed
- `src/datatypes/init.luau` — barrel that exposes all types.
- `src/datatypes/vector3.luau`, `vector2.luau`, `vector3int16.luau`
- `src/datatypes/cframe.luau`
- `src/datatypes/color3.luau`
- `src/datatypes/udim.luau`, `udim2.luau`
- `src/datatypes/rect.luau`, `region3.luau`
- `src/datatypes/number_range.luau`, `number_sequence.luau`, `color_sequence.luau`
- `src/enums.luau` — loads `data/enums.json` and builds the `Enum` global.
- `data/enums.json` — checked-in dump of Roblox enums (name → list of items with values).
- `scripts/dump_enums.luau` (optional) — script that can regenerate the JSON from a Roblox-side API dump (not required to run during CI).
- `tests/phase-03/*.luau`

## Design notes
- Each datatype is a **plain table with a metatable**, frozen via `table.freeze` to mimic Roblox value semantics (immutable).
- `__eq` compares component-wise; `__tostring` matches Roblox's print format exactly (tests will pin this).
- `CFrame` is stored as a 12-element flat array `{x,y,z, r00,r01,r02, r10,r11,r12, r20,r21,r22}` to keep math allocation-free.
- `CFrame.lookAt` uses the same "look down -Z, up is +Y" handedness as Roblox.
- `Color3.fromHSV` matches Roblox's HSV ranges (h,s,v in `[0,1]`).
- Enums: each `EnumItem` is a frozen table; `Enum.KeyCode.E == Enum.KeyCode.E` via identity (one instance per item).
- The `Enum` global is **read-only** (newindex throws) to mimic Roblox.
- DataTypes do **not** depend on `Instance` — they're pure values; this isolates them for fast unit tests.

## Dependencies
- Phase 0. Independent of Phases 1–2 but typically built after them so the API surface gels.

## Acceptance tests
- `Vector3.new(1,2,3) + Vector3.new(4,5,6) == Vector3.new(5,7,9)`.
- `Vector3.new(3,4,0).Magnitude == 5`; `.Unit.Magnitude ~= 5` but ≈ 1.
- `Vector3.zero`, `Vector3.one`, axis constants exist and compare equal across calls (identity guaranteed).
- `CFrame.new(0,0,0) * Vector3.new(1,0,0) == Vector3.new(1,0,0)`.
- `CFrame.lookAt(origin, target).LookVector` points from origin to target (unit).
- `CFrame:ToObjectSpace(CFrame:ToWorldSpace(x)) ≈ x` (component-wise epsilon).
- `Color3.fromRGB(255,0,0) == Color3.new(1,0,0)`; `:ToHex() == "ff0000"`.
- `UDim2.fromScale(0.5,0.5) + UDim2.fromOffset(10,10)` combines correctly.
- `Enum.KeyCode.E.Name == "E"`; `.Value` matches Roblox's documented numeric value.
- `Enum.Material:GetEnumItems()` returns the full list and each item's `EnumType == Enum.Material`.
- Attempting `Enum.KeyCode.Foo = 1` errors.
- `tostring(Vector3.new(1,2,3)) == "1, 2, 3"`.

## Out of scope
- `Font`, `OverlapParams`, `RaycastParams` — `OverlapParams`/`RaycastParams` arrive in Phase 8 with physics; `Font` later if needed.
- `PathWaypoint` / `Path` — pathfinding not modelled.
- `DateTime`, `BrickColor` — added later if any phase needs them.
- Bit-exact float matching with Roblox; epsilon comparisons are fine.
