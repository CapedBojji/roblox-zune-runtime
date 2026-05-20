--!nonstrict
local typeOf = require("./_typeof")
local NumberSequenceKeypoint = {}
local kpMt = { __type = "NumberSequenceKeypoint" }

function NumberSequenceKeypoint.new(time, value, envelope)
    local self = setmetatable({
        Time = time,
        Value = value,
        Envelope = envelope or 0,
    }, kpMt)
    table.freeze(self)
    return self
end

kpMt.__eq = function(a, b)
    return a.Time == b.Time and a.Value == b.Value and a.Envelope == b.Envelope
end

local NumberSequence = {}
local mt = { __type = "NumberSequence" }

local function new(...)
    local args = { ... }
    local keypoints
    if #args == 1 and type(args[1]) == "table" and typeOf(args[1]) ~= "NumberSequenceKeypoint" then
        keypoints = args[1]
    elseif #args == 1 then
        -- single number: constant
        keypoints = {
            NumberSequenceKeypoint.new(0, args[1]),
            NumberSequenceKeypoint.new(1, args[1]),
        }
    elseif #args == 2 then
        keypoints = {
            NumberSequenceKeypoint.new(0, args[1]),
            NumberSequenceKeypoint.new(1, args[2]),
        }
    else
        error("NumberSequence.new bad args", 2)
    end
    assert(keypoints[1].Time == 0, "first keypoint must be at Time=0")
    assert(keypoints[#keypoints].Time == 1, "last keypoint must be at Time=1")
    local self = setmetatable({ Keypoints = table.freeze(table.clone(keypoints)) }, mt)
    table.freeze(self)
    return self
end

mt.__index = function() return nil end

NumberSequence.new = new
NumberSequence.Keypoint = NumberSequenceKeypoint

return NumberSequence
