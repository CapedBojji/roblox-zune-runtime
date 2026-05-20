--!nonstrict
-- Vector2 value type.

local Vector2 = {}
local mt = {}
mt.__type = "Vector2"

local function new(x: number?, y: number?)
    local self = setmetatable({ X = x or 0, Y = y or 0 }, mt)
    table.freeze(self)
    return self
end

local typeOf = require("./_typeof")
local function isV2(v): boolean
    return typeOf(v) == "Vector2"
end

local methods = {}

function methods.Dot(a, b) return a.X * b.X + a.Y * b.Y end
function methods.Cross(a, b) return a.X * b.Y - a.Y * b.X end
function methods.Lerp(a, b, t)
    return new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t)
end
function methods.FuzzyEq(a, b, eps)
    eps = eps or 1e-5
    return math.abs(a.X - b.X) <= eps and math.abs(a.Y - b.Y) <= eps
end
function methods.Abs(a) return new(math.abs(a.X), math.abs(a.Y)) end

mt.__index = function(self, key)
    if key == "Magnitude" then
        return math.sqrt(self.X * self.X + self.Y * self.Y)
    end
    if key == "Unit" then
        local m = math.sqrt(self.X * self.X + self.Y * self.Y)
        if m == 0 then return new(0, 0) end
        return new(self.X / m, self.Y / m)
    end
    return methods[key]
end

mt.__add = function(a, b) return new(a.X + b.X, a.Y + b.Y) end
mt.__sub = function(a, b) return new(a.X - b.X, a.Y - b.Y) end
mt.__unm = function(a) return new(-a.X, -a.Y) end
mt.__mul = function(a, b)
    if type(b) == "number" then return new(a.X * b, a.Y * b) end
    if type(a) == "number" then return new(b.X * a, b.Y * a) end
    return new(a.X * b.X, a.Y * b.Y)
end
mt.__div = function(a, b)
    if type(b) == "number" then return new(a.X / b, a.Y / b) end
    return new(a.X / b.X, a.Y / b.Y)
end
mt.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
mt.__tostring = function(a) return string.format("%g, %g", a.X, a.Y) end

Vector2.new = new
Vector2.is = isV2
Vector2.zero = new(0, 0)
Vector2.one = new(1, 1)
Vector2.xAxis = new(1, 0)
Vector2.yAxis = new(0, 1)

return Vector2
