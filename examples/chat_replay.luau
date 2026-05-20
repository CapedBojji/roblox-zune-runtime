--!nonstrict
local mock = require("../src/test")
mock.reset()

local player = mock.players.add({ name = "Alice" })
local message = nil
player.Chatted:Connect(function(text)
    message = text
end)

mock.players.chat(player, "hello")
assert(message == "hello")
