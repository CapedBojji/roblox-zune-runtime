--!nonstrict
local Registry = {}

local defs = {}
local instances = {}

function Registry.register(name, className, ctor)
    defs[name] = {
        name = name,
        className = className or name,
        ctor = ctor,
    }
end

function Registry.find(name)
    return defs[name], instances[name]
end

function Registry.instantiate(name, dataModel)
    local def = defs[name]
    if not def then
        error("Unknown service " .. tostring(name), 2)
    end
    if instances[name] then
        return instances[name]
    end
    local inst = def.ctor(dataModel)
    rawget(inst, "_props").Name = name
    instances[name] = inst
    if dataModel then
        inst.Parent = dataModel
    end
    return inst
end

function Registry.reset(dataModel)
    for _, inst in instances do
        if inst and inst.Parent then
            inst.Parent = nil
        end
    end
    table.clear(instances)
    if dataModel then
        for name in defs do
            if name == "Workspace" then
                Registry.instantiate(name, dataModel)
            end
        end
    end
end

function Registry._clear()
    table.clear(defs)
    table.clear(instances)
end

return Registry
