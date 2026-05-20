--!strict
-- Roblox Instance base class mock.
--
-- Storage model: each instance is a plain Lua table with internal underscore-
-- prefixed fields and a shared metatable that routes dot/colon access to:
--   1. methods (GetChildren, IsA, Destroy, ...) on `methods` table
--   2. lazy lifecycle signals (ChildAdded, Changed, AncestryChanged, ...)
--   3. property storage in `_props`
--   4. child-by-name lookup as a last resort (Roblox: `parent.ChildName`)
--
-- All lifecycle signals (ChildAdded, Changed, GetPropertyChangedSignal, ...) use
-- deferred dispatch — matching the post-2022 default Roblox SignalBehavior.
-- Tests flush with task.wait(0) before asserting.
--
-- Per-instance Signals are created lazily on first access (read or fire) so an
-- instance that no one observes does not pay the cost of allocating ~8 signals.
--
-- Tree mutations route through the Parent setter, which is the single hot path
-- that fires every cascading event (ChildAdded/Removed, AncestryChanged,
-- DescendantAdded/Removing) in Roblox-matching order.

local Signal = require("./signal")
local Connection = require("./connection")
local Registry = require("./class_registry")

local task = zune.task
local stderr = zune.io.stderr

local function warn(msg: string)
    stderr:write(msg .. "\n")
end

type Signal = Signal.Signal
type Conn = Connection.Connection

export type Instance = any -- the dynamic dispatch makes a precise type painful

local Instance = {}

-- Properties that exist on every Instance and are always writable through the
-- general-purpose newindex path (Parent has special handling).
local UNIVERSAL_WRITABLE = {
    Name = true,
    Archivable = true,
}

local LIFECYCLE_SIGNALS = {
    ChildAdded = true,
    ChildRemoved = true,
    DescendantAdded = true,
    DescendantRemoving = true,
    AncestryChanged = true,
    Destroying = true,
    Changed = true,
    AttributeChanged = true,
}

-- ---- Helpers ---------------------------------------------------------------

local function getSignal(self: any, name: string): Signal
    local sigs = rawget(self, "_signals")
    local sig = sigs[name]
    if not sig then
        sig = Signal.new()
        sigs[name] = sig
    end
    return sig
end

local function maybeFire(self: any, name: string, ...)
    -- Fire only if signal already exists; do not allocate one purely to no-op.
    local sigs = rawget(self, "_signals")
    local sig = sigs[name]
    if sig then
        sig:Fire(...)
    end
end

local function firePropertyChanged(self: any, propName: string)
    maybeFire(self, "Changed", propName)
    local propSigs = rawget(self, "_propSignals")
    local sig = propSigs[propName]
    if sig then
        sig:Fire()
    end
end

local function ancestorsInclusive(node: any): { any }
    local out = {}
    local cur = node
    while cur do
        table.insert(out, cur)
        cur = rawget(cur, "_props").Parent
    end
    return out
end

local function descendantsInclusivePreorder(node: any): { any }
    local out = {}
    local function dfs(n)
        table.insert(out, n)
        for _, c in rawget(n, "_children") do
            dfs(c)
        end
    end
    dfs(node)
    return out
end

local function isAncestorOf(maybeAncestor: any, node: any): boolean
    local cur = rawget(node, "_props").Parent
    while cur do
        if cur == maybeAncestor then
            return true
        end
        cur = rawget(cur, "_props").Parent
    end
    return false
end

-- ---- Methods ---------------------------------------------------------------

local methods = {}

function methods.GetChildren(self: any): { any }
    return table.clone(rawget(self, "_children"))
end

function methods.GetDescendants(self: any): { any }
    local out = {}
    local function dfs(n)
        for _, c in rawget(n, "_children") do
            table.insert(out, c)
            dfs(c)
        end
    end
    dfs(self)
    return out
end

function methods.FindFirstChild(self: any, name: string, recursive: boolean?): any?
    for _, c in rawget(self, "_children") do
        if rawget(c, "_props").Name == name then
            return c
        end
    end
    if recursive then
        for _, c in rawget(self, "_children") do
            local hit = methods.FindFirstChild(c, name, true)
            if hit then
                return hit
            end
        end
    end
    return nil
end

