--!nonstrict
local mock = require("../src/test")
mock.reset({ mode = "client" })

mock.input.drag({
    from = Vector2.new(100, 100),
    to = Vector2.new(200, 100),
    duration = 0.5,
    steps = 30,
})

assert(game:GetService("UserInputService"):GetMouseLocation() == Vector2.new(200, 100))
