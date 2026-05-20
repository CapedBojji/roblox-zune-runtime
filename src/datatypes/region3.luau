--!nonstrict
-- Region3: axis-aligned box defined by min/max corners. CFrame is the center;
-- Size is the box extents along world axes.
-- CFrame import is lazy (require at call time) to avoid circular deps with
-- cframe.luau, which doesn't actually depend on Region3.

local Vector3 = require("./vector3")
local Region3 = {}
local mt = {}
mt.__type = "Region3"

local function new(minV, maxV)
    local CFrame = require("./cframe")
    local size = maxV - minV
    local center = (minV + maxV) * 0.5
    local self = setmetatable({
        CFrame = CFrame.new(center.X, center.Y, center.Z),
        Size = size,
    }, mt)
    table.freeze(self)
    return self
end

local methods = {}

function methods.ExpandToGrid(self, resolution)
    local size = self.Size
    local center = self.CFrame.Position
    local function snap(v, dir)
        return math.floor(v / resolution + (dir > 0 and 1 or 0)) * resolution
    end
    local halfX = size.X * 0.5
    local halfY = size.Y * 0.5
    local halfZ = size.Z * 0.5
    local minV = Vector3.new(
        math.floor((center.X - halfX) / resolution) * resolution,
        math.floor((center.Y - halfY) / resolution) * resolution,
        math.floor((center.Z - halfZ) / resolution) * resolution
    )
    local maxV = Vector3.new(
        math.ceil((center.X + halfX) / resolution) * resolution,
        math.ceil((center.Y + halfY) / resolution) * resolution,
        math.ceil((center.Z + halfZ) / resolution) * resolution
    )
    return new(minV, maxV)
end

mt.__index = function(_, key) return methods[key] end
mt.__tostring = function(a)
    return tostring(a.CFrame.Position) .. " ; " .. tostring(a.Size)
end

Region3.new = new
return Region3
