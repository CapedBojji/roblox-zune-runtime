# Phase 0 — Bootstrap

## Goal
Establish a reproducible Zune-based Luau project skeleton so every later phase has a working `zune run` / `zune test` loop.

## Roblox surface
None — infrastructure only.

## Files added/changed
- `.mise.toml` — pins `github:Scythe-Technology/Zune@0.5.6`.
- `main.luau` — smoke-test entry.
- `.gitignore` — exclude `.mise/`, build artifacts.
- `README.md` — one-paragraph project description + quickstart.
- `ROADMAP.md` — phase index.
- `docs/phase-NN-*.md` — this and the other phase docs.

## Design notes
- **Toolchain via mise**, not a global zig/zune install — anyone cloning runs `mise install` and gets the exact runtime version.
- **No build step** for Luau; `zune run`/`zune test` execute source directly.
- Zune's native `task`, `testing`, `time` libraries are the substrate everything later builds on; no need to vendor a scheduler.
- Project layout (decided here, applied in later phases):
  - `src/` — library code, organised by concern (`src/signal.luau`, `src/instance.luau`, `src/services/*.luau`, `src/classes/*.luau`, `src/datatypes/*.luau`).
  - `tests/phase-NN/` — per-phase acceptance tests.
  - `examples/` — runnable demos.
  - `data/` — static data (e.g. `enums.json`).
  - `scripts/` — dev scripts (`test.sh`).

## Dependencies
None.

## Acceptance tests
- `mise install` succeeds on a fresh clone.
- `mise x -- zune --version` reports `0.5.6`.
- `mise x -- zune run main.luau` prints the smoke-test line.
- `mise x -- zune test tests/` runs (even if empty) without error.

## Out of scope
- Any actual Roblox API mocking — that starts at Phase 1.
- CI configuration (GitHub Actions etc.) — added later if requested.
- Publishing the library to a registry.
