--!strict
local testing = zune.testing
local task = zune.task
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Signal = require("../../src/signal")

describe("Signal (immediate)", function()
    test("Connect + Fire invokes handler with args", function()
        local sig = Signal.new({ immediate = true })
        local got
        sig:Connect(function(a, b)
            got = { a, b }
        end)
        sig:Fire(1, 2)
        expect(got[1]).toBe(1)
        expect(got[2]).toBe(2)
    end)

    test("multiple connections each fire", function()
        local sig = Signal.new({ immediate = true })
        local count = 0
        sig:Connect(function() count += 1 end)
        sig:Connect(function() count += 1 end)
        sig:Connect(function() count += 1 end)
        sig:Fire()
        expect(count).toBe(3)
    end)

    test("Disconnect stops further invocations", function()
        local sig = Signal.new({ immediate = true })
        local count = 0
        local conn = sig:Connect(function() count += 1 end)
        sig:Fire()
        conn:Disconnect()
        sig:Fire()
        expect(count).toBe(1)
        expect(conn.Connected).toBe(false)
    end)

    test("Once fires exactly once and auto-disconnects", function()
        local sig = Signal.new({ immediate = true })
        local count = 0
        local conn = sig:Once(function() count += 1 end)
        sig:Fire()
        sig:Fire()
        sig:Fire()
        expect(count).toBe(1)
        expect(conn.Connected).toBe(false)
    end)

    test("throwing handler does not block others", function()
        local sig = Signal.new({ immediate = true })
        local saw = false
        sig:Connect(function() error("boom") end)
        sig:Connect(function() saw = true end)
        sig:Fire()
        expect(saw).toBe(true)
    end)

    test("disconnect during own handler is safe", function()
        local sig = Signal.new({ immediate = true })
        local count = 0
        local conn
        conn = sig:Connect(function()
            count += 1
            conn:Disconnect()
        end)
        sig:Fire()
        sig:Fire()
        expect(count).toBe(1)
    end)

    test("connect during fire does not invoke new handler for in-flight fire", function()
        local sig = Signal.new({ immediate = true })
        local newRan = false
        sig:Connect(function()
            sig:Connect(function() newRan = true end)
        end)
        sig:Fire()
        expect(newRan).toBe(false)
        sig:Fire()
        expect(newRan).toBe(true)
    end)

    test("DisconnectAll severs every connection", function()
        local sig = Signal.new({ immediate = true })
        local count = 0
        local c1 = sig:Connect(function() count += 1 end)
        local c2 = sig:Connect(function() count += 1 end)
        sig:DisconnectAll()
        sig:Fire()
        expect(count).toBe(0)
        expect(c1.Connected).toBe(false)
        expect(c2.Connected).toBe(false)
    end)

    test("ConnectParallel behaves like Connect", function()
        local sig = Signal.new({ immediate = true })
        local v
        sig:ConnectParallel(function(x) v = x end)
        sig:Fire(42)
        expect(v).toBe(42)
    end)

    test("Disconnect is idempotent", function()
        local sig = Signal.new({ immediate = true })
        local conn = sig:Connect(function() end)
        conn:Disconnect()
        conn:Disconnect()
        expect(conn.Connected).toBe(false)
    end)
end)

describe("Signal Wait (immediate)", function()
    test("Wait resumes with fired args", function()
        local sig = Signal.new({ immediate = true })
        local result
        local co = coroutine.create(function()
            result = { sig:Wait() }
        end)
        coroutine.resume(co)
        sig:Fire("a", "b", "c")
        expect(result[1]).toBe("a")
        expect(result[2]).toBe("b")
        expect(result[3]).toBe("c")
    end)

    test("multiple waiters all resume", function()
        local sig = Signal.new({ immediate = true })
        local hits = 0
        for _ = 1, 3 do
            local co = coroutine.create(function()
                sig:Wait()
                hits += 1
            end)
            coroutine.resume(co)
        end
        sig:Fire()
        expect(hits).toBe(3)
    end)
end)
