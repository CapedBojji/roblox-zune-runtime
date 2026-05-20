--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Vector3 = require("../../src/datatypes/vector3")
local Vector2 = require("../../src/datatypes/vector2")
local Vector3int16 = require("../../src/datatypes/vector3int16")

describe("Vector3", function()
    test("constructor + components", function()
        local v = Vector3.new(1, 2, 3)
        expect(v.X).toBe(1); expect(v.Y).toBe(2); expect(v.Z).toBe(3)
    end)

    test("constants share identity", function()
        expect(Vector3.zero).toBe(Vector3.new(0, 0, 0))
        expect(Vector3.one).toBe(Vector3.new(1, 1, 1))
        expect(Vector3.xAxis).toBe(Vector3.new(1, 0, 0))
    end)

    test("arithmetic", function()
        local a, b = Vector3.new(1, 2, 3), Vector3.new(4, 5, 6)
        expect(a + b).toBe(Vector3.new(5, 7, 9))
        expect(b - a).toBe(Vector3.new(3, 3, 3))
        expect(-a).toBe(Vector3.new(-1, -2, -3))
        expect(a * 2).toBe(Vector3.new(2, 4, 6))
        expect(2 * a).toBe(Vector3.new(2, 4, 6))
        expect(b / 2).toBe(Vector3.new(2, 2.5, 3))
    end)

    test("Magnitude + Unit", function()
        expect(Vector3.new(3, 4, 0).Magnitude).toBe(5)
        local u = Vector3.new(3, 0, 0).Unit
        expect(u).toBe(Vector3.new(1, 0, 0))
    end)

    test("Unit of zero is zero (no NaN crash)", function()
        local u = Vector3.zero.Unit
        expect(u).toBe(Vector3.zero)
    end)

    test("Dot, Cross", function()
        expect(Vector3.new(1, 0, 0):Dot(Vector3.new(0, 1, 0))).toBe(0)
        expect(Vector3.new(1, 0, 0):Cross(Vector3.new(0, 1, 0))).toBe(Vector3.new(0, 0, 1))
    end)

    test("Lerp", function()
        expect(Vector3.zero:Lerp(Vector3.new(10, 0, 0), 0.5)).toBe(Vector3.new(5, 0, 0))
    end)

    test("FuzzyEq", function()
        expect(Vector3.new(1, 1, 1):FuzzyEq(Vector3.new(1.000001, 1, 1))).toBe(true)
        expect(Vector3.new(1, 1, 1):FuzzyEq(Vector3.new(2, 1, 1))).toBe(false)
    end)

    test("tostring format", function()
        expect(tostring(Vector3.new(1, 2, 3))).toBe("1, 2, 3")
    end)

    test("frozen — cannot assign new key", function()
        local v = Vector3.new(1, 2, 3)
        expect(function() (v :: any).Q = 1 end).toThrow()
    end)
end)

describe("Vector2", function()
    test("arithmetic + magnitude", function()
        expect((Vector2.new(3, 4)).Magnitude).toBe(5)
        expect(Vector2.new(1, 2) + Vector2.new(3, 4)).toBe(Vector2.new(4, 6))
        expect(Vector2.new(2, 4) * 0.5).toBe(Vector2.new(1, 2))
    end)
end)

describe("Vector3int16", function()
    test("clamps to int16 range and floors", function()
        local v = Vector3int16.new(1.7, -2.3, 40000)
        expect(v.X).toBe(2); expect(v.Y).toBe(-2); expect(v.Z).toBe(32767)
    end)
end)
