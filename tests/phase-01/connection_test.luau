--!strict
-- Connection-specific behaviour not covered in signal_test.luau:
-- back-ref clearing, GC-friendliness.

local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Signal = require("../../src/signal")

describe("Connection", function()
    test("Connected starts true, becomes false on Disconnect", function()
        local sig = Signal.new({ immediate = true })
        local conn = sig:Connect(function() end)
        expect(conn.Connected).toBe(true)
        conn:Disconnect()
        expect(conn.Connected).toBe(false)
    end)

    test("Disconnect clears back-ref and fn for GC", function()
        local sig = Signal.new({ immediate = true })
        local conn = sig:Connect(function() end)
        conn:Disconnect()
        expect(conn._signal).toBe(nil)
        expect(conn._fn).toBe(nil)
    end)

    test("Disconnect twice is no-op", function()
        local sig = Signal.new({ immediate = true })
        local conn = sig:Connect(function() end)
        conn:Disconnect()
        conn:Disconnect()
        expect(conn.Connected).toBe(false)
    end)

    test("Disconnect removes from signal's listener list", function()
        local sig = Signal.new({ immediate = true })
        local c1 = sig:Connect(function() end)
        local c2 = sig:Connect(function() end)
        expect(#sig._connections).toBe(2)
        c1:Disconnect()
        expect(#sig._connections).toBe(1)
        expect(sig._connections[1]).toBe(c2)
    end)
end)
