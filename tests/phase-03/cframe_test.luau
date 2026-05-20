--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local CFrame = require("../../src/datatypes/cframe")
local Vector3 = require("../../src/datatypes/vector3")

local function fuzzyV3(a, b, eps)
    eps = eps or 1e-5
    return math.abs(a.X - b.X) <= eps and math.abs(a.Y - b.Y) <= eps and math.abs(a.Z - b.Z) <= eps
end

describe("CFrame.new", function()
    test("identity from no args", function()
        local c = CFrame.new()
        expect(c.Position).toBe(Vector3.zero)
        expect(c.LookVector).toBe(Vector3.new(0, 0, -1))
    end)

    test("xyz translation", function()
        local c = CFrame.new(1, 2, 3)
        expect(c.Position).toBe(Vector3.new(1, 2, 3))
    end)

    test("Vector3 constructor", function()
        local c = CFrame.new(Vector3.new(4, 5, 6))
        expect(c.Position).toBe(Vector3.new(4, 5, 6))
    end)

    test("12-component constructor", function()
        local c = CFrame.new(1, 2, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1)
        expect(c.Position).toBe(Vector3.new(1, 2, 3))
    end)
end)

describe("CFrame.lookAt", function()
    test("LookVector points to target", function()
        local c = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -10))
        expect(fuzzyV3(c.LookVector, Vector3.new(0, 0, -1))).toBe(true)
    end)

    test("LookVector to positive X target", function()
        local c = CFrame.lookAt(Vector3.zero, Vector3.new(10, 0, 0))
        expect(fuzzyV3(c.LookVector, Vector3.new(1, 0, 0))).toBe(true)
    end)
end)

describe("CFrame mul", function()
    test("identity * Vector3 = Vector3", function()
        expect(CFrame.new() * Vector3.new(1, 2, 3)).toBe(Vector3.new(1, 2, 3))
    end)

    test("translation + Vector3", function()
        local c = CFrame.new(10, 0, 0)
        expect(c * Vector3.new(1, 0, 0)).toBe(Vector3.new(11, 0, 0))
    end)

    test("CFrame * CFrame composes translation", function()
        local a = CFrame.new(1, 0, 0)
        local b = CFrame.new(0, 1, 0)
        expect((a * b).Position).toBe(Vector3.new(1, 1, 0))
    end)
end)

describe("CFrame:Inverse", function()
    test("translation inverse", function()
        local c = CFrame.new(1, 2, 3)
        expect(c:Inverse().Position).toBe(Vector3.new(-1, -2, -3))
    end)

    test("(c * c:Inverse()).Position ≈ 0", function()
        local c = CFrame.lookAt(Vector3.new(1, 2, 3), Vector3.new(5, 7, -2))
        local prod = c * c:Inverse()
        expect(fuzzyV3(prod.Position, Vector3.zero, 1e-4)).toBe(true)
    end)
end)

describe("CFrame:ToObjectSpace round-trip", function()
    test("ToObjectSpace(ToWorldSpace(x)) ≈ x", function()
        local c = CFrame.new(1, 2, 3)
        local x = CFrame.new(4, 5, 6)
        local back = c:ToObjectSpace(c:ToWorldSpace(x))
        expect(fuzzyV3(back.Position, x.Position, 1e-4)).toBe(true)
    end)
end)

describe("CFrame addition", function()
    test("CFrame + Vector3 translates", function()
        expect((CFrame.new(1, 0, 0) + Vector3.new(0, 2, 0)).Position).toBe(Vector3.new(1, 2, 0))
    end)
end)

describe("CFrame.Angles", function()
    test("zero angles = identity rotation", function()
        local c = CFrame.Angles(0, 0, 0)
        expect(fuzzyV3(c.LookVector, Vector3.new(0, 0, -1))).toBe(true)
    end)

    test("Angles(0, math.pi, 0) flips LookVector", function()
        local c = CFrame.Angles(0, math.pi, 0)
        expect(fuzzyV3(c.LookVector, Vector3.new(0, 0, 1), 1e-4)).toBe(true)
    end)
end)
