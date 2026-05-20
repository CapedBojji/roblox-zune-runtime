--!strict
-- ClassName registry for Instance.new.
--
-- Each entry: { name, parent (className or nil for root), abstract, defaults }.
-- `defaults` is a table of additional property defaults applied at construction
-- on top of the universal Instance defaults (Name = className, Archivable = true).
-- Concrete subclasses set `abstract = false`; abstract classes (Instance,
-- BasePart, etc.) cannot be constructed via Instance.new.
--
-- Inheritance for IsA: walk parent chain. `isA(c, query)` returns true if any
-- ancestor className matches `query`.

export type ClassDef = {
    name: string,
    parent: string?,
    abstract: boolean,
    defaults: { [string]: any },
    init: ((any) -> ())?,
}

local Registry = {}

local classes: { [string]: ClassDef } = {}

function Registry.register(def: ClassDef)
    assert(def.name, "ClassDef requires a name")
    if classes[def.name] then
        error(`class "{def.name}" already registered`, 2)
    end
    if def.parent and not classes[def.parent] then
        error(`parent class "{def.parent}" not registered for "{def.name}"`, 2)
    end
    classes[def.name] = {
        name = def.name,
        parent = def.parent,
        abstract = def.abstract == true,
        defaults = def.defaults or {},
        init = def.init,
    }
end

function Registry.get(name: string): ClassDef?
    return classes[name]
end

function Registry.has(name: string): boolean
    return classes[name] ~= nil
end

function Registry.isA(className: string, query: string): boolean
    local cur: string? = className
    while cur do
        if cur == query then
            return true
        end
        local def = classes[cur]
        cur = def and def.parent
    end
    return false
end

function Registry.isConstructible(name: string): boolean
    local def = classes[name]
    return def ~= nil and not def.abstract
end

-- Walk parent chain and return merged defaults (parent first, child overrides).
function Registry.mergedDefaults(className: string): { [string]: any }
    local chain: { string } = {}
    local cur: string? = className
    while cur do
        table.insert(chain, 1, cur)
        local def = classes[cur]
        cur = def and def.parent
    end
    local out: { [string]: any } = {}
    for _, c in chain do
        for k, v in classes[c].defaults do
            out[k] = v
        end
    end
    return out
end

function Registry.reset()
    table.clear(classes)
    Registry._registerBuiltins()
end

-- ---- Built-in core classes -------------------------------------------------
-- Only the classes Phase 2 needs are registered here. Later phases register
-- BasePart, Player, services, etc. via this same Registry.register call.

function Registry._registerBuiltins()
    Registry.register({ name = "Instance", parent = nil, abstract = true, defaults = {} })
    Registry.register({ name = "Folder", parent = "Instance", abstract = false, defaults = {} })
    Registry.register({ name = "Configuration", parent = "Instance", abstract = false, defaults = {} })
    Registry.register({ name = "Model", parent = "Instance", abstract = false, defaults = {} })
    -- *Value classes — useful smoke targets for Phase 2 tests of property
    -- assignment, Changed, GetPropertyChangedSignal.
    Registry.register({ name = "StringValue", parent = "Instance", abstract = false, defaults = { Value = "" } })
    Registry.register({ name = "IntValue", parent = "Instance", abstract = false, defaults = { Value = 0 } })
    Registry.register({ name = "NumberValue", parent = "Instance", abstract = false, defaults = { Value = 0 } })
    Registry.register({ name = "BoolValue", parent = "Instance", abstract = false, defaults = { Value = false } })
    Registry.register({ name = "ObjectValue", parent = "Instance", abstract = false, defaults = { Value = nil } })
end

Registry._registerBuiltins()

return Registry
