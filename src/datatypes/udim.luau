--!nonstrict
local UDim = {}
local mt = {}
mt.__type = "UDim"

local function new(scale, offset)
    local self = setmetatable({ Scale = scale or 0, Offset = offset or 0 }, mt)
    table.freeze(self)
    return self
end

mt.__index = function() return nil end
mt.__add = function(a, b) return new(a.Scale + b.Scale, a.Offset + b.Offset) end
mt.__sub = function(a, b) return new(a.Scale - b.Scale, a.Offset - b.Offset) end
mt.__unm = function(a) return new(-a.Scale, -a.Offset) end
mt.__eq = function(a, b) return a.Scale == b.Scale and a.Offset == b.Offset end
mt.__tostring = function(a) return string.format("%g, %d", a.Scale, a.Offset) end

UDim.new = new
return UDim
