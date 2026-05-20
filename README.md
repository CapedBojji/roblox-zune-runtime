# roblox-zune-runtime

A headless Roblox runtime mock written in [Luau](https://luau.org/), designed to run under [Zune](https://github.com/Scythe-Technology/Zune) — a fast, batteries-included Luau test runner.

The goal is to let you unit-test Roblox game logic (signals, instances, data types, services) entirely outside of Roblox Studio, with no engine required.

## What's implemented

| Phase | Module | Status |
|------:|--------|--------|
| 1 | `RBXScriptSignal` — connect, fire, deferred dispatch | ✅ done |
| 2 | `Instance` hierarchy — parent/child, `FindFirstChild`, lifecycle events | ✅ done |
| 3 | DataTypes (`Vector3`, `CFrame`, `Color3`, `UDim2`, `Rect`, …) + `Enum` | ✅ done |
| 4 | `game` global + service registry | ✅ done |
| 5–13 | RunService, Players, Workspace, Physics, Networking, Input, test harness, hooks | ✅ done |

See [ROADMAP.md](ROADMAP.md) for the full phase plan and links to per-phase design docs.

## Requirements

- [mise](https://mise.jdx.dev/) — pins the exact Zune version via `.mise.toml`

```bash
mise install          # installs zune 0.5.6 (pinned in .mise.toml)
```

## Running

```bash
# smoke test
mise x -- zune run main.luau

# run all tests + examples
bash scripts/test.sh
```

## Project layout

```
src/
  signal.luau          # RBXScriptSignal + Connection
  instance.luau        # Instance base class
  class_registry.luau  # class-name → constructor map
  enums.luau           # Enum global built from data/enums.json
  game.luau            # DataModel singleton + service lookup
  scheduler.luau       # manual frame stepping
  test.luau            # mock harness
  services/            # RunService, Workspace, Players, storage/input/etc.
  classes/             # Part/Camera/Player/GUI/network class registration
  datatypes/           # Vector3, CFrame, Color3, UDim2, Rect, …
tests/
  phase-01/            # Signal acceptance tests
  phase-02/            # Instance acceptance tests
  phase-03/            # DataType + Enum acceptance tests
data/
  enums.json           # Static Roblox enum dump
docs/
  phase-NN-*.md        # Per-phase design docs
examples/
  *.luau               # runnable runtime examples
```

## Design decisions

- **Deferred signal semantics** by default (matches post-2022 Roblox behaviour); immediate dispatch available via flag.
- **No physics solver** — `Touched` will be AABB-overlap on Heartbeat tick; no rigid-body simulation.
- **Enum data** is loaded from a static JSON dump (`data/enums.json`) so it stays in sync with the real API without scraping.
- **Toolchain via mise**, not a global install — `mise install` on a fresh clone gets the exact runtime version automatically.

## License

MIT
