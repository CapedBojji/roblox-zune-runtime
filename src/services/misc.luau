--!nonstrict
local Instance = require("../instance")
local Signal = require("../signal")
local Scheduler = require("../scheduler")
local Types = require("../datatypes/init")
local Enum = require("../enums")

local Vector3 = Types.Vector3
local TweenInfo = Types.TweenInfo

local Misc = {}

local function writable(inst, props)
    local w = rawget(inst, "_writable")
    for _, p in props do w[p] = true end
end

local function service(name, methods, props)
    local inst = Instance._create(name)
    rawset(inst, "_extraMethods", methods or {})
    writable(inst, props or {})
    return inst
end

local replicatedFirstMethods = { RemoveDefaultLoadingScreen = function() end }

local starterGuiMethods = {}
function starterGuiMethods.SetCore(self, key, value) rawget(self, "_core")[key] = value end
function starterGuiMethods.GetCore(self, key) return rawget(self, "_core")[key] end
function starterGuiMethods.SetCoreGuiEnabled(self, key, value) rawget(self, "_coreGui")[key] = value end
function starterGuiMethods.GetCoreGuiEnabled(self, key) return rawget(self, "_coreGui")[key] ~= false end

local httpMethods = {}
function httpMethods.GenerateGUID(_, braces)
    local hex = "0123456789abcdef"
    local out = {}
    for i = 1, 32 do
        local n = math.random(1, 16)
        out[i] = hex:sub(n, n)
    end
    local s = table.concat(out)
    if braces then return "{" .. s .. "}" end
    return s
end
function httpMethods.JSONEncode(_, value) return zune.serde.json.encode(value) end
function httpMethods.JSONDecode(_, value) return zune.serde.json.decode(value) end
function httpMethods.UrlEncode(_, value) return tostring(value):gsub("([^%w%-_%.~])", function(c) return string.format("%%%02X", string.byte(c)) end) end
function httpMethods._setHandler(self, fn) rawset(self, "_handler", fn) end
function httpMethods.GetAsync(self, url, nocache, headers)
    local h = rawget(self, "_handler")
    if not h then error("Http requests are disabled in this mock", 2) end
    local res = h("GET", url, nil, headers or {})
    return type(res) == "table" and res.body or res
end
function httpMethods.PostAsync(self, url, body, contentType, compress, headers)
    local h = rawget(self, "_handler")
    if not h then error("Http requests are disabled in this mock", 2) end
    local res = h("POST", url, body, headers or {})
    return type(res) == "table" and res.body or res
end

local dataStoreBacking = {}
local storeMethods = {}
function storeMethods.GetAsync(self, key) return rawget(self, "_data")[key] end
function storeMethods.SetAsync(self, key, value) rawget(self, "_data")[key] = value end
function storeMethods.RemoveAsync(self, key) local old = rawget(self, "_data")[key]; rawget(self, "_data")[key] = nil; return old end
function storeMethods.UpdateAsync(self, key, fn)
    local newValue = fn(rawget(self, "_data")[key])
    if newValue ~= nil then rawget(self, "_data")[key] = newValue end
    return rawget(self, "_data")[key]
end
function storeMethods.IncrementAsync(self, key, delta)
    delta = delta or 1
    rawget(self, "_data")[key] = (rawget(self, "_data")[key] or 0) + delta
    return rawget(self, "_data")[key]
end

local dataStoreServiceMethods = {}
function dataStoreServiceMethods.GetDataStore(_, name, scope)
    local id = name .. ":" .. (scope or "global")
    dataStoreBacking[id] = dataStoreBacking[id] or {}
    return setmetatable({ _data = dataStoreBacking[id] }, { __index = storeMethods })
end

local collectionMethods = {}
function collectionMethods.AddTag(self, inst, tag)
    rawget(self, "_tags")[inst] = rawget(self, "_tags")[inst] or {}
    if not rawget(self, "_tags")[inst][tag] then
        rawget(self, "_tags")[inst][tag] = true
        self:GetInstanceAddedSignal(tag):Fire(inst)
    end
end
function collectionMethods.RemoveTag(self, inst, tag)
    if rawget(self, "_tags")[inst] and rawget(self, "_tags")[inst][tag] then
        rawget(self, "_tags")[inst][tag] = nil
        self:GetInstanceRemovedSignal(tag):Fire(inst)
    end
end
function collectionMethods.HasTag(self, inst, tag) return rawget(self, "_tags")[inst] and rawget(self, "_tags")[inst][tag] == true end
function collectionMethods.GetTags(self, inst)
    local out = {}
    for tag in rawget(self, "_tags")[inst] or {} do table.insert(out, tag) end
    return out
end
function collectionMethods.GetTagged(self, tag)
    local out = {}
    for inst, tags in rawget(self, "_tags") do
        if tags[tag] then table.insert(out, inst) end
    end
    return out
end
function collectionMethods.GetInstanceAddedSignal(self, tag)
    rawget(self, "_added")[tag] = rawget(self, "_added")[tag] or Signal.new({ immediate = true })
    return rawget(self, "_added")[tag]
