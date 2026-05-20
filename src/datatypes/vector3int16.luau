--!nonstrict
local Vector3int16 = {}
local mt = {}
mt.__type = "Vector3int16"

local function clampI16(n)
    n = math.floor(n + 0.5)
    if n < -32768 then return -32768 end
    if n > 32767 then return 32767 end
    return n
end

local function new(x, y, z)
    local self = setmetatable({
        X = clampI16(x or 0),
        Y = clampI16(y or 0),
        Z = clampI16(z or 0),
    }, mt)
    table.freeze(self)
    return self
end

mt.__add = function(a, b) return new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
mt.__sub = function(a, b) return new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
mt.__unm = function(a) return new(-a.X, -a.Y, -a.Z) end
mt.__mul = function(a, b)
    if type(b) == "number" then return new(a.X * b, a.Y * b, a.Z * b) end
    if type(a) == "number" then return new(b.X * a, b.Y * a, b.Z * a) end
    return new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
mt.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
mt.__tostring = function(a) return string.format("%d, %d, %d", a.X, a.Y, a.Z) end

Vector3int16.new = new
return Vector3int16
