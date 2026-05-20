--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local mock = require("../../src/test")

describe("game service registry", function()
    test("GetService caches services and parents them to game", function()
        mock.reset()
        local rs1 = game:GetService("RunService")
        local rs2 = game:GetService("RunService")
        expect(rs1).toBe(rs2)
        expect(rs1.Parent).toBe(game)
    end)

    test("FindService returns nil before lazy service access", function()
        mock.reset()
        expect(game:FindService("Players")).toBe(nil)
        local players = game:GetService("Players")
        expect(game:FindService("Players")).toBe(players)
    end)

    test("BindToClose callbacks run on shutdown", function()
        mock.reset()
        local ran = false
        game:BindToClose(function() ran = true end)
        mock.shutdown()
        expect(ran).toBe(true)
    end)
end)
