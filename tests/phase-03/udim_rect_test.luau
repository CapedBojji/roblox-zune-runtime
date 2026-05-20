--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local UDim = require("../../src/datatypes/udim")
local UDim2 = require("../../src/datatypes/udim2")
local Rect = require("../../src/datatypes/rect")
local Vector2 = require("../../src/datatypes/vector2")

describe("UDim", function()
    test("constructor + arithmetic", function()
        local a = UDim.new(0.5, 10)
        local b = UDim.new(0.25, 5)
        expect((a + b)).toBe(UDim.new(0.75, 15))
        expect((a - b)).toBe(UDim.new(0.25, 5))
        expect(-a).toBe(UDim.new(-0.5, -10))
    end)
end)

describe("UDim2", function()
    test("scalar constructor", function()
        local u = UDim2.new(0.5, 10, 0.25, 5)
        expect(u.X).toBe(UDim.new(0.5, 10))
        expect(u.Y).toBe(UDim.new(0.25, 5))
    end)

    test("fromScale / fromOffset", function()
        expect(UDim2.fromScale(0.5, 0.5)).toBe(UDim2.new(0.5, 0, 0.5, 0))
        expect(UDim2.fromOffset(10, 20)).toBe(UDim2.new(0, 10, 0, 20))
    end)

    test("arithmetic", function()
        local a = UDim2.fromScale(0.5, 0.5)
        local b = UDim2.fromOffset(10, 10)
        expect(a + b).toBe(UDim2.new(0.5, 10, 0.5, 10))
    end)

    test("Lerp", function()
        local a = UDim2.fromScale(0, 0)
        local b = UDim2.fromScale(1, 1)
        expect(a:Lerp(b, 0.5)).toBe(UDim2.fromScale(0.5, 0.5))
    end)
end)

describe("Rect", function()
    test("min/max + width/height", function()
        local r = Rect.new(0, 0, 10, 5)
        expect(r.Min).toBe(Vector2.new(0, 0))
        expect(r.Max).toBe(Vector2.new(10, 5))
        expect(r.Width).toBe(10)
        expect(r.Height).toBe(5)
    end)

    test("Vector2 constructor", function()
        local r = Rect.new(Vector2.new(1, 2), Vector2.new(3, 4))
        expect(r.Min.X).toBe(1)
        expect(r.Max.Y).toBe(4)
    end)
end)
