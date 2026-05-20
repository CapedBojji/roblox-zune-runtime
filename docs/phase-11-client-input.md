# Phase 11 — Client: input, camera, GUI tree

## Goal
Add the client-only services + GUI instance tree so client code (UI scripts, input handlers, camera controllers) runs headlessly and can be driven by the test harness.

## Roblox surface

### UserInputService
- Signals: `InputBegan`, `InputChanged`, `InputEnded`, `JumpRequest`, `WindowFocused`, `WindowFocusReleased`, `TouchStarted`, `TouchMoved`, `TouchEnded`.
- Methods: `:IsKeyDown(keyCode)`, `:IsMouseButtonPressed(button)`, `:GetMouseLocation()`, `:GetMouseDelta()`, `:GetKeysPressed()`, `:GetGamepadConnected()`, `:GetConnectedGamepads()`.
- Properties: `KeyboardEnabled`, `MouseEnabled`, `TouchEnabled`, `GamepadEnabled`, `MouseDeltaSensitivity`, `MouseBehavior`, `MouseIconEnabled`.
- Mock helpers: `UserInputService:_pressKey(keyCode)`, `:_releaseKey(keyCode)`, `:_setMouseLocation(x,y)`, `:_clickButton(Enum.UserInputType.MouseButton1)`, `:_tap(x,y)`.

### ContextActionService
- `:BindAction(name, fn, createTouchButton, ...inputs)`, `:UnbindAction(name)`, `:BindActionAtPriority`, `:GetBoundActionInfo`. Priority queue per InputObject; first handler returning `Enum.ContextActionResult.Sink` swallows the input.

### Camera
- `Workspace.CurrentCamera`.
- Properties: `CFrame`, `Focus`, `FieldOfView`, `CameraType`, `CameraSubject`, `ViewportSize`.
- Methods: `:ScreenPointToRay(x,y,depth?)`, `:ViewportPointToRay(x,y,depth?)`, `:WorldToScreenPoint(p)`, `:WorldToViewportPoint(p)`. AABB/projection math against `ViewportSize`.

### GUI tree (data-only, no rendering)
- `ScreenGui`, `SurfaceGui`, `BillboardGui`.
- `Frame`, `ScrollingFrame`, `CanvasGroup`.
- `TextLabel`, `TextButton`, `TextBox`, `ImageLabel`, `ImageButton`.
- `UIListLayout`, `UIGridLayout`, `UIPadding`, `UIStroke`, `UICorner`, `UIScale`, `UISizeConstraint`, `UIAspectRatioConstraint`.
- Common GUI properties: `Position` (UDim2), `Size` (UDim2), `AnchorPoint` (Vector2), `BackgroundColor3`, `BackgroundTransparency`, `BorderSizePixel`, `Visible`, `ZIndex`, `LayoutOrder`, `Active`, `AutomaticSize`, plus text/image-specific properties.
- GUI signals: `MouseButton1Click`, `MouseButton1Down`, `MouseButton1Up`, `MouseButton2Click`, `MouseEnter`, `MouseLeave`, `Activated`, `InputBegan`, `InputChanged`, `InputEnded`. `TextBox.FocusLost`, `TextBox:CaptureFocus`, `:ReleaseFocus`.

### Other
- `Mouse` (returned by `Player:GetMouse()`): `X`, `Y`, `Button1Down`, `Button1Up`, `Move`, `KeyDown`, `KeyUp` (legacy API — kept minimal).
- `GuiService` — `:GetGuiInset`, signal `MenuOpened`/`MenuClosed`, `SelectedObject` setter/getter.

## Files added/changed
- `src/services/user_input_service.luau`
- `src/services/context_action_service.luau`
- `src/services/gui_service.luau`
- `src/classes/camera.luau` — replaces the Phase 7 stub.
- `src/classes/input_object.luau` — value type fired by input signals (`UserInputType`, `KeyCode`, `Position`, `Delta`, `UserInputState`).
- `src/classes/gui/` — one file per GUI class above.
- `src/classes/gui/layout/` — layout helpers (no actual layout computation; properties stored).
- `tests/phase-11/uis_test.luau`, `cas_test.luau`, `camera_test.luau`, `gui_click_test.luau`.

## Design notes
- **Headless** — no rendering means GUI Position/Size are stored but not laid out. `MouseButton1Click` is driven by the test harness calling `button:_click()` or via `UserInputService:_clickAt(x,y)` which uses naïve hit-test by walking the GUI tree (back-to-front by `ZIndex`, AABB against AbsolutePosition/AbsoluteSize when present). `AbsolutePosition`/`AbsoluteSize` default to derived best-effort from parent ScreenGui's ViewportSize using only Scale/Offset addition (no layout solver); tests that need precise hit-testing can set these directly via the mock helpers.
- **Client-only gate**: these services error when accessed in `IsServer()`-only mode (e.g. when `ZUNE_ROBLOX_MODE=server`). Switch via harness.
- **Input dispatch chain** (matches Roblox): `UserInputService.InputBegan` → all `:Connect` handlers → `ContextActionService` priority-sorted handlers → GUI tree (top-most under cursor) — until something Sinks. The harness exposes `mock.input.press(key)` that synthesises one frame's worth of input through this chain.
- **`InputObject`** is a value-ish table (mutable, since Roblox mutates `Position` between `InputBegan`/`InputChanged`/`InputEnded`).
- **`Camera:ScreenPointToRay`** uses a standard perspective projection with `FieldOfView` (vertical), aspect from `ViewportSize`, and the Camera's CFrame as view transform.
- **`AutomaticSize`, `UIListLayout`, etc.** are stored but do not compute child positions; if test cases need that, a tiny layout pass can be added behind `mock.layout.flush()` (not part of this phase by default).

## Dependencies
- Phase 1 (Signal).
- Phase 2 (Instance).
- Phase 3 (Vector2, Vector3, UDim2, Color3, Enum.KeyCode/UserInputType/etc.).
- Phase 4 (Service registry).
- Phase 5 (RunService — IsClient gate; render-step ordering).
- Phase 6 (Player — Mouse, PlayerGui).

## Acceptance tests
- `UserInputService.InputBegan:Connect(cb)`; `UIS:_pressKey(Enum.KeyCode.E)` invokes `cb(inputObject, gameProcessed=false)` with `KeyCode=E` and `UserInputState=Begin`.
- `:_releaseKey` fires `InputEnded`; `IsKeyDown` returns true between press and release.
- `ContextActionService:BindAction("Jump", fn, false, Enum.KeyCode.Space)`; pressing Space invokes `fn("Jump", Begin, inputObject)`. Returning `Sink` prevents UIS handlers from running.
- `Camera:ScreenPointToRay(viewportSize.X/2, viewportSize.Y/2)` returns a ray equal to camera.LookVector at the camera position.
- Clicking a `TextButton` via `button:_click()` fires `MouseButton1Click`.
- In server mode, requiring `UserInputService` errors with the Roblox-style "client only" message.
- `Player:GetMouse()` returns the same Mouse instance per call (cached).

## Out of scope
- Actual GUI layout / rendering / text wrapping / image loading.
- Gamepad input simulation beyond stubs (`:GetConnectedGamepads()` returns `{}`).
- Mobile-specific gesture recognisers (`PinchGesture` etc.).
- Roblox `TopbarPlus` / CoreGui internals.
- VR APIs.
