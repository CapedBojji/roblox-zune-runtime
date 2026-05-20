--!nonstrict
local testing = zune.testing
local test = testing.test
local describe = testing.describe
local expect = testing.expect
local mock = require("../../src/test")
local Enum = require("../../src/enums")

describe("input and GUI", function()
    test("UserInputService key press and ContextActionService action", function()
        mock.reset({ mode = "client" })
        local uis = game:GetService("UserInputService")
        local cas = game:GetService("ContextActionService")
        local began, action = false, false
        uis.InputBegan:Connect(function(input) began = input.KeyCode == Enum.KeyCode.E end)
        cas:BindAction("Use", function() action = true end, false, Enum.KeyCode.E)
        uis:_pressKey(Enum.KeyCode.E)
        expect(began).toBe(true)
        expect(action).toBe(true)
        expect(uis:IsKeyDown(Enum.KeyCode.E)).toBe(true)
    end)

    test("TextButton _click fires click signal", function()
        mock.reset({ mode = "client" })
        local button = Instance.new("TextButton")
        local clicked = false
        button.MouseButton1Click:Connect(function() clicked = true end)
        button:_click()
        expect(clicked).toBe(true)
    end)
end)
