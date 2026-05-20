# Roadmap

Phased build plan for the headless Roblox runtime mock on Zune. Each phase ships independently; each row links to its full design doc under [`docs/`](docs).

| Phase | Title                            | Status   | Doc |
|------:|----------------------------------|----------|-----|
| 0     | Bootstrap                        | done     | [docs/phase-00-bootstrap.md](docs/phase-00-bootstrap.md) |
| 1     | Signal (RBXScriptSignal)         | done     | [docs/phase-01-signal.md](docs/phase-01-signal.md) |
| 2     | Instance hierarchy               | done     | [docs/phase-02-instance.md](docs/phase-02-instance.md) |
| 3     | DataTypes + Enums                | done     | [docs/phase-03-datatypes.md](docs/phase-03-datatypes.md) |
| 4     | `game` global + Service registry | next     | [docs/phase-04-services-game.md](docs/phase-04-services-game.md) |
| 5     | RunService + scheduler tick      | pending  | [docs/phase-05-runservice-scheduler.md](docs/phase-05-runservice-scheduler.md) |
| 6     | Players service                  | pending  | [docs/phase-06-players.md](docs/phase-06-players.md) |
| 7     | Workspace + Parts                | pending  | [docs/phase-07-workspace-parts.md](docs/phase-07-workspace-parts.md) |
| 8     | Physics events (Touched/Raycast) | pending  | [docs/phase-08-physics-touched.md](docs/phase-08-physics-touched.md) |
| 9     | Storage / misc services          | pending  | [docs/phase-09-storage-services.md](docs/phase-09-storage-services.md) |
| 10    | Networking (Remote/Bindable)     | pending  | [docs/phase-10-networking.md](docs/phase-10-networking.md) |
| 11    | Client: input, camera, GUI tree  | pending  | [docs/phase-11-client-input.md](docs/phase-11-client-input.md) |
| 12    | Test harness + examples          | pending  | [docs/phase-12-test-harness.md](docs/phase-12-test-harness.md) |
| 13    | Pluggable hooks / mock control   | pending  | [docs/phase-13-hooks-api.md](docs/phase-13-hooks-api.md) |

## How to read a phase doc

Every phase doc follows the same template:

1. **Goal** — one-sentence outcome.
2. **Roblox surface** — exact API symbols this phase implements.
3. **Files added/changed** — paths under `src/`.
4. **Design notes** — key decisions, deviations from Roblox semantics.
5. **Dependencies** — earlier phases required.
6. **Acceptance tests** — what `zune test` must pass before the phase is "done".
7. **Out of scope** — explicit non-goals to prevent phase creep.

## Global assumptions

- **Deferred signal semantics** (Roblox post-2022) default; immediate dispatch via flag.
- **No physics solver** — `Touched` is AABB-overlap on Heartbeat; no rigid bodies.
- **`Enum` data** from a static JSON dump checked into `data/enums.json`.
- **Threading** — `task.desynchronize` / Actors stubbed as serial; real parallel Luau out of scope.
