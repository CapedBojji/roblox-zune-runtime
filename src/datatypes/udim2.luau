--!nonstrict
local UDim = require("./udim")

local UDim2 = {}
local mt = {}
mt.__type = "UDim2"

local function new(...)
    local args = { ... }
    local x, y
    if #args == 2 then
        -- (UDim, UDim)
        x = args[1]; y = args[2]
    else
        -- (xScale, xOffset, yScale, yOffset)
        x = UDim.new(args[1] or 0, args[2] or 0)
        y = UDim.new(args[3] or 0, args[4] or 0)
    end
    local self = setmetatable({
        X = x,
        Y = y,
        Width = x,
        Height = y,
    }, mt)
    table.freeze(self)
    return self
end

local methods = {}

function methods.Lerp(a, b, t)
    return new(
        a.X.Scale + (b.X.Scale - a.X.Scale) * t,
        a.X.Offset + (b.X.Offset - a.X.Offset) * t,
        a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t,
        a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t
    )
end

mt.__index = function(_, key) return methods[key] end
mt.__add = function(a, b)
    return new(
        a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset,
        a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset
    )
end
mt.__sub = function(a, b)
    return new(
        a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset,
        a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset
    )
end
mt.__unm = function(a)
    return new(-a.X.Scale, -a.X.Offset, -a.Y.Scale, -a.Y.Offset)
end
mt.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
mt.__tostring = function(a)
    return string.format("{%g, %d}, {%g, %d}",
        a.X.Scale, a.X.Offset, a.Y.Scale, a.Y.Offset)
end

UDim2.new = new
UDim2.fromScale = function(sx, sy) return new(sx, 0, sy, 0) end
UDim2.fromOffset = function(ox, oy) return new(0, ox, 0, oy) end

return UDim2
