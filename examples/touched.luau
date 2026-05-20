--!nonstrict
local mock = require("../src/test")
mock.reset()

local a = Instance.new("Part", workspace)
local b = Instance.new("Part", workspace)
local fired = false
a.Touched:Connect(function(other)
    fired = other == b
end)

b.Position = Vector3.new(0, 0, 0)
mock.runFrames(1)
assert(fired, "Touched did not fire")
