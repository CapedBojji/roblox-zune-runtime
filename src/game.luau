--!nonstrict
require("./classes/init")

local Instance = require("./instance")
local Services = require("./services/init")

local gameSingleton = nil

local methods = {}

function methods.GetService(self, name)
    return Services.instantiate(name, self)
end

function methods.FindService(self, name)
    local _, inst = Services.find(name)
    return inst
end

function methods.BindToClose(self, fn)
    table.insert(rawget(self, "_closeCallbacks"), fn)
end

function methods._close(self)
    for _, fn in rawget(self, "_closeCallbacks") do
        fn()
    end
end

local function makeGame()
    local inst = Instance._create("DataModel")
    rawset(inst, "_extraMethods", methods)
    rawset(inst, "_closeCallbacks", {})
    local props = rawget(inst, "_props")
    local writable = rawget(inst, "_writable")
    for _, name in { "JobId", "PlaceId", "GameId", "CreatorId", "CreatorType" } do
        writable[name] = true
    end
    props.Name = "Game"
    props.JobId = "zune"
    props.PlaceId = 0
    props.GameId = 0
    props.CreatorId = 0
    props.CreatorType = nil
    Services.reset(inst)
    return inst
end

local Game = {}

function Game.reset()
    gameSingleton = makeGame()
    return gameSingleton
end

function Game.get()
    if not gameSingleton then
        Game.reset()
    end
    return gameSingleton
end

setmetatable(Game, {
    __index = function(_, key)
        return Game.get()[key]
    end,
    __newindex = function(_, key, value)
        Game.get()[key] = value
    end,
})

return Game
