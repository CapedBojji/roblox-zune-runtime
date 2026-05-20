--!nonstrict
local Enum = require("../enums")

local TweenInfo = {}
local mt = { __type = "TweenInfo" }

function TweenInfo.new(time, easingStyle, easingDirection, repeatCount, reverses, delayTime)
    local self = setmetatable({
        Time = time or 1,
        EasingStyle = easingStyle or Enum.EasingStyle.Linear,
        EasingDirection = easingDirection or Enum.EasingDirection.Out,
        RepeatCount = repeatCount or 0,
        Reverses = reverses == true,
        DelayTime = delayTime or 0,
    }, mt)
    table.freeze(self)
    return self
end

return TweenInfo
