--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")

describe("Players", function()
    test("mock add/remove and lookup", function()
        mock.reset()
        local players = game:GetService("Players")
        local added
        players.PlayerAdded:Connect(function(p) added = p end)
        local p = players:_AddMockPlayer({ name = "Alice", userId = 10 })
        zune.task.wait(0)
        expect(added).toBe(p)
        expect(players:GetPlayerByUserId(10)).toBe(p)
        players:_RemoveMockPlayer(p)
        expect(#players:GetPlayers()).toBe(0)
    end)

    test("LoadCharacter creates model under workspace", function()
        mock.reset()
        local p = mock.players.add({ name = "Bob" })
        local character = p:LoadCharacter()
        expect(character.Parent).toBe(workspace)
        expect(game:GetService("Players"):GetPlayerFromCharacter(character)).toBe(p)
    end)
end)
