--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")

describe("RunService scheduler", function()
    test("Heartbeat and Stepped fire in order", function()
        mock.reset()
        local rs = game:GetService("RunService")
        local order = {}
        rs.Stepped:Connect(function(_, dt) table.insert(order, "stepped:" .. tostring(dt)) end)
        rs.Heartbeat:Connect(function(dt) table.insert(order, "heartbeat:" .. tostring(dt)) end)
        mock.runFrames(1, 0.25)
        expect(order[1]).toBe("stepped:0.25")
        expect(order[2]).toBe("heartbeat:0.25")
    end)

    test("client render bindings run by priority", function()
        mock.reset({ mode = "client" })
        local rs = game:GetService("RunService")
        local order = {}
        rs:BindToRenderStep("b", 2, function() table.insert(order, "b") end)
        rs:BindToRenderStep("a", 1, function() table.insert(order, "a") end)
        mock.runFrames(1)
        expect(table.concat(order, ",")).toBe("a,b")
        expect(rs:IsClient()).toBe(true)
    end)
end)
