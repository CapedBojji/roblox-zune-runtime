--!strict
-- Deferred dispatch semantics: handlers must NOT run synchronously inside :Fire;
-- they run on the next task.defer flush. Verified by yielding via task.wait(0).

local testing = zune.testing
local task = zune.task
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Signal = require("../../src/signal")

describe("Signal (deferred default)", function()
    test("handler does NOT run synchronously inside Fire", function()
        local sig = Signal.new()
        local ran = false
        sig:Connect(function() ran = true end)
        sig:Fire()
        expect(ran).toBe(false)
        task.wait(0)
        expect(ran).toBe(true)
    end)

    test("multiple deferred handlers all run after Fire", function()
        local sig = Signal.new()
        local count = 0
        sig:Connect(function() count += 1 end)
        sig:Connect(function() count += 1 end)
        sig:Connect(function() count += 1 end)
        sig:Fire()
        expect(count).toBe(0)
        task.wait(0)
        expect(count).toBe(3)
    end)

    test("Disconnect before flush prevents handler from running", function()
        local sig = Signal.new()
        local ran = false
        local conn = sig:Connect(function() ran = true end)
        sig:Fire()
        conn:Disconnect()
        task.wait(0)
        -- Roblox parity is ambiguous here. The snapshot is captured at Fire time,
        -- but the dispatch is deferred — pcall checks _disconnected flag, so
        -- disconnect before flush should still suppress the call.
        expect(ran).toBe(false)
    end)

    test("Wait under deferred mode resumes after Fire flushes", function()
        local sig = Signal.new()
        local hits = 0
        local co = coroutine.create(function()
            sig:Wait()
            hits += 1
        end)
        coroutine.resume(co)
        sig:Fire()
        expect(hits).toBe(0)
        task.wait(0)
        expect(hits).toBe(1)
    end)
end)
