--!nonstrict
-- Vector3 value type. Frozen + metatable.

local Vector3 = {}
local mt = {}
mt.__type = "Vector3"

local function new(x: number?, y: number?, z: number?)
    local self = setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, mt)
    table.freeze(self)
    return self
end

local typeOf = require("./_typeof")
local function isV3(v): boolean
    return typeOf(v) == "Vector3"
end

local methods = {}

function methods.Dot(a, b)
    return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end

function methods.Cross(a, b)
    return new(
        a.Y * b.Z - a.Z * b.Y,
        a.Z * b.X - a.X * b.Z,
        a.X * b.Y - a.Y * b.X
    )
end

function methods.Lerp(a, b, t)
    return new(
        a.X + (b.X - a.X) * t,
        a.Y + (b.Y - a.Y) * t,
        a.Z + (b.Z - a.Z) * t
    )
end

function methods.FuzzyEq(a, b, eps)
    eps = eps or 1e-5
    return math.abs(a.X - b.X) <= eps
        and math.abs(a.Y - b.Y) <= eps
        and math.abs(a.Z - b.Z) <= eps
end

function methods.Abs(a)
    return new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z))
end

function methods.Sign(a)
    local function s(n) return n > 0 and 1 or (n < 0 and -1 or 0) end
    return new(s(a.X), s(a.Y), s(a.Z))
end

function methods.Max(a, ...)
    local mx, my, mz = a.X, a.Y, a.Z
    for _, v in { ... } do
        mx = math.max(mx, v.X); my = math.max(my, v.Y); mz = math.max(mz, v.Z)
    end
    return new(mx, my, mz)
end

function methods.Min(a, ...)
    local mx, my, mz = a.X, a.Y, a.Z
    for _, v in { ... } do
        mx = math.min(mx, v.X); my = math.min(my, v.Y); mz = math.min(mz, v.Z)
    end
    return new(mx, my, mz)
end

mt.__index = function(self, key)
    if key == "Magnitude" then
        return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
    end
    if key == "Unit" then
        local m = math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
        if m == 0 then
            return new(0, 0, 0)
        end
        return new(self.X / m, self.Y / m, self.Z / m)
    end
    return methods[key]
end

mt.__add = function(a, b) return new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
mt.__sub = function(a, b) return new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
mt.__unm = function(a) return new(-a.X, -a.Y, -a.Z) end

mt.__mul = function(a, b)
    if type(b) == "number" then return new(a.X * b, a.Y * b, a.Z * b) end
    if type(a) == "number" then return new(b.X * a, b.Y * a, b.Z * a) end
    return new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

mt.__div = function(a, b)
    if type(b) == "number" then return new(a.X / b, a.Y / b, a.Z / b) end
    return new(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end

mt.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
mt.__tostring = function(a) return string.format("%g, %g, %g", a.X, a.Y, a.Z) end

Vector3.new = new
Vector3.is = isV3
Vector3.zero = new(0, 0, 0)
Vector3.one = new(1, 1, 1)
Vector3.xAxis = new(1, 0, 0)
Vector3.yAxis = new(0, 1, 0)
Vector3.zAxis = new(0, 0, 1)

function Vector3.FromNormalId(_normalId)
    -- Stubbed; full Enum.NormalId support added when needed.
    return Vector3.zero
end

return Vector3
