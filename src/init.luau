--!nonstrict
local Game = require("./src/game")
local Instance = require("./src/instance")
local Enum = require("./src/enums")
local Types = require("./src/datatypes/init")
local BrickColor = require("./src/brick_color")
local Params = require("./src/params")

local function install(env)
    env = env or _G
    local game = Game.get()
    env.game = game
    env.workspace = game:GetService("Workspace")
    env.Instance = Instance
    env.Enum = Enum
    env.Vector2 = Types.Vector2
    env.Vector3 = Types.Vector3
    env.Vector3int16 = Types.Vector3int16
    env.CFrame = Types.CFrame
    env.Color3 = Types.Color3
    env.UDim = Types.UDim
    env.UDim2 = Types.UDim2
    env.Rect = Types.Rect
    env.Region3 = Types.Region3
    env.NumberRange = Types.NumberRange
    env.NumberSequence = Types.NumberSequence
    env.NumberSequenceKeypoint = Types.NumberSequence.Keypoint
    env.ColorSequence = Types.ColorSequence
    env.ColorSequenceKeypoint = Types.ColorSequence.Keypoint
    env.TweenInfo = Types.TweenInfo
    env.BrickColor = BrickColor
    env.RaycastParams = Params.RaycastParams
    env.OverlapParams = Params.OverlapParams
    env.task = zune.task
    return env
end

return install
