--!nonstrict
local Color3 = {}
local mt = {}
mt.__type = "Color3"

local function clamp01(n)
    if n < 0 then return 0 end
    if n > 1 then return 1 end
    return n
end

local function new(r, g, b)
    local self = setmetatable({
        R = clamp01(r or 0),
        G = clamp01(g or 0),
        B = clamp01(b or 0),
    }, mt)
    table.freeze(self)
    return self
end

local function fromRGB(r, g, b)
    return new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

local function fromHSV(h, s, v)
    h = h % 1
    s = clamp01(s); v = clamp01(v)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    local r, g, b
    if i % 6 == 0 then r, g, b = v, t, p
    elseif i % 6 == 1 then r, g, b = q, v, p
    elseif i % 6 == 2 then r, g, b = p, v, t
    elseif i % 6 == 3 then r, g, b = p, q, v
    elseif i % 6 == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end
    return new(r, g, b)
end

local function fromHex(hex)
    hex = hex:gsub("^#", "")
    assert(#hex == 6, "Color3.fromHex expects 6 hex chars")
    local r = tonumber(hex:sub(1, 2), 16)
    local g = tonumber(hex:sub(3, 4), 16)
    local b = tonumber(hex:sub(5, 6), 16)
    return fromRGB(r, g, b)
end

local methods = {}

function methods.Lerp(a, b, t)
    return new(
        a.R + (b.R - a.R) * t,
        a.G + (b.G - a.G) * t,
        a.B + (b.B - a.B) * t
    )
end

function methods.ToHSV(c)
    local r, g, b = c.R, c.G, c.B
    local mx = math.max(r, g, b)
    local mn = math.min(r, g, b)
    local d = mx - mn
    local h = 0
    if d == 0 then h = 0
    elseif mx == r then h = ((g - b) / d) % 6
    elseif mx == g then h = (b - r) / d + 2
    else h = (r - g) / d + 4 end
    h = h / 6
    if h < 0 then h += 1 end
    local s = mx == 0 and 0 or d / mx
    local v = mx
    return h, s, v
end

function methods.ToHex(c)
    return string.format("%02x%02x%02x",
        math.floor(c.R * 255 + 0.5),
        math.floor(c.G * 255 + 0.5),
        math.floor(c.B * 255 + 0.5))
end

mt.__index = function(_, key) return methods[key] end
mt.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
mt.__tostring = function(a) return string.format("%g, %g, %g", a.R, a.G, a.B) end

Color3.new = new
Color3.fromRGB = fromRGB
Color3.fromHSV = fromHSV
Color3.fromHex = fromHex
Color3.toHSV = function(c) return methods.ToHSV(c) end

return Color3
