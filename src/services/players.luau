--!nonstrict
local Instance = require("../instance")
local Signal = require("../signal")
local State = require("../runtime_state")

local Players = {}
local nextUserId = 1

local methods = {}

function methods.GetPlayers(self)
    return table.clone(rawget(self, "_players"))
end

function methods.GetPlayerByUserId(self, userId)
    for _, player in rawget(self, "_players") do
        if player.UserId == userId then return player end
    end
    return nil
end

function methods.GetPlayerFromCharacter(self, character)
    for _, player in rawget(self, "_players") do
        if player.Character == character then return player end
    end
    return nil
end

function methods._setLocalPlayer(self, player)
    rawget(self, "_props").LocalPlayer = player
end

function methods._AddMockPlayer(self, opts)
    opts = opts or {}
    if #rawget(self, "_players") >= self.MaxPlayers and not opts.force then
        error("Players.MaxPlayers exceeded", 2)
    end
    local player = Instance.new("Player")
    player.Name = opts.name or ("Player" .. tostring(nextUserId))
    player.UserId = opts.userId or nextUserId
    player.DisplayName = opts.displayName or player.Name
    nextUserId += 1
    player.Parent = self
    table.insert(rawget(self, "_players"), player)
    rawget(self, "_props").NumPlayers = #rawget(self, "_players")
    if opts.isLocal and State.isClient() then
        rawget(self, "_props").LocalPlayer = player
    end
    self.PlayerAdded:Fire(player)
    return player
end

function methods._RemoveMockPlayer(self, player)
    for i = #rawget(self, "_players"), 1, -1 do
        if rawget(self, "_players")[i] == player then
            table.remove(rawget(self, "_players"), i)
            self.PlayerRemoving:Fire(player)
            if self.LocalPlayer == player then rawget(self, "_props").LocalPlayer = nil end
            player:Destroy()
            break
        end
    end
    rawget(self, "_props").NumPlayers = #rawget(self, "_players")
end

function Players.new()
    local inst = Instance._create("Players")
    rawset(inst, "_extraMethods", methods)
    rawset(inst, "_players", {})
    local props = rawget(inst, "_props")
    local writable = rawget(inst, "_writable")
    for _, name in { "LocalPlayer", "MaxPlayers", "PreferredPlayers", "NumPlayers" } do writable[name] = true end
    props.MaxPlayers = 10
    props.PreferredPlayers = 1
    props.NumPlayers = 0
    if not State.isClient() then props.LocalPlayer = nil end
    for _, name in { "PlayerAdded", "PlayerRemoving", "PlayerMembershipChanged" } do
        rawget(inst, "_signals")[name] = Signal.new()
    end
    return inst
end

function Players.register(registry)
    registry.register("Players", "Players", Players.new)
end

function Players._reset()
    nextUserId = 1
end

return Players
