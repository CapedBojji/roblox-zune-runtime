--!nonstrict
local Game = require("./game")
local Scheduler = require("./scheduler")
local State = require("./runtime_state")
local Enum = require("./enums")
local Types = require("./datatypes/init")
local Instance = require("./instance")
local BrickColor = require("./brick_color")
local Params = require("./params")

local function install(env)
    env = env or _G
    local game = Game.get()
    env.game = game
    env.workspace = game:GetService("Workspace")
    env.Instance = Instance
    env.Enum = Enum
    env.Vector2 = Types.Vector2
    env.Vector3 = Types.Vector3
    env.Vector3int16 = Types.Vector3int16
    env.CFrame = Types.CFrame
    env.Color3 = Types.Color3
    env.UDim = Types.UDim
    env.UDim2 = Types.UDim2
    env.Rect = Types.Rect
    env.Region3 = Types.Region3
    env.NumberRange = Types.NumberRange
    env.NumberSequence = Types.NumberSequence
    env.NumberSequenceKeypoint = Types.NumberSequence.Keypoint
    env.ColorSequence = Types.ColorSequence
    env.ColorSequenceKeypoint = Types.ColorSequence.Keypoint
    env.TweenInfo = Types.TweenInfo
    env.BrickColor = BrickColor
    env.RaycastParams = Params.RaycastParams
    env.OverlapParams = Params.OverlapParams
    env.task = zune.task
    return env
end

local mock = {}
mock.hooks = {}

function mock.install(opts)
    opts = opts or {}
    State.setMode(opts.mode or "server")
    Game.reset()
    return install(opts.env or _G)
end

function mock.reset(opts)
    opts = opts or {}
    State.setMode(opts.mode or State.getMode())
    Scheduler.reset()
    Game.reset()
    install(_G)
end

function mock.runFrames(n, dt)
    Scheduler.runFrames(n, dt)
end

function mock.advanceTime(seconds, dt)
    dt = dt or (1 / Scheduler.frameRate)
    mock.runFrames(math.ceil(seconds / dt), dt)
end

function mock.now()
    return Scheduler.time
end

function mock.setFrameRate(fps)
    Scheduler.frameRate = fps
end

function mock.pauseLoop() State.autoStartLoop = false end
function mock.resumeLoop() State.autoStartLoop = true end

function mock.shutdown()
    Game.get():_close()
    mock.reset()
end

mock.players = {}
function mock.players.add(opts) return Game.get():GetService("Players"):_AddMockPlayer(opts or {}) end
function mock.players.remove(player) return Game.get():GetService("Players"):_RemoveMockPlayer(player) end
function mock.players.loadCharacter(player, opts) return player:LoadCharacter(opts) end
function mock.players.killCharacter(player) if player.Character then player.Character:Destroy(); player.Character = nil end end
function mock.players.setLocal(player) return Game.get():GetService("Players"):_setLocalPlayer(player) end
function mock.players.chat(player, message) player.Chatted:Fire(message) end

mock.input = {}
function mock.input.press(keyCode) Game.get():GetService("UserInputService"):_pressKey(keyCode) end
function mock.input.release(keyCode) Game.get():GetService("UserInputService"):_releaseKey(keyCode) end
function mock.input.tap(keyCode) mock.input.press(keyCode); mock.input.release(keyCode) end
function mock.input.hold(keyCode, seconds) mock.input.press(keyCode); mock.advanceTime(seconds); mock.input.release(keyCode) end
function mock.input.move(x, y) Game.get():GetService("UserInputService"):_setMouseLocation(x, y) end
function mock.input.click(x, y) local uis = Game.get():GetService("UserInputService"); if x then uis:_setMouseLocation(x, y) end; uis:_clickButton(Enum.UserInputType.MouseButton1) end
function mock.input.mouseMove(x, y) mock.input.move(x, y) end
function mock.input.mouseClick(button, x, y) local uis = Game.get():GetService("UserInputService"); if x then uis:_setMouseLocation(x, y) end; uis:_clickButton(button or Enum.UserInputType.MouseButton1) end
function mock.input.drag(opts)
    local steps = opts.steps or math.ceil(opts.duration * Scheduler.frameRate)
    mock.input.move(opts.from.X, opts.from.Y)
    for i = 1, steps do
        local t = i / steps
        if opts.easing then t = opts.easing(t) end
        local p = opts.from:Lerp(opts.to, t)
        mock.input.move(p.X, p.Y)
        mock.runFrames(1, opts.duration / steps)
    end
