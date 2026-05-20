--!nonstrict
local mock = require("../src/test")
mock.reset()

local remote = Instance.new("RemoteEvent")
local got = nil
remote.OnClientEvent:Connect(function(value)
    got = value
end)

mock.network.fireClient(remote, nil, "ping")
zune.task.wait(0)
assert(got == "ping")
