--!strict
-- Instance lifecycle signals — deferred dispatch, so flush via task.wait(0).

local testing = zune.testing
local task = zune.task
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Instance = require("../../src/instance")

describe("Instance signals", function()
    test("ChildAdded fires deferred with child arg", function()
        local p = Instance.new("Folder")
        local got
        p.ChildAdded:Connect(function(c) got = c end)
        local c = Instance.new("Folder", p)
        expect(got).toBe(nil)
        task.wait(0)
        expect(got).toBe(c)
    end)

    test("ChildRemoved fires on reparent away", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder")
        local c = Instance.new("Folder", a)
        local removed
        a.ChildRemoved:Connect(function(x) removed = x end)
        c.Parent = b
        task.wait(0)
        expect(removed).toBe(c)
    end)

    test("AncestryChanged fires on self and descendants", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder")
        local g = Instance.new("Folder", c)
        local cAnc, gAnc
        c.AncestryChanged:Connect(function(_, np) cAnc = np end)
        g.AncestryChanged:Connect(function(_, np) gAnc = np end)
        c.Parent = p
        task.wait(0)
        expect(cAnc).toBe(p)
        expect(gAnc).toBe(p)
    end)

    test("Changed fires with property name", function()
        local s = Instance.new("StringValue")
        local got
        s.Changed:Connect(function(prop) got = prop end)
        s.Value = "x"
        task.wait(0)
        expect(got).toBe("Value")
    end)

    test("GetPropertyChangedSignal isolates by property", function()
        local s = Instance.new("StringValue")
        local nameFires, valueFires = 0, 0
        s:GetPropertyChangedSignal("Name"):Connect(function() nameFires += 1 end)
        s:GetPropertyChangedSignal("Value"):Connect(function() valueFires += 1 end)
        s.Value = "x"
        s.Name = "Other"
        task.wait(0)
        expect(nameFires).toBe(1)
        expect(valueFires).toBe(1)
    end)

    test("DescendantAdded fires on ancestors for self + descendants", function()
        local root = Instance.new("Folder")
        local hits = {}
        root.DescendantAdded:Connect(function(d) table.insert(hits, d) end)
        local a = Instance.new("Folder")
        local b = Instance.new("Folder", a)
        a.Parent = root
        task.wait(0)
        expect(#hits).toBe(2)
    end)

    test("Setting same value does not fire Changed", function()
        local s = Instance.new("StringValue")
        s.Value = "x"
        task.wait(0)
        local fires = 0
        s.Changed:Connect(function() fires += 1 end)
        s.Value = "x"
        task.wait(0)
        expect(fires).toBe(0)
    end)
end)
