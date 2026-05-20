--!nonstrict
local Instance = require("../instance")
local Scheduler = require("../scheduler")

local Workspace = {}
local touching = {}

local function pairKey(a, b)
    if tostring(a) < tostring(b) then
        return tostring(a) .. "\0" .. tostring(b)
    end
    return tostring(b) .. "\0" .. tostring(a)
end

local function allParts(workspace)
    local out = {}
    for _, inst in workspace:GetDescendants() do
        if inst:IsA("BasePart") then
            table.insert(out, inst)
        end
    end
    return out
end

local function overlaps(a, b)
    local amin = a.Position - a.Size * 0.5
    local amax = a.Position + a.Size * 0.5
    local bmin = b.Position - b.Size * 0.5
    local bmax = b.Position + b.Size * 0.5
    return amin.X <= bmax.X and amax.X >= bmin.X
        and amin.Y <= bmax.Y and amax.Y >= bmin.Y
        and amin.Z <= bmax.Z and amax.Z >= bmin.Z
end

local function stepTouches(workspace)
    local nextTouching = {}
    local parts = allParts(workspace)
    for i = 1, #parts do
        for j = i + 1, #parts do
            local a, b = parts[i], parts[j]
            if a.CanTouch ~= false and b.CanTouch ~= false and overlaps(a, b) then
                local key = pairKey(a, b)
                nextTouching[key] = { a, b }
                if not touching[key] then
                    a.Touched:Fire(b)
                    b.Touched:Fire(a)
                end
            end
        end
    end
    for key, pair in touching do
        if not nextTouching[key] then
            pair[1].TouchEnded:Fire(pair[2])
            pair[2].TouchEnded:Fire(pair[1])
        end
    end
    touching = nextTouching
end

function Workspace.new()
    local inst = Instance._create("Workspace")
    local camera = Instance.new("Camera", inst)
    camera.Name = "Camera"
    inst.CurrentCamera = camera
    Scheduler.onStep(function() stepTouches(inst) end)
    return inst
end

function Workspace.register(registry)
    registry.register("Workspace", "Workspace", Workspace.new)
end

function Workspace._reset()
    touching = {}
end

return Workspace
