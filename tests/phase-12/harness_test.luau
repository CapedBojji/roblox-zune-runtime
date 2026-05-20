--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")

describe("mock harness", function()
    test("install and runFrames compose runtime", function()
        mock.reset()
        local count = 0
        game:GetService("RunService").Heartbeat:Connect(function() count += 1 end)
        mock.runFrames(3)
        expect(count).toBe(3)
    end)

    test("reset creates fresh workspace", function()
        mock.reset()
        Instance.new("Part", workspace)
        expect(#workspace:GetChildren() > 0).toBe(true)
        mock.reset()
        expect(#workspace:GetChildren()).toBe(1) -- camera
    end)
end)
