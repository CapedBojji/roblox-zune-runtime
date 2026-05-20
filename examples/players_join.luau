--!nonstrict
local mock = require("../src/test")
mock.reset()

local players = game:GetService("Players")
local added = nil
players.PlayerAdded:Connect(function(player)
    added = player
end)

local player = mock.players.add({ name = "Alice" })
zune.task.wait(0)
assert(added == player)
assert(players:GetPlayerByUserId(player.UserId) == player)