function methods.FindFirstChildOfClass(self: any, className: string): any?
    for _, c in rawget(self, "_children") do
        if rawget(c, "_class").name == className then
            return c
        end
    end
    return nil
end

function methods.FindFirstChildWhichIsA(self: any, className: string, recursive: boolean?): any?
    for _, c in rawget(self, "_children") do
        if Registry.isA(rawget(c, "_class").name, className) then
            return c
        end
    end
    if recursive then
        for _, c in rawget(self, "_children") do
            local hit = methods.FindFirstChildWhichIsA(c, className, true)
            if hit then
                return hit
            end
        end
    end
    return nil
end

function methods.FindFirstAncestor(self: any, name: string): any?
    local cur = rawget(self, "_props").Parent
    while cur do
        if rawget(cur, "_props").Name == name then
            return cur
        end
        cur = rawget(cur, "_props").Parent
    end
    return nil
end

function methods.FindFirstAncestorOfClass(self: any, className: string): any?
    local cur = rawget(self, "_props").Parent
    while cur do
        if rawget(cur, "_class").name == className then
            return cur
        end
        cur = rawget(cur, "_props").Parent
    end
    return nil
end

function methods.FindFirstAncestorWhichIsA(self: any, className: string): any?
    local cur = rawget(self, "_props").Parent
    while cur do
        if Registry.isA(rawget(cur, "_class").name, className) then
            return cur
        end
        cur = rawget(cur, "_props").Parent
    end
    return nil
end

function methods.IsA(self: any, className: string): boolean
    return Registry.isA(rawget(self, "_class").name, className)
end

function methods.IsDescendantOf(self: any, ancestor: any): boolean
    if ancestor == nil then
        return false
    end
    return isAncestorOf(ancestor, self)
end

function methods.GetFullName(self: any): string
    local parts = { rawget(self, "_props").Name }
    local cur = rawget(self, "_props").Parent
    while cur do
        table.insert(parts, 1, rawget(cur, "_props").Name)
        cur = rawget(cur, "_props").Parent
    end
    return table.concat(parts, ".")
end

function methods.GetPropertyChangedSignal(self: any, propName: string): Signal
    local propSigs = rawget(self, "_propSignals")
    local sig = propSigs[propName]
    if not sig then
        sig = Signal.new()
        propSigs[propName] = sig
    end
    return sig
end

function methods.GetAttribute(self: any, name: string): any
    return rawget(self, "_attrs")[name]
end

function methods.SetAttribute(self: any, name: string, value: any)
    local attrs = rawget(self, "_attrs")
    local old = attrs[name]
    if old == value then
        return
    end
    attrs[name] = value
    maybeFire(self, "AttributeChanged", name)
    local attrSigs = rawget(self, "_attrSignals")
    local sig = attrSigs[name]
    if sig then
        sig:Fire()
    end
end

function methods.GetAttributes(self: any): { [string]: any }
    return table.clone(rawget(self, "_attrs"))
end

function methods.GetAttributeChangedSignal(self: any, name: string): Signal
    local attrSigs = rawget(self, "_attrSignals")
    local sig = attrSigs[name]
    if not sig then
        sig = Signal.new()
        attrSigs[name] = sig
    end
    return sig
end

function methods.ClearAllChildren(self: any)
    -- Destroy mutates the children list, so snapshot first.
    local snap = table.clone(rawget(self, "_children"))
    for _, c in snap do
        methods.Destroy(c)
    end
end

function methods.Destroy(self: any)
    if rawget(self, "_destroyed") then
        return
    end
    rawset(self, "_destroyed", true)
    maybeFire(self, "Destroying")
    -- Recurse children first (Roblox order).
    local snap = table.clone(rawget(self, "_children"))
    for _, c in snap do
        methods.Destroy(c)
    end
    -- Detach from parent without re-firing Destroying.
    local props = rawget(self, "_props")
    local oldParent = props.Parent
    if oldParent then
        local siblings = rawget(oldParent, "_children")
        for i = #siblings, 1, -1 do
            if siblings[i] == self then
                table.remove(siblings, i)
                break
            end
        end
        maybeFire(oldParent, "ChildRemoved", self)
        for _, anc in ancestorsInclusive(oldParent) do
            maybeFire(anc, "DescendantRemoving", self)
        end
        props.Parent = nil
        maybeFire(self, "AncestryChanged", self, nil)
    end
    -- Lock Parent immediately so reparent attempts fail.
    rawset(self, "_parentLocked", true)
    -- Defer disconnection so already-fired deferred handlers (Destroying,
    -- ChildRemoved, AncestryChanged) get to run before their connections are
    -- nuked. task.defer is FIFO so this enqueues after the dispatches above.
    task.defer(function()
        for _, sig in rawget(self, "_signals") do
            sig:DisconnectAll()
        end
        for _, sig in rawget(self, "_propSignals") do
            sig:DisconnectAll()
        end
        for _, sig in rawget(self, "_attrSignals") do
            sig:DisconnectAll()
        end
    end)
