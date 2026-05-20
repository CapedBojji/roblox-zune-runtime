--!nonstrict
local mock = require("../src/test")
mock.reset({ mode = "client" })

local remote = Instance.new("RemoteFunction")
remote.OnServerInvoke = function(player, value)
    return player.Name, value + 1
end

local name, value = remote:InvokeServer(41)
assert(name == "LocalPlayer")
assert(value == 42)
