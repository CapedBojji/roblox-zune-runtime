--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Enum = require("../../src/enums")

describe("Enum", function()
    test("KeyCode contains expected items", function()
        expect(Enum.KeyCode.E.Name).toBe("E")
        expect(Enum.KeyCode.Space.Name).toBe("Space")
    end)

    test("EnumItem fields", function()
        local item = Enum.KeyCode.A
        expect(item.Name).toBe("A")
        expect(item.EnumType).toBe(Enum.KeyCode)
        expect(type(item.Value)).toBe("number")
    end)

    test("identity — same item across reads", function()
        expect(Enum.KeyCode.W).toBe(Enum.KeyCode.W)
    end)

    test("GetEnumItems returns sorted list", function()
        local items = Enum.UserInputState:GetEnumItems()
        expect(#items > 0).toBe(true)
        for i = 2, #items do
            expect(items[i].Value > items[i - 1].Value).toBe(true)
        end
    end)

    test("Enum root is read-only", function()
        expect(function() (Enum :: any).Foo = 1 end).toThrow()
    end)

    test("EnumType is read-only", function()
        expect(function() (Enum.KeyCode :: any).Foo = 1 end).toThrow()
    end)

    test("EnumItem is frozen", function()
        expect(function() (Enum.KeyCode.E :: any).Name = "X" end).toThrow()
    end)

    test("Material, NormalId, EasingStyle present", function()
        expect(Enum.Material.Plastic.Name).toBe("Plastic")
        expect(Enum.NormalId.Top.Name).toBe("Top")
        expect(Enum.EasingStyle.Sine.Name).toBe("Sine")
    end)
end)
