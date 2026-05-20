--!nonstrict
-- Roblox Enum global mock. Built from data/enums.json.
-- Each enum is a frozen table keyed by item name; each item is a frozen
-- EnumItem table with Name/Value/EnumType.
-- The root Enum table itself is frozen so `Enum.Foo = ...` errors like Roblox.

local fs = zune.fs
local serde = zune.serde

-- Locate enums.json relative to this source file.
-- zune scripts run from cwd; this relative path works under our scripts/test.sh
-- which cd's to the repo root.
local raw = fs.readFile("./data/enums.json")
local data = serde.json.decode(raw)

local Enum = {}

local function makeEnumItem(enumType, name, value)
    local item = {
        Name = name,
        Value = value,
        EnumType = enumType,
    }
    return table.freeze(item)
end

local function makeEnumType(typeName, members)
    local items = {}
    local enumType
    enumType = setmetatable({}, {
        __type = "EnumType",
        __index = function(_, key)
            if key == "GetEnumItems" then
                return function() return table.clone(items) end
            end
            return nil
        end,
        __newindex = function() error("Enum is read-only", 2) end,
        __tostring = function() return "Enum." .. typeName end,
    })
    rawset(enumType, "Name", typeName)
    -- Construct items keyed by name.
    for name, value in members do
        local item = makeEnumItem(enumType, name, value)
        table.insert(items, item)
        rawset(enumType, name, item)
    end
    -- Sort items by value for deterministic GetEnumItems order.
    table.sort(items, function(a, b) return a.Value < b.Value end)
    table.freeze(enumType)
    return enumType
end

for typeName, members in data do
    Enum[typeName] = makeEnumType(typeName, members)
end

return setmetatable(Enum, {
    __type = "EnumRoot",
    __newindex = function() error("Enum is read-only", 2) end,
})
