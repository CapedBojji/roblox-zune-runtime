--!nonstrict
local Instance = require("../instance")
local Signal = require("../signal")
local State = require("../runtime_state")
local Scheduler = require("../scheduler")

local RunService = {}

local methods = {}

function methods.IsServer() return State.isServer() end
function methods.IsClient() return State.isClient() end
function methods.IsStudio() return State.getMode() == "studio" end
function methods.IsRunMode() return State.getMode() ~= "edit" end
function methods.IsEdit() return State.getMode() == "edit" end

function methods.BindToRenderStep(self, name, priority, fn)
    methods.UnbindFromRenderStep(self, name)
    table.insert(rawget(self, "_renderBindings"), { name = name, priority = priority or 0, fn = fn })
    table.sort(rawget(self, "_renderBindings"), function(a, b)
        if a.priority == b.priority then return a.name < b.name end
        return a.priority < b.priority
    end)
end

function methods.UnbindFromRenderStep(self, name)
    local bindings = rawget(self, "_renderBindings")
    for i = #bindings, 1, -1 do
        if bindings[i].name == name then
            table.remove(bindings, i)
        end
    end
end

function RunService.new()
    local inst = Instance._create("RunService")
    rawset(inst, "_extraMethods", methods)
    rawset(inst, "_renderBindings", {})
    for _, name in { "Heartbeat", "Stepped", "RenderStepped", "PreSimulation", "PostSimulation", "PreRender", "PostRender" } do
        rawget(inst, "_signals")[name] = Signal.new({ immediate = true })
    end
    Scheduler.bindRunService(inst)
    return inst
end

function RunService.register(registry)
    registry.register("RunService", "RunService", RunService.new)
end

return RunService
