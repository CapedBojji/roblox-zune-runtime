--!nonstrict
local mock = require("../src/test")
mock.reset()

local part = Instance.new("Part", workspace)
local tween = game:GetService("TweenService"):Create(part, TweenInfo.new(1), {
    Position = Vector3.new(5, 0, 0),
})
tween:Play()
mock.runFrames(60, 1 / 60)
assert(part.Position:FuzzyEq(Vector3.new(5, 0, 0)))
