# Phase 2 — Instance hierarchy

## Goal
Implement the `Instance` base class plus the tree-traversal API and per-instance signals that virtually every Roblox object inherits.

## Roblox surface
- `Instance.new(className: string, parent: Instance?) -> Instance`
- Properties: `Name`, `Parent`, `ClassName`, `Archivable`.
- Tree methods: `:GetChildren()`, `:GetDescendants()`, `:FindFirstChild(name, recursive?)`, `:FindFirstChildOfClass(class)`, `:FindFirstChildWhichIsA(class)`, `:FindFirstAncestor(name)`, `:FindFirstAncestorOfClass(class)`, `:FindFirstAncestorWhichIsA(class)`, `:WaitForChild(name, timeout?)`, `:IsA(class)`, `:IsDescendantOf(other)`, `:GetFullName()`.
- Lifecycle: `:Clone()`, `:Destroy()`, `:ClearAllChildren()`.
- Attributes (basic): `:GetAttribute`, `:SetAttribute`, `:GetAttributes`, `AttributeChanged`, `:GetAttributeChangedSignal(name)`.
- Signals: `ChildAdded`, `ChildRemoved`, `DescendantAdded`, `DescendantRemoving`, `AncestryChanged`, `Destroying`, `Changed`, `:GetPropertyChangedSignal(prop)`.

## Files added/changed
- `src/instance.luau` — base class with metatable-driven property dispatch.
- `src/class_registry.luau` — `register(name, ctor)` / `create(name)`; throws "Unable to create an Instance of type X" for unknown classes (Roblox parity).
- `tests/phase-02/instance_test.luau`
- `tests/phase-02/tree_test.luau`
- `tests/phase-02/signals_test.luau`

## Design notes
- **Per-instance metatable** with `__index`/`__newindex` to enforce property reads/writes through accessors (so setting `.Parent` triggers `ChildAdded`/`AncestryChanged`/`Changed`).
- **Parent reassignment** is the hot path; it must:
  1. fire `ChildRemoved` on the old parent
  2. fire `AncestryChanged` on the moved subtree
  3. fire `ChildAdded` on the new parent
  4. fire `DescendantAdded`/`DescendantRemoving` on all ancestors
- **Destroyed instances**: locked (`Parent` always `nil`; throws on reparent attempt). `:Destroy()` recurses children, disconnects per-instance signals, fires `Destroying`.
- **`:Clone()`** is a deep recursive copy of `Archivable=true` descendants; attributes copied; signals fresh.
- **`GetPropertyChangedSignal`** memoised per property name to avoid creating a signal per call.
- **`WaitForChild`** uses `ChildAdded` + `task.wait` for timeout; tests must run inside `mock.runFrames` (Phase 12) or use immediate dispatch.

## Dependencies
- Phase 1 (Signal).

## Acceptance tests
- `Instance.new("Folder")` returns a Folder with `Name = "Folder"`, `Parent = nil`.
- Setting `.Parent` fires `ChildAdded` on the new parent and `AncestryChanged` on the child.
- Reparenting moves the instance and fires both `ChildRemoved` (old) and `ChildAdded` (new).
- `:FindFirstChild` (with/without recursive) returns expected children; returns `nil` when missing.
- `:GetDescendants` returns every node in subtree, parent before children.
- `:Destroy` recursively destroys children and fires `Destroying`; `.Parent` becomes `nil` and locked.
- `:Clone` produces a structurally identical, independent subtree; mutating original does not affect clone.
- `:IsA("Folder")` is true for `Folder` and for any class inheriting Folder in the registry.
- `Changed` fires with the property name when a writable property changes.
- `GetPropertyChangedSignal("Name")` fires only for `Name` changes.
- Attributes: set/get round-trips; `AttributeChanged` fires.
- Unknown ClassName: `Instance.new("Nonexistent")` errors with the Roblox-style message.

## Out of scope
- Class inheritance beyond what's needed for `:IsA` lookups — actual subclasses (Part, Player, etc.) arrive in later phases.
- Serialisation to/from rbxm/rbxmx.
- `:GetTags`, `CollectionService` integration (later phase if needed).
- `Capabilities` / `Sandbox` security model.
