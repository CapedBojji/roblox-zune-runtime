--!nonstrict
local Enum = require("./enums")

local RaycastParams = {}
RaycastParams.__index = RaycastParams
function RaycastParams.new()
    return setmetatable({
        FilterDescendantsInstances = {},
        FilterType = Enum.RaycastFilterType.Exclude,
        IgnoreWater = false,
        CollisionGroup = "Default",
        RespectCanCollide = false,
        BruteForceAllSlow = false,
    }, RaycastParams)
end

local OverlapParams = {}
OverlapParams.__index = OverlapParams
function OverlapParams.new()
    return setmetatable({
        FilterDescendantsInstances = {},
        FilterType = Enum.RaycastFilterType.Exclude,
        CollisionGroup = "Default",
        RespectCanCollide = false,
        BruteForceAllSlow = false,
    }, OverlapParams)
end

return {
    RaycastParams = RaycastParams,
    OverlapParams = OverlapParams,
}
