--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")

describe("Networking classes", function()
    test("BindableEvent and BindableFunction", function()
        mock.reset()
        local event = Instance.new("BindableEvent")
        local got
        event.Event:Connect(function(v) got = v end)
        event:Fire(5)
        expect(got).toBe(5)
        local fn = Instance.new("BindableFunction")
        fn.OnInvoke = function(x) return x + 1 end
        expect(fn:Invoke(4)).toBe(5)
    end)

    test("RemoteEvent and RemoteFunction single context", function()
        mock.reset({ mode = "client" })
        local remote = Instance.new("RemoteEvent")
        local got
        remote.OnServerEvent:Connect(function(player, msg) got = player.Name .. ":" .. msg end)
        remote:FireServer("hi")
        zune.task.wait(0)
        expect(got).toBe("LocalPlayer:hi")
        local rf = Instance.new("RemoteFunction")
        rf.OnServerInvoke = function(player, x) return x * 2 end
        expect(rf:InvokeServer(3)).toBe(6)
    end)
end)
