--!strict
local testing = zune.testing
local task = zune.task
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Instance = require("../../src/instance")

describe("Destroy", function()
    test("fires Destroying, locks Parent, clears from old parent", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder", p)
        local fired = false
        c.Destroying:Connect(function() fired = true end)
        c:Destroy()
        task.wait(0)
        expect(fired).toBe(true)
        expect(c.Parent).toBe(nil)
        expect(#p:GetChildren()).toBe(0)
        expect(function() c.Parent = p end).toThrow()
    end)

    test("recursively destroys children", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder", a)
        local c = Instance.new("Folder", b)
        local bFired, cFired = false, false
        b.Destroying:Connect(function() bFired = true end)
        c.Destroying:Connect(function() cFired = true end)
        a:Destroy()
        task.wait(0)
        expect(bFired).toBe(true)
        expect(cFired).toBe(true)
    end)

    test("Destroy is idempotent", function()
        local f = Instance.new("Folder")
        f:Destroy()
        f:Destroy()
    end)

    test("ClearAllChildren destroys without destroying self", function()
        local p = Instance.new("Folder")
        Instance.new("Folder", p)
        Instance.new("Folder", p)
        p:ClearAllChildren()
        expect(#p:GetChildren()).toBe(0)
    end)
end)

describe("Clone", function()
    test("produces independent copy", function()
        local s = Instance.new("StringValue"); s.Value = "hello"; s.Name = "Greet"
        local c = s:Clone()
        expect(c).never.toBe(s)
        expect(c.Name).toBe("Greet")
        expect(c.Value).toBe("hello")
        s.Value = "changed"
        expect(c.Value).toBe("hello")
    end)

    test("Clone recursively copies children", function()
        local a = Instance.new("Folder"); a.Name = "A"
        local b = Instance.new("Folder", a); b.Name = "B"
        local copy = a:Clone()
        expect(#copy:GetChildren()).toBe(1)
        expect(copy:FindFirstChild("B")).never.toBe(b)
        expect((copy:FindFirstChild("B") :: any).Name).toBe("B")
    end)

    test("Clone returns nil when Archivable=false", function()
        local f = Instance.new("Folder")
        f.Archivable = false
        expect(f:Clone()).toBe(nil)
    end)

    test("Clone preserves attributes", function()
        local f = Instance.new("Folder")
        f:SetAttribute("Cool", 42)
        local c = f:Clone()
        expect(c:GetAttribute("Cool")).toBe(42)
    end)
end)

describe("Attributes", function()
    test("set/get round-trips", function()
        local f = Instance.new("Folder")
        f:SetAttribute("X", 1)
        expect(f:GetAttribute("X")).toBe(1)
    end)

    test("AttributeChanged fires with name", function()
        local f = Instance.new("Folder")
        local got
        f.AttributeChanged:Connect(function(name) got = name end)
        f:SetAttribute("X", 1)
        task.wait(0)
        expect(got).toBe("X")
    end)

    test("GetAttributeChangedSignal isolates by name", function()
        local f = Instance.new("Folder")
        local xFires, yFires = 0, 0
        f:GetAttributeChangedSignal("X"):Connect(function() xFires += 1 end)
        f:GetAttributeChangedSignal("Y"):Connect(function() yFires += 1 end)
        f:SetAttribute("X", 1)
        task.wait(0)
        expect(xFires).toBe(1)
        expect(yFires).toBe(0)
    end)

    test("Setting same value does not fire AttributeChanged", function()
        local f = Instance.new("Folder")
        f:SetAttribute("X", 1)
        task.wait(0)
        local fires = 0
        f.AttributeChanged:Connect(function() fires += 1 end)
        f:SetAttribute("X", 1)
        task.wait(0)
        expect(fires).toBe(0)
    end)

    test("GetAttributes returns shallow copy", function()
        local f = Instance.new("Folder")
        f:SetAttribute("X", 1)
        f:SetAttribute("Y", 2)
        local attrs = f:GetAttributes()
        expect(attrs.X).toBe(1)
        expect(attrs.Y).toBe(2)
        attrs.X = 999
        expect(f:GetAttribute("X")).toBe(1)
    end)
end)

describe("WaitForChild", function()
    test("returns immediately if child exists", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder", p)
        c.Name = "Target"
        expect(p:WaitForChild("Target")).toBe(c)
    end)

    test("yields until child appears", function()
        local p = Instance.new("Folder")
        local got
        local co = coroutine.create(function()
            got = p:WaitForChild("Late")
        end)
        coroutine.resume(co)
        expect(got).toBe(nil)
        local c = Instance.new("Folder", p)
        c.Name = "Late"
        task.wait(0)
        task.wait(0)
        expect(got).toBe(c)
    end)

    test("timeout returns nil", function()
        local p = Instance.new("Folder")
        local got = "sentinel"
        local co = coroutine.create(function()
            got = p:WaitForChild("Never", 0.05)
        end)
        coroutine.resume(co)
        task.wait(0.1)
        expect(got).toBe(nil)
    end)
end)
