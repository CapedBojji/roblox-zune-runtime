--!nonstrict
-- Barrel: re-exports every datatype.

return {
    Vector3 = require("./datatypes/vector3"),
    Vector2 = require("./datatypes/vector2"),
    Vector3int16 = require("./datatypes/vector3int16"),
    Color3 = require("./datatypes/color3"),
    UDim = require("./datatypes/udim"),
    UDim2 = require("./datatypes/udim2"),
    Rect = require("./datatypes/rect"),
    Region3 = require("./datatypes/region3"),
    NumberRange = require("./datatypes/number_range"),
    NumberSequence = require("./datatypes/number_sequence"),
    ColorSequence = require("./datatypes/color_sequence"),
    CFrame = require("./datatypes/cframe"),
    TweenInfo = require("./datatypes/tween_info"),
}
