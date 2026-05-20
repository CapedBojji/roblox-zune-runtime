--!nonstrict
local State = {
    mode = "server",
    autoStartLoop = false,
}

local function envMode()
    local ok, value = pcall(function()
        return zune.process.env.ZUNE_ROBLOX_MODE
    end)
    if ok and value and value ~= "" then
        return value
    end
    return nil
end

function State.getMode()
    return State.mode or envMode() or "server"
end

function State.setMode(mode)
    State.mode = mode or "server"
end

function State.isClient()
    return State.getMode() == "client"
end

function State.isServer()
    return State.getMode() ~= "client"
end

return State