end

function methods.WaitForChild(self: any, name: string, timeout: number?): any?
    local existing = methods.FindFirstChild(self, name)
    if existing then
        return existing
    end
    local thisCo = coroutine.running()
    assert(thisCo, "WaitForChild must be called from a coroutine")
    local timedOut = false
    local conn
    local timerTask
    conn = getSignal(self, "ChildAdded"):Connect(function(child)
        if rawget(child, "_props").Name == name then
            conn:Disconnect()
            if timerTask then
                task.cancel(timerTask)
            end
            task.defer(thisCo, child)
        end
    end)
    if timeout then
        timerTask = task.delay(timeout, function()
            timedOut = true
            conn:Disconnect()
            task.defer(thisCo, nil)
        end)
    end
    local result = coroutine.yield()
    if timedOut and not result then
        warn(`Infinite yield possible on '{methods.GetFullName(self)}:WaitForChild("{name}")'`)
        return nil
    end
    return result
end

function methods.Clone(self: any): any?
    if not rawget(self, "_props").Archivable then
        return nil
    end
    local className = rawget(self, "_class").name
    local copy = Instance.new(className)
    -- Copy properties (except Parent, ClassName).
    local srcProps = rawget(self, "_props")
    local dstProps = rawget(copy, "_props")
    for k, v in srcProps do
        if k ~= "Parent" then
            dstProps[k] = v
        end
    end
    -- Copy attributes.
    for k, v in rawget(self, "_attrs") do
        rawget(copy, "_attrs")[k] = v
    end
    -- Recurse children.
    for _, child in rawget(self, "_children") do
        local cloneChild = methods.Clone(child)
        if cloneChild then
            cloneChild.Parent = copy
        end
    end
    return copy
end

-- ---- Metatable -------------------------------------------------------------

local function setParent(self: any, newParent: any?)
    if newParent ~= nil and type(newParent) ~= "table" then
        error("The Parent property must be set to an Instance or nil", 3)
    end
    if rawget(self, "_parentLocked") then
        error(`The Parent property of {methods.GetFullName(self)} is locked, current parent: NULL, new parent NULL`, 3)
    end
    local props = rawget(self, "_props")
    local oldParent = props.Parent
    if oldParent == newParent then
        return
    end
    if newParent == self then
        error("Attempt to set parent of " .. methods.GetFullName(self) .. " to itself", 3)
    end
    if newParent and isAncestorOf(self, newParent) then
        error("Attempt to set parent of " .. methods.GetFullName(self) .. " would result in a circular reference", 3)
    end

    local oldAncestors = oldParent and ancestorsInclusive(oldParent) or {}
    local descendantsOfSelf = descendantsInclusivePreorder(self)

    -- Detach from old parent.
    if oldParent then
        local siblings = rawget(oldParent, "_children")
        for i = #siblings, 1, -1 do
            if siblings[i] == self then
                table.remove(siblings, i)
                break
            end
        end
    end

    -- Update Parent pointer before firing events so handlers observe new state.
    props.Parent = newParent

    -- Attach to new parent.
    if newParent then
        table.insert(rawget(newParent, "_children"), self)
    end

    -- Fire DescendantRemoving on old ancestors (in self-then-descendants order
    -- for each ancestor).
    for _, anc in oldAncestors do
        for _, n in descendantsOfSelf do
            maybeFire(anc, "DescendantRemoving", n)
        end
    end
    -- Fire ChildRemoved on the immediate old parent.
    if oldParent then
        maybeFire(oldParent, "ChildRemoved", self)
    end
    -- Fire ChildAdded on the immediate new parent.
    if newParent then
        maybeFire(newParent, "ChildAdded", self)
    end
    -- Fire DescendantAdded on new ancestors.
    if newParent then
        for _, anc in ancestorsInclusive(newParent) do
            for _, n in descendantsOfSelf do
                maybeFire(anc, "DescendantAdded", n)
            end
        end
    end
    -- Fire AncestryChanged on self and every descendant.
    for _, n in descendantsOfSelf do
        maybeFire(n, "AncestryChanged", self, newParent)
    end
    -- Fire Changed("Parent") on self.
    firePropertyChanged(self, "Parent")
