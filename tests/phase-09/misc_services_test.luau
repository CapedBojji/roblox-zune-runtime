--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")
local Vector3 = require("../../src/datatypes/vector3")

describe("misc services", function()
    test("DataStore and HttpService helpers work", function()
        mock.reset()
        local store = game:GetService("DataStoreService"):GetDataStore("Coins")
        store:SetAsync("u1", 100)
        expect(store:GetAsync("u1")).toBe(100)
        local http = game:GetService("HttpService")
        local encoded = http:JSONEncode({ a = 1 })
        expect(http:JSONDecode(encoded).a).toBe(1)
    end)

    test("TweenService updates properties over frames", function()
        mock.reset()
        local part = Instance.new("Part", workspace)
        local tween = game:GetService("TweenService"):Create(part, TweenInfo.new(1), { Position = Vector3.new(10, 0, 0) })
        local done = false
        tween.Completed:Connect(function() done = true end)
        tween:Play()
        mock.runFrames(60, 1 / 60)
        expect(part.Position:FuzzyEq(Vector3.new(10, 0, 0))).toBe(true)
        expect(done).toBe(true)
    end)
end)
