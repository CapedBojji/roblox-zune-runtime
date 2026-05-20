--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")
local Vector2 = require("../../src/datatypes/vector2")

describe("mock hooks", function()
    test("custom hook registry calls registered hook", function()
        local value = 0
        mock.hooks.register("x.add", function(n) value += n end)
        mock.hooks.call("x.add", 3)
        expect(value).toBe(3)
        mock.hooks.unregister("x.add")
    end)

    test("drag advances virtual time and mouse location", function()
        mock.reset({ mode = "client" })
        mock.input.drag({ from = Vector2.new(0, 0), to = Vector2.new(10, 0), duration = 1, steps = 10 })
        expect(math.abs(mock.now() - 1) < 0.001).toBe(true)
        expect(game:GetService("UserInputService"):GetMouseLocation()).toBe(Vector2.new(10, 0))
    end)
end)
