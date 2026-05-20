--!nonstrict
local Instance = require("../instance")
local Signal = require("../signal")
local Types = require("../datatypes/init")
local Enum = require("../enums")

local Vector2 = Types.Vector2

local Input = {}

local function makeInputObject(inputType, keyCode, state, pos, delta)
    return {
        UserInputType = inputType or Enum.UserInputType.Keyboard,
        KeyCode = keyCode or Enum.KeyCode.Unknown,
        UserInputState = state or Enum.UserInputState.Begin,
        Position = pos or Vector2.zero,
        Delta = delta or Vector2.zero,
    }
end

local casInstance = nil

local casMethods = {}
function casMethods.BindAction(self, name, fn, createTouchButton, ...)
    return self:BindActionAtPriority(name, fn, createTouchButton, 0, ...)
end
function casMethods.BindActionAtPriority(self, name, fn, createTouchButton, priority, ...)
    rawget(self, "_actions")[name] = { fn = fn, priority = priority or 0, inputs = { ... } }
end
function casMethods.UnbindAction(self, name) rawget(self, "_actions")[name] = nil end
function casMethods.GetBoundActionInfo(self, name) return rawget(self, "_actions")[name] end
function casMethods._dispatch(self, inputObject)
    local actions = {}
    for name, action in rawget(self, "_actions") do
        for _, input in action.inputs do
            if input == inputObject.KeyCode or input == inputObject.UserInputType then
                table.insert(actions, { name = name, action = action })
            end
        end
    end
    table.sort(actions, function(a, b) return a.action.priority > b.action.priority end)
    for _, entry in actions do
        local result = entry.action.fn(entry.name, inputObject.UserInputState, inputObject)
        if result == Enum.ContextActionResult.Sink then
            return true
        end
    end
    return false
end

local uisMethods = {}
function uisMethods.IsKeyDown(self, keyCode) return rawget(self, "_keys")[keyCode] == true end
function uisMethods.IsMouseButtonPressed(self, button) return rawget(self, "_mouseButtons")[button] == true end
function uisMethods.GetMouseLocation(self) return rawget(self, "_mouse") end
function uisMethods.GetMouseDelta(self) return rawget(self, "_delta") end
function uisMethods.GetKeysPressed(self)
    local out = {}
    for key in rawget(self, "_keys") do table.insert(out, makeInputObject(Enum.UserInputType.Keyboard, key, Enum.UserInputState.Begin)) end
    return out
end
function uisMethods.GetGamepadConnected() return false end
function uisMethods.GetConnectedGamepads() return {} end
function uisMethods._pressKey(self, keyCode)
    rawget(self, "_keys")[keyCode] = true
    local obj = makeInputObject(Enum.UserInputType.Keyboard, keyCode, Enum.UserInputState.Begin, rawget(self, "_mouse"))
    self.InputBegan:Fire(obj, false)
    if casInstance then casInstance:_dispatch(obj) end
end
function uisMethods._releaseKey(self, keyCode)
    rawget(self, "_keys")[keyCode] = nil
    local obj = makeInputObject(Enum.UserInputType.Keyboard, keyCode, Enum.UserInputState.End, rawget(self, "_mouse"))
    self.InputEnded:Fire(obj, false)
end
function uisMethods._setMouseLocation(self, x, y)
    local old = rawget(self, "_mouse")
    local now = Vector2.new(x, y)
    rawset(self, "_mouse", now)
    rawset(self, "_delta", now - old)
    self.InputChanged:Fire(makeInputObject(Enum.UserInputType.MouseMovement, Enum.KeyCode.Unknown, Enum.UserInputState.Change, now, now - old), false)
end
function uisMethods._clickButton(self, button)
    rawget(self, "_mouseButtons")[button] = true
    self.InputBegan:Fire(makeInputObject(button, Enum.KeyCode.Unknown, Enum.UserInputState.Begin, rawget(self, "_mouse")), false)
    rawget(self, "_mouseButtons")[button] = nil
    self.InputEnded:Fire(makeInputObject(button, Enum.KeyCode.Unknown, Enum.UserInputState.End, rawget(self, "_mouse")), false)
end
function uisMethods._tap(self, x, y)
    self:_setMouseLocation(x, y)
    self:_clickButton(Enum.UserInputType.MouseButton1)
end

local guiServiceMethods = {}
function guiServiceMethods.GetGuiInset() return Vector2.zero, Vector2.zero end

local function userInputService()
    local inst = Instance._create("UserInputService")
    rawset(inst, "_extraMethods", uisMethods)
    rawset(inst, "_keys", {})
    rawset(inst, "_mouseButtons", {})
    rawset(inst, "_mouse", Vector2.zero)
    rawset(inst, "_delta", Vector2.zero)
    local props = rawget(inst, "_props")
    local writable = rawget(inst, "_writable")
    for _, name in { "KeyboardEnabled", "MouseEnabled", "TouchEnabled", "GamepadEnabled", "MouseDeltaSensitivity", "MouseBehavior", "MouseIconEnabled" } do writable[name] = true end
    props.KeyboardEnabled = true
    props.MouseEnabled = true
    props.TouchEnabled = false
    props.GamepadEnabled = false
    props.MouseDeltaSensitivity = 1
    props.MouseIconEnabled = true
    props.MouseBehavior = Enum.MouseBehavior.Default
    for _, name in { "InputBegan", "InputChanged", "InputEnded", "JumpRequest", "WindowFocused", "WindowFocusReleased", "TouchStarted", "TouchMoved", "TouchEnded" } do
        rawget(inst, "_signals")[name] = Signal.new({ immediate = true })
    end
    return inst
end

local function contextActionService()
    local inst = Instance._create("ContextActionService")
    rawset(inst, "_extraMethods", casMethods)
    rawset(inst, "_actions", {})
    casInstance = inst
    return inst
end

local function guiService()
    local inst = Instance._create("GuiService")
    rawset(inst, "_extraMethods", guiServiceMethods)
    rawget(inst, "_writable").SelectedObject = true
    rawget(inst, "_signals").MenuOpened = Signal.new({ immediate = true })
    rawget(inst, "_signals").MenuClosed = Signal.new({ immediate = true })
    return inst
end

function Input.register(registry)
    registry.register("UserInputService", "UserInputService", userInputService)
    registry.register("ContextActionService", "ContextActionService", contextActionService)
    registry.register("GuiService", "GuiService", guiService)
end

return Input