end

mock.world = {}
function mock.world.spawn(className, props)
    local inst = Instance.new(className)
    for k, v in props or {} do inst[k] = v end
    if not inst.Parent then inst.Parent = Game.get():GetService("Workspace") end
    return inst
end
function mock.world.move(part, value) if value.Position then part.CFrame = value else part.Position = value end end
function mock.world.destroy(inst) inst:Destroy() end
function mock.world.touch(a, b) a.Touched:Fire(b); b.Touched:Fire(a) end
function mock.world.untouch(a, b) a.TouchEnded:Fire(b); b.TouchEnded:Fire(a) end
function mock.world.raycast(origin, direction, params) return Game.get():GetService("Workspace"):Raycast(origin, direction, params) end
function mock.world.snapshot() return { tree = Game.get():GetDescendants() } end
function mock.world.restore() end

mock.network = {}
function mock.network.fireServer(remote, ...) return remote:FireServer(...) end
function mock.network.fireClient(remote, player, ...) return remote:FireClient(player, ...) end
function mock.network.invokeServer(remote, ...) return remote:InvokeServer(...) end
function mock.network.tap(remote) local tap = { calls = {} }; remote.OnClientEvent:Connect(function(...) table.insert(tap.calls, { ... }) end); return tap end
function mock.network.untap() end
function mock.network.setLatency() end
function mock.network.setDropRate(rate) mock._dropRate = rate end

mock.http = {}
function mock.http.setHandler(fn) Game.get():GetService("HttpService"):_setHandler(fn) end
mock.http.on = mock.http.setHandler
function mock.http.recorded() return {} end
function mock.http.fail(pattern, opts) mock.http.setHandler(function() error(opts and opts.error or "HTTP failed") end) end

mock.datastore = {}
function mock.datastore.seed(name, scope, key, value) Game.get():GetService("DataStoreService"):GetDataStore(name, scope):SetAsync(key, value) end
function mock.datastore.snapshot() return {} end
function mock.datastore.restore() end
function mock.datastore.failNext() end
function mock.datastore.setThrottle() end

function mock.waitForSignal(signal, timeout)
    local got = nil
    signal:Once(function(...) got = { ... } end)
    local elapsed = 0
    while not got and (not timeout or elapsed < timeout) do
        mock.runFrames(1)
        elapsed += 1 / Scheduler.frameRate
    end
    if not got then return nil end
    return table.unpack(got)
end

function mock.waitFrames(n) mock.runFrames(n) end

local expectApi = {}

setmetatable(expectApi, {
    __call = function(_, signal)
    local fired = false
    local args
    signal:Once(function(...) fired = true; args = { ... } end)
    return {
        toFire = function(_, expected)
            mock.runFrames(1)
            assert(fired, "expected signal to fire")
            if expected then
                for i, v in expected do assert(args[i] == v, "signal arg mismatch") end
            end
        end,
        notToFire = function()
            mock.runFrames(1)
            assert(not fired, "expected signal not to fire")
        end,
    }
    end,
})

function expectApi.eventually(fn, timeout)
    local elapsed = 0
    timeout = timeout or 1
    while elapsed < timeout do
        if fn() then return true end
        mock.runFrames(1)
        elapsed += 1 / Scheduler.frameRate
    end
    error("condition did not become true", 2)
end

mock.expect = expectApi

function mock.context(mode, opts)
    return { mode = mode, game = Game.get(), workspace = Game.get():GetService("Workspace"), opts = opts or {} }
end

function mock.timeline(events)
    return {
        run = function()
            table.sort(events, function(a, b) return (a.at or a.from or 0) < (b.at or b.from or 0) end)
            for _, event in events do
                local at = event.at or event.from or 0
                if at > mock.now() then mock.advanceTime(at - mock.now()) end
                if event["do"] then event["do"](0) end
                if event.drag then mock.input.drag(event.drag) end
                if event.fire then event.fire.remote:FireAllClients(table.unpack(event.fire.args or {})) end
            end
        end,
    }
end

mock.recorder = {
    start = function()
        return { stop = function() return {} end }
    end,
    replay = function() end,
}

function mock.hooks.register(name, fn) mock.hooks[name] = fn end
function mock.hooks.call(name, ...) return mock.hooks[name](...) end
function mock.hooks.unregister(name) mock.hooks[name] = nil end
function mock.hooks.list() local out = {}; for name in mock.hooks do if type(mock.hooks[name]) == "function" then table.insert(out, name) end end; return out end

return mock