end

local InstanceMT = {}

function InstanceMT.__index(self, key)
    -- Methods take precedence over child-name lookup (Roblox behaviour).
    local extraMethods = rawget(self, "_extraMethods")
    if extraMethods then
        local m = extraMethods[key]
        if m then
            return m
        end
    end
    local m = methods[key]
    if m then
        return m
    end
    -- ClassName is computed.
    if key == "ClassName" then
        return rawget(self, "_class").name
    end
    -- Lifecycle signals — lazy.
    if LIFECYCLE_SIGNALS[key] then
        return getSignal(self, key)
    end
    local sigs = rawget(self, "_signals")
    local existingSignal = sigs[key]
    if existingSignal then
        return existingSignal
    end
    -- Property storage.
    local getters = rawget(self, "_getters")
    if getters and getters[key] then
        return getters[key](self)
    end
    local props = rawget(self, "_props")
    local v = props[key]
    if v ~= nil then
        return v
    end
    -- Child-by-name lookup as a last resort.
    for _, c in rawget(self, "_children") do
        if rawget(c, "_props").Name == key then
            return c
        end
    end
    return nil
end

function InstanceMT.__newindex(self, key, value)
    if key == "Parent" then
        setParent(self, value)
        return
    end
    if key == "ClassName" then
        error("Unable to assign property ClassName. Property is read only", 2)
    end
    if rawget(self, "_destroyed") then
        error(`The {key} property of a destroyed instance cannot be modified`, 2)
    end
    local props = rawget(self, "_props")
    -- Allow set if it's a universal writable prop or already exists as a class default.
    local allowed = UNIVERSAL_WRITABLE[key] or props[key] ~= nil
        or (rawget(self, "_writable") and rawget(self, "_writable")[key])
        or Registry.mergedDefaults(rawget(self, "_class").name)[key] ~= nil
    if not allowed then
        error(`{key} is not a valid member of {rawget(self, "_class").name}`, 2)
    end
    local old = props[key]
    if old == value then
        return
    end
    local setters = rawget(self, "_setters")
    if setters and setters[key] then
        setters[key](self, value)
    else
        props[key] = value
    end
    firePropertyChanged(self, key)
end

function InstanceMT.__tostring(self)
    return rawget(self, "_props").Name
end

-- ---- Constructor -----------------------------------------------------------

local function construct(className: string, parent: any?, allowAbstract: boolean): any
    if not Registry.has(className) then
        error(`Unable to create an Instance of type "{className}"`, 2)
    end
    if not allowAbstract and not Registry.isConstructible(className) then
        error(`Unable to create an Instance of type "{className}"`, 2)
    end
    local props: { [string]: any } = {
        Name = className,
        Parent = nil,
        Archivable = true,
    }
    -- Apply merged defaults from registry (class + ancestors).
    for k, v in Registry.mergedDefaults(className) do
        props[k] = v
    end
    local self = setmetatable({
        _class = Registry.get(className),
        _props = props,
        _children = {},
        _signals = {},
        _propSignals = {},
        _attrs = {},
        _attrSignals = {},
        _writable = {},
        _getters = {},
        _setters = {},
        _extraMethods = nil,
        _destroyed = false,
        _parentLocked = false,
    }, InstanceMT)
    local def = Registry.get(className)
    if def and (def :: any).init then
        (def :: any).init(self)
    end
    if parent then
        (self :: any).Parent = parent
    end
    return self
end

function Instance.new(className: string, parent: any?): any
    return construct(className, parent, false)
end

function Instance._create(className: string, parent: any?): any
    return construct(className, parent, true)
end

Instance._methods = methods -- exposed for subclasses (later phases) to compose
Instance._mt = InstanceMT
Instance._registry = Registry

return Instance
