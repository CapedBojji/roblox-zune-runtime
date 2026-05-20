--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")
local Vector3 = require("../../src/datatypes/vector3")

describe("Workspace and parts", function()
    test("Part defaults and Position/CFrame sync", function()
        mock.reset()
        local part = Instance.new("Part", workspace)
        expect(part.Size).toBe(Vector3.new(4, 1, 2))
        part.Position = Vector3.new(1, 2, 3)
        expect(part.CFrame.Position).toBe(Vector3.new(1, 2, 3))
    end)

    test("Model bounding box grows around parts", function()
        mock.reset()
        local model = Instance.new("Model", workspace)
        local a = Instance.new("Part", model)
        local b = Instance.new("Part", model)
        b.Position = Vector3.new(10, 0, 0)
        local _, size = model:GetBoundingBox()
        expect(size.X > 10).toBe(true)
    end)
end)
