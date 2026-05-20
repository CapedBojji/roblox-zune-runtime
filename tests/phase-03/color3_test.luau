--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Color3 = require("../../src/datatypes/color3")

describe("Color3", function()
    test("new clamps to [0,1]", function()
        expect(Color3.new(2, -1, 0.5)).toBe(Color3.new(1, 0, 0.5))
    end)

    test("fromRGB", function()
        expect(Color3.fromRGB(255, 0, 0)).toBe(Color3.new(1, 0, 0))
        expect(Color3.fromRGB(0, 128, 0).G).toBeCloseTo(128 / 255, 5)
    end)

    test("ToHex round-trips", function()
        expect(Color3.fromRGB(255, 0, 0):ToHex()).toBe("ff0000")
        expect(Color3.fromHex("00ff00")).toBe(Color3.fromRGB(0, 255, 0))
        expect(Color3.fromHex("#0000ff")).toBe(Color3.fromRGB(0, 0, 255))
    end)

    test("Lerp", function()
        local mid = Color3.new(0, 0, 0):Lerp(Color3.new(1, 1, 1), 0.5)
        expect(mid).toBe(Color3.new(0.5, 0.5, 0.5))
    end)

    test("HSV round-trip pure red", function()
        local h, s, v = Color3.fromRGB(255, 0, 0):ToHSV()
        expect(h).toBe(0); expect(s).toBe(1); expect(v).toBe(1)
        expect(Color3.fromHSV(0, 1, 1)).toBe(Color3.fromRGB(255, 0, 0))
    end)
end)
