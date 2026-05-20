--!strict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Registry = require("../../src/class_registry")

describe("class_registry", function()
    test("built-in classes registered", function()
        expect(Registry.has("Instance")).toBe(true)
        expect(Registry.has("Folder")).toBe(true)
        expect(Registry.has("Configuration")).toBe(true)
        expect(Registry.has("StringValue")).toBe(true)
    end)

    test("Instance is abstract, Folder is constructible", function()
        expect(Registry.isConstructible("Instance")).toBe(false)
        expect(Registry.isConstructible("Folder")).toBe(true)
    end)

    test("isA walks parent chain", function()
        expect(Registry.isA("Folder", "Folder")).toBe(true)
        expect(Registry.isA("Folder", "Instance")).toBe(true)
        expect(Registry.isA("Folder", "Model")).toBe(false)
        expect(Registry.isA("StringValue", "Instance")).toBe(true)
    end)

    test("isA on unknown class returns false", function()
        expect(Registry.isA("Folder", "NotAClass")).toBe(false)
    end)

    test("mergedDefaults includes class defaults", function()
        local d = Registry.mergedDefaults("StringValue")
        expect(d.Value).toBe("")
    end)
end)
