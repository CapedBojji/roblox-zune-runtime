--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Vector3 = require("../../src/datatypes/vector3")
local Region3 = require("../../src/datatypes/region3")
local NumberRange = require("../../src/datatypes/number_range")
local NumberSequence = require("../../src/datatypes/number_sequence")
local ColorSequence = require("../../src/datatypes/color_sequence")
local Color3 = require("../../src/datatypes/color3")

describe("Region3", function()
    test("Size and CFrame center", function()
        local r = Region3.new(Vector3.new(0, 0, 0), Vector3.new(10, 10, 10))
        expect(r.Size).toBe(Vector3.new(10, 10, 10))
        expect(r.CFrame.Position).toBe(Vector3.new(5, 5, 5))
    end)
end)

describe("NumberRange", function()
    test("single arg fills both ends", function()
        local r = NumberRange.new(5)
        expect(r.Min).toBe(5); expect(r.Max).toBe(5)
    end)

    test("Max < Min errors", function()
        expect(function() NumberRange.new(10, 5) end).toThrow()
    end)
end)

describe("NumberSequence", function()
    test("single number creates flat sequence", function()
        local ns = NumberSequence.new(1)
        expect(#ns.Keypoints).toBe(2)
        expect(ns.Keypoints[1].Value).toBe(1)
        expect(ns.Keypoints[2].Value).toBe(1)
    end)

    test("two-arg ramps 0..1", function()
        local ns = NumberSequence.new(0, 1)
        expect(ns.Keypoints[1].Time).toBe(0)
        expect(ns.Keypoints[2].Time).toBe(1)
    end)
end)

describe("ColorSequence", function()
    test("two-arg ramps 0..1", function()
        local cs = ColorSequence.new(Color3.new(0, 0, 0), Color3.new(1, 1, 1))
        expect(cs.Keypoints[1].Value).toBe(Color3.new(0, 0, 0))
        expect(cs.Keypoints[2].Value).toBe(Color3.new(1, 1, 1))
    end)
end)
