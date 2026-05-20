--!nonstrict
local Color3 = require("./datatypes/color3")

local palette = {
    ["White"] = Color3.fromRGB(242, 243, 243),
    ["Black"] = Color3.fromRGB(27, 42, 53),
    ["Bright red"] = Color3.fromRGB(196, 40, 28),
    ["Bright blue"] = Color3.fromRGB(13, 105, 172),
    ["Bright green"] = Color3.fromRGB(75, 151, 75),
    ["Medium stone grey"] = Color3.fromRGB(163, 162, 165),
}

local BrickColor = {}
local mt = { __type = "BrickColor" }

local function make(name, color)
    local self = setmetatable({ Name = name, Color = color }, mt)
    table.freeze(self)
    return self
end

function BrickColor.new(value)
    if type(value) == "string" then
        return make(value, palette[value] or palette["Medium stone grey"])
    end
    if type(value) == "table" and value.R then
        return make("Custom", value)
    end
    return make("Medium stone grey", palette["Medium stone grey"])
end

function BrickColor.palette()
    return BrickColor.new("Medium stone grey")
end

mt.__eq = function(a, b) return a.Name == b.Name and a.Color == b.Color end
mt.__tostring = function(a) return a.Name end

return BrickColor
