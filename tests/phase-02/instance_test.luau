--!strict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Instance = require("../../src/instance")

describe("Instance.new", function()
    test("creates with className-defaulted Name", function()
        local f = Instance.new("Folder")
        expect(f.Name).toBe("Folder")
        expect(f.ClassName).toBe("Folder")
        expect(f.Parent).toBe(nil)
        expect(f.Archivable).toBe(true)
    end)

    test("unknown ClassName errors", function()
        expect(function() Instance.new("Nonexistent") end).toThrow()
    end)

    test("abstract ClassName errors", function()
        expect(function() Instance.new("Instance") end).toThrow()
    end)

    test("optional parent at construction", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder", p)
        expect(c.Parent).toBe(p)
        expect(#p:GetChildren()).toBe(1)
    end)

    test("StringValue default Value", function()
        local s = Instance.new("StringValue")
        expect(s.Value).toBe("")
    end)

    test("assigning to ClassName errors", function()
        local f = Instance.new("Folder")
        expect(function() f.ClassName = "Model" end).toThrow()
    end)

    test("assigning unknown property errors", function()
        local f = Instance.new("Folder")
        expect(function() f.NotAProp = 1 end).toThrow()
    end)

    test("assigning Value on StringValue works", function()
        local s = Instance.new("StringValue")
        s.Value = "hi"
        expect(s.Value).toBe("hi")
    end)

    test("IsA respects inheritance", function()
        local f = Instance.new("Folder")
        expect(f:IsA("Folder")).toBe(true)
        expect(f:IsA("Instance")).toBe(true)
        expect(f:IsA("Model")).toBe(false)
    end)
end)
