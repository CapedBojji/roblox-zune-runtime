--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")
local Vector3 = require("../../src/datatypes/vector3")

describe("Physics queries", function()
    test("Touched and TouchEnded fire on overlap transitions", function()
        mock.reset()
        local a = Instance.new("Part", workspace)
        local b = Instance.new("Part", workspace)
        b.Position = Vector3.new(10, 0, 0)
        local touched, ended = false, false
        a.Touched:Connect(function(other) if other == b then touched = true end end)
        a.TouchEnded:Connect(function(other) if other == b then ended = true end end)
        b.Position = Vector3.new(0, 0, 0)
        mock.runFrames(1)
        expect(touched).toBe(true)
        b.Position = Vector3.new(20, 0, 0)
        mock.runFrames(1)
        expect(ended).toBe(true)
    end)

    test("Raycast hits nearest part", function()
        mock.reset()
        local p = Instance.new("Part", workspace)
        p.Position = Vector3.new(0, 0, -10)
        local hit = workspace:Raycast(Vector3.new(0, 0, 0), Vector3.new(0, 0, -20))
        expect(hit.Instance).toBe(p)
    end)
end)
