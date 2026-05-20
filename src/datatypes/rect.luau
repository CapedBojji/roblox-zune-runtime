--!nonstrict
local Vector2 = require("./vector2")
local Rect = {}
local mt = {}
mt.__type = "Rect"

local function new(...)
    local args = { ... }
    local minV, maxV
    if #args == 2 then
        minV, maxV = args[1], args[2]
    else
        minV = Vector2.new(args[1] or 0, args[2] or 0)
        maxV = Vector2.new(args[3] or 0, args[4] or 0)
    end
    local self = setmetatable({
        Min = minV,
        Max = maxV,
        Width = maxV.X - minV.X,
        Height = maxV.Y - minV.Y,
    }, mt)
    table.freeze(self)
    return self
end

mt.__index = function() return nil end
mt.__eq = function(a, b) return a.Min == b.Min and a.Max == b.Max end
mt.__tostring = function(a) return tostring(a.Min) .. ", " .. tostring(a.Max) end

Rect.new = new
return Rect
