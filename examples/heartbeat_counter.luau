--!nonstrict
local mock = require("../src/test")
mock.reset()

local count = 0
game:GetService("RunService").Heartbeat:Connect(function()
    count += 1
end)

mock.runFrames(5)
assert(count == 5, "Heartbeat count mismatch")
