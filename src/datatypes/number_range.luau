--!nonstrict
local NumberRange = {}
local mt = {}
mt.__type = "NumberRange"

local function new(min, max)
    max = max or min
    if max < min then error("NumberRange Max must be >= Min", 2) end
    local self = setmetatable({ Min = min, Max = max }, mt)
    table.freeze(self)
    return self
end

mt.__index = function() return nil end
mt.__eq = function(a, b) return a.Min == b.Min and a.Max == b.Max end
mt.__tostring = function(a) return a.Min .. " " .. a.Max end

NumberRange.new = new
return NumberRange