end
function collectionMethods.GetInstanceRemovedSignal(self, tag)
    rawget(self, "_removed")[tag] = rawget(self, "_removed")[tag] or Signal.new({ immediate = true })
    return rawget(self, "_removed")[tag]
end

local tweenMethods = {}
function tweenMethods.Play(self)
    rawset(self, "_state", "Playing")
    rawset(self, "_elapsed", 0)
end
function tweenMethods.Pause(self) rawset(self, "_state", "Paused") end
function tweenMethods.Cancel(self) rawset(self, "_state", "Cancelled"); self.Completed:Fire(Enum.UserInputState.Cancel) end

local activeTweens = {}

local function lerp(a, b, t)
    if type(a) == "number" then return a + (b - a) * t end
    if type(a) == "table" and a.Lerp then return a:Lerp(b, t) end
    if type(a) == "table" and a.FuzzyEq and a.X then return a:Lerp(b, t) end
    return t >= 1 and b or a
end

local tweenServiceMethods = {}
function tweenServiceMethods.Create(self, target, info, goals)
    info = info or TweenInfo.new(1)
    local starts = {}
    for key in goals do starts[key] = target[key] end
    local tween = {
        Completed = Signal.new({ immediate = true }),
        _target = target,
        _info = info,
        _goals = goals,
        _starts = starts,
        _elapsed = 0,
        _state = "Paused",
    }
    setmetatable(tween, { __index = tweenMethods })
    table.insert(activeTweens, tween)
    return tween
end

local debrisMethods = {}
function debrisMethods.AddItem(_, inst, lifetime)
    Scheduler.delay(lifetime or 0, function()
        if inst and inst.Destroy then inst:Destroy() end
    end)
end

local teamsMethods = {}

local function stepTweens(dt)
    for i = #activeTweens, 1, -1 do
        local tween = activeTweens[i]
        if tween._state == "Playing" then
            tween._elapsed += dt
            local info = tween._info
            local t = math.clamp(tween._elapsed / math.max(info.Time, 1e-6), 0, 1)
            for key, goal in tween._goals do
                tween._target[key] = lerp(tween._starts[key], goal, t)
            end
            if t >= 1 then
                tween._state = "Completed"
                tween.Completed:Fire(Enum.UserInputState.End)
                table.remove(activeTweens, i)
            end
        end
    end
end

Scheduler.onStep(stepTweens)

local constructors = {
    ReplicatedStorage = function() return service("ReplicatedStorage") end,
    ServerStorage = function() return service("ServerStorage") end,
    ServerScriptService = function() return service("ServerScriptService") end,
    ReplicatedFirst = function() return service("ReplicatedFirst", replicatedFirstMethods) end,
    StarterPlayer = function()
        local inst = service("StarterPlayer")
        Instance._create("StarterPlayerScripts", inst).Name = "StarterPlayerScripts"
        Instance._create("StarterCharacterScripts", inst).Name = "StarterCharacterScripts"
        return inst
    end,
    StarterGui = function()
        local inst = service("StarterGui", starterGuiMethods)
        rawset(inst, "_core", {})
        rawset(inst, "_coreGui", {})
        return inst
    end,
    StarterPack = function() return service("StarterPack") end,
    Lighting = function()
        local inst = service("Lighting", nil, { "Ambient", "Brightness", "ClockTime", "TimeOfDay", "FogColor", "FogStart", "FogEnd", "GlobalShadows" })
        rawget(inst, "_props").ClockTime = 0
        rawget(inst, "_props").TimeOfDay = "00:00:00"
        rawget(inst, "_signals").LightingChanged = Signal.new({ immediate = true })
        return inst
    end,
    SoundService = function() return service("SoundService", nil, { "AmbientReverb", "DistanceFactor", "DopplerScale", "RolloffScale", "Volume" }) end,
    TweenService = function() return service("TweenService", tweenServiceMethods) end,
    HttpService = function() return service("HttpService", httpMethods) end,
    CollectionService = function()
        local inst = service("CollectionService", collectionMethods)
        rawset(inst, "_tags", setmetatable({}, { __mode = "k" }))
        rawset(inst, "_added", {})
        rawset(inst, "_removed", {})
        return inst
    end,
    MarketplaceService = function()
        local inst = service("MarketplaceService", { GetProductInfo = function(self, id) return rawget(self, "_products")[id] or error("ProductInfo not mocked", 2) end })
        rawset(inst, "_products", {})
        rawget(inst, "_signals").PromptPurchaseFinished = Signal.new({ immediate = true })
        return inst
    end,
    DataStoreService = function() return service("DataStoreService", dataStoreServiceMethods) end,
    Teams = function() return service("Teams", teamsMethods) end,
    Debris = function() return service("Debris", debrisMethods) end,
}

function Misc.register(registry)
    for name, ctor in constructors do
        registry.register(name, name, ctor)
    end
end

function Misc._reset()
    table.clear(dataStoreBacking)
    table.clear(activeTweens)
end

return Misc
