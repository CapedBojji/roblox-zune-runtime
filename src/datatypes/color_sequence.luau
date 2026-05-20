--!nonstrict
local Color3 = require("./color3")
local typeOf = require("./_typeof")

local ColorSequenceKeypoint = {}
local kpMt = { __type = "ColorSequenceKeypoint" }

function ColorSequenceKeypoint.new(time, value)
    local self = setmetatable({ Time = time, Value = value }, kpMt)
    table.freeze(self)
    return self
end

kpMt.__eq = function(a, b) return a.Time == b.Time and a.Value == b.Value end

local ColorSequence = {}
local mt = { __type = "ColorSequence" }

local function new(...)
    local args = { ... }
    local keypoints
    if #args == 1 and type(args[1]) == "table" and typeOf(args[1]) ~= "Color3" then
        keypoints = args[1]
    elseif #args == 1 then
        keypoints = {
            ColorSequenceKeypoint.new(0, args[1]),
            ColorSequenceKeypoint.new(1, args[1]),
        }
    elseif #args == 2 then
        keypoints = {
            ColorSequenceKeypoint.new(0, args[1]),
            ColorSequenceKeypoint.new(1, args[2]),
        }
    else
        error("ColorSequence.new bad args", 2)
    end
    assert(keypoints[1].Time == 0, "first keypoint must be at Time=0")
    assert(keypoints[#keypoints].Time == 1, "last keypoint must be at Time=1")
    local self = setmetatable({ Keypoints = table.freeze(table.clone(keypoints)) }, mt)
    table.freeze(self)
    return self
end

mt.__index = function() return nil end

ColorSequence.new = new
ColorSequence.Keypoint = ColorSequenceKeypoint

return ColorSequence
