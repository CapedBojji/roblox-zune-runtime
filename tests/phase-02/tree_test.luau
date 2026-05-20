--!strict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect

local Instance = require("../../src/instance")

describe("Tree mutation", function()
    test("Parent assignment moves into children list", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder")
        c.Parent = p
        expect(#p:GetChildren()).toBe(1)
        expect(p:GetChildren()[1]).toBe(c)
        expect(c.Parent).toBe(p)
    end)

    test("Reparenting removes from old parent", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder")
        local c = Instance.new("Folder", a)
        c.Parent = b
        expect(#a:GetChildren()).toBe(0)
        expect(#b:GetChildren()).toBe(1)
    end)

    test("Setting Parent to nil detaches", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder", p)
        c.Parent = nil
        expect(#p:GetChildren()).toBe(0)
        expect(c.Parent).toBe(nil)
    end)

    test("Self-parent errors", function()
        local f = Instance.new("Folder")
        expect(function() f.Parent = f end).toThrow()
    end)

    test("Circular reference errors", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder", a)
        local c = Instance.new("Folder", b)
        expect(function() a.Parent = c end).toThrow()
    end)
end)

describe("Tree queries", function()
    test("FindFirstChild by name", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder", p)
        c.Name = "Target"
        expect(p:FindFirstChild("Target")).toBe(c)
        expect(p:FindFirstChild("Missing")).toBe(nil)
    end)

    test("FindFirstChild recursive", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder", a)
        local c = Instance.new("Folder", b)
        c.Name = "Deep"
        expect(a:FindFirstChild("Deep")).toBe(nil)
        expect(a:FindFirstChild("Deep", true)).toBe(c)
    end)

    test("FindFirstChildOfClass", function()
        local p = Instance.new("Folder")
        local s = Instance.new("StringValue", p)
        expect(p:FindFirstChildOfClass("StringValue")).toBe(s)
        expect(p:FindFirstChildOfClass("IntValue")).toBe(nil)
    end)

    test("FindFirstChildWhichIsA matches subclass", function()
        local p = Instance.new("Folder")
        local s = Instance.new("StringValue", p)
        expect(p:FindFirstChildWhichIsA("Instance")).toBe(s)
    end)

    test("Child-by-name index", function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder", p)
        c.Name = "Kid"
        expect((p :: any).Kid).toBe(c)
    end)

    test("GetDescendants preorder DFS", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder", a)
        local c = Instance.new("Folder", b)
        local d = Instance.new("Folder", a)
        local list = a:GetDescendants()
        expect(#list).toBe(3)
        -- Order: b, c (b's descendant), d
        expect(list[1]).toBe(b)
        expect(list[2]).toBe(c)
        expect(list[3]).toBe(d)
    end)

    test("FindFirstAncestor by name", function()
        local a = Instance.new("Folder")
        a.Name = "Top"
        local b = Instance.new("Folder", a)
        local c = Instance.new("Folder", b)
        expect(c:FindFirstAncestor("Top")).toBe(a)
        expect(c:FindFirstAncestor("Nope")).toBe(nil)
    end)

    test("IsDescendantOf", function()
        local a = Instance.new("Folder")
        local b = Instance.new("Folder", a)
        local c = Instance.new("Folder", b)
        expect(c:IsDescendantOf(a)).toBe(true)
        expect(c:IsDescendantOf(b)).toBe(true)
        expect(b:IsDescendantOf(c)).toBe(false)
    end)

    test("GetFullName joins by dot", function()
        local a = Instance.new("Folder"); a.Name = "A"
        local b = Instance.new("Folder", a); b.Name = "B"
        local c = Instance.new("Folder", b); c.Name = "C"
        expect(c:GetFullName()).toBe("A.B.C")
    end)
end)
