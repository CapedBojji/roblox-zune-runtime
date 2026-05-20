--!nonstrict
local Registry = require("./class_registry")
local Signal = require("./signal")
local Instance = require("./instance")
local Types = require("./datatypes/init")
local Enum = require("./enums")
local BrickColor = require("./brick_color")

local Vector2 = Types.Vector2
local Vector3 = Types.Vector3
local CFrame = Types.CFrame
local Color3 = Types.Color3
local UDim2 = Types.UDim2

local initialized = false

local function safeRegister(def)
    if Registry.has(def.name) then
        local existing = Registry.get(def.name)
        if existing and def.init then
            (existing :: any).init = def.init
        end
    else
        Registry.register(def)
    end
end

local function markWritable(inst, names)
    local writable = rawget(inst, "_writable")
    for _, name in names do
        writable[name] = true
    end
end

local function addSignal(inst, name, immediate)
    rawget(inst, "_signals")[name] = Signal.new({ immediate = immediate == true })
end

local function setMethods(inst, methods)
    rawset(inst, "_extraMethods", methods)
end

local function setProp(inst, key, value)
    rawget(inst, "_props")[key] = value
    rawget(inst, "_writable")[key] = true
end

local function isA(inst, className)
    return type(inst) == "table" and inst.IsA and inst:IsA(className)
end

local function descendants(root)
    if not root or not root.GetDescendants then
        return {}
    end
    return root:GetDescendants()
end

local function allParts(root)
    local out = {}
    for _, inst in descendants(root) do
        if isA(inst, "BasePart") then
            table.insert(out, inst)
        end
    end
    return out
end

local function partAabb(part)
    local pos = part.Position
    local size = part.Size
    local half = size * 0.5
    return pos - half, pos + half
end

local function overlaps(a, b)
    local amin, amax = partAabb(a)
    local bmin, bmax = partAabb(b)
    return amin.X <= bmax.X and amax.X >= bmin.X
        and amin.Y <= bmax.Y and amax.Y >= bmin.Y
        and amin.Z <= bmax.Z and amax.Z >= bmin.Z
end

local function rayAabb(origin, direction, part)
    local minv, maxv = partAabb(part)
    local tmin = 0
    local tmax = 1
    local normal = Vector3.zero
    local axes = {
        { o = origin.X, d = direction.X, min = minv.X, max = maxv.X, n1 = Vector3.new(-1, 0, 0), n2 = Vector3.new(1, 0, 0) },
        { o = origin.Y, d = direction.Y, min = minv.Y, max = maxv.Y, n1 = Vector3.new(0, -1, 0), n2 = Vector3.new(0, 1, 0) },
        { o = origin.Z, d = direction.Z, min = minv.Z, max = maxv.Z, n1 = Vector3.new(0, 0, -1), n2 = Vector3.new(0, 0, 1) },
    }
    for _, axis in axes do
        if math.abs(axis.d) < 1e-8 then
            if axis.o < axis.min or axis.o > axis.max then
                return nil
            end
        else
            local inv = 1 / axis.d
            local t1 = (axis.min - axis.o) * inv
            local t2 = (axis.max - axis.o) * inv
            local n = axis.n1
            if t1 > t2 then
                t1, t2 = t2, t1
                n = axis.n2
            end
            if t1 > tmin then
                tmin = t1
                normal = n
            end
            tmax = math.min(tmax, t2)
            if tmin > tmax then
                return nil
            end
        end
    end
    if tmin < 0 then
        return nil
    end
    return tmin, normal
end

local function passesFilter(part, params)
    if not params then
        return part.CanQuery ~= false
    end
    if part.CanQuery == false then
        return false
    end
    local list = params.FilterDescendantsInstances or {}
    local matched = false
    for _, item in list do
        if part == item or part:IsDescendantOf(item) then
            matched = true
            break
        end
    end
    if params.FilterType == Enum.RaycastFilterType.Include then
        return matched
    end
    return not matched
end

local workspaceMethods = {}

function workspaceMethods.GetPartsInPart(self, part, params)
    local out = {}
    for _, other in allParts(self) do
        if other ~= part and passesFilter(other, params) and overlaps(part, other) then
            table.insert(out, other)
        end
    end
    return out
end

function workspaceMethods.GetPartBoundsInBox(self, cf, size, params)
    local probe = { Position = cf.Position, Size = size }
    local out = {}
    for _, part in allParts(self) do
        if passesFilter(part, params) and overlaps(probe, part) then
            table.insert(out, part)
        end
    end
    return out
end

function workspaceMethods.GetPartBoundsInRadius(self, pos, radius, params)
    local out = {}
    for _, part in allParts(self) do
        if passesFilter(part, params) then
            local delta = part.Position - pos
            if delta.Magnitude <= radius then
                table.insert(out, part)
            end
        end
    end
    return out
end

function workspaceMethods.Raycast(self, origin, direction, params)
    local bestPart, bestT, bestNormal = nil, math.huge, Vector3.zero
    for _, part in allParts(self) do
        if passesFilter(part, params) then
            local t, n = rayAabb(origin, direction, part)
            if t and t < bestT then
                bestPart, bestT, bestNormal = part, t, n
            end
        end
    end
    if not bestPart then
        return nil
    end
    return {
        Instance = bestPart,
        Position = origin + direction * bestT,
        Normal = bestNormal,
        Material = bestPart.Material,
        Distance = direction.Magnitude * bestT,
    }
end

workspaceMethods.Spherecast = workspaceMethods.Raycast
workspaceMethods.Blockcast = workspaceMethods.Raycast

local basePartMethods = {}

function basePartMethods.GetMass(self)
    local s = self.Size
    return s.X * s.Y * s.Z
end

function basePartMethods.GetTouchingParts(self)
    local parent = self
    while parent and parent.ClassName ~= "Workspace" do
        parent = parent.Parent
    end
    if not parent then
        return {}
    end
    return workspaceMethods.GetPartsInPart(parent, self)
end

function basePartMethods.ApplyImpulse() end
function basePartMethods.PivotTo(self, cf) self.CFrame = cf end
function basePartMethods.GetPivot(self) return self.CFrame end

local modelMethods = {}

function modelMethods.GetBoundingBox(self)
    local parts = allParts(self)
    if #parts == 0 then
        return CFrame.new(0, 0, 0), Vector3.zero
    end
    local minv = Vector3.new(math.huge, math.huge, math.huge)
    local maxv = Vector3.new(-math.huge, -math.huge, -math.huge)
    for _, part in parts do
        local a, b = partAabb(part)
        minv = Vector3.new(math.min(minv.X, a.X), math.min(minv.Y, a.Y), math.min(minv.Z, a.Z))
        maxv = Vector3.new(math.max(maxv.X, b.X), math.max(maxv.Y, b.Y), math.max(maxv.Z, b.Z))
    end
    local size = maxv - minv
    local center = minv + size * 0.5
    return CFrame.new(center.X, center.Y, center.Z), size
end

function modelMethods.GetExtentsSize(self)
    local _, size = modelMethods.GetBoundingBox(self)
    return size
end

function modelMethods.PivotTo(self, cf)
    local old = (self.PrimaryPart and self.PrimaryPart.CFrame) or select(1, modelMethods.GetBoundingBox(self))
    local delta = cf.Position - old.Position
    for _, part in allParts(self) do
        part.Position = part.Position + delta
    end
end

function modelMethods.MoveTo(self, pos)
    modelMethods.PivotTo(self, CFrame.new(pos.X, pos.Y, pos.Z))
end

function modelMethods.TranslateBy(self, delta)
    for _, part in allParts(self) do
        part.Position = part.Position + delta
    end
end

local cameraMethods = {}

function cameraMethods.ViewportPointToRay(self, x, y, depth)
    depth = depth or 0
    local size = self.ViewportSize
    local aspect = size.X / size.Y
    local tan = math.tan(math.rad(self.FieldOfView) / 2)
    local nx = ((x / size.X) * 2 - 1) * aspect * tan
    local ny = (1 - (y / size.Y) * 2) * tan
    local dir = (self.CFrame.RightVector * nx + self.CFrame.UpVector * ny + self.CFrame.LookVector).Unit
    return { Origin = self.CFrame.Position + dir * depth, Direction = dir }
end

cameraMethods.ScreenPointToRay = cameraMethods.ViewportPointToRay

function cameraMethods.WorldToViewportPoint(self, p)
    local rel = p - self.CFrame.Position
    local z = rel:Dot(self.CFrame.LookVector)
    if z <= 0 then
        return Vector3.zero, false
    end
    local size = self.ViewportSize
    local tan = math.tan(math.rad(self.FieldOfView) / 2)
    local x = rel:Dot(self.CFrame.RightVector) / (z * tan) / (size.X / size.Y)
    local y = rel:Dot(self.CFrame.UpVector) / (z * tan)
    return Vector3.new((x + 1) * 0.5 * size.X, (1 - y) * 0.5 * size.Y, z), true
end

cameraMethods.WorldToScreenPoint = cameraMethods.WorldToViewportPoint

local guiMethods = {}
function guiMethods._click(self)
    if self.MouseButton1Down then self.MouseButton1Down:Fire() end
    if self.MouseButton1Click then self.MouseButton1Click:Fire() end
    if self.Activated then self.Activated:Fire() end
    if self.MouseButton1Up then self.MouseButton1Up:Fire() end
end
function guiMethods.CaptureFocus(self) rawget(self, "_props").IsFocused = true end
function guiMethods.ReleaseFocus(self) rawget(self, "_props").IsFocused = false; if self.FocusLost then self.FocusLost:Fire(false) end end

local bindableEventMethods = {}
function bindableEventMethods.Fire(self, ...)
    self.Event:Fire(...)
end

local bindableFunctionMethods = {}
function bindableFunctionMethods.Invoke(self, ...)
    if type(self.OnInvoke) ~= "function" then
        error("BindableFunction OnInvoke is not set", 2)
    end
    return self.OnInvoke(...)
end

local function copyArgs(...)
    local function copy(v)
        local tv = type(v)
        if tv == "function" or tv == "thread" or tv == "userdata" then
            error("Cannot send non-replicable value through remote", 3)
        end
        if tv ~= "table" then
            return v
        end
        local out = {}
        for k, value in v do
            out[copy(k)] = copy(value)
        end
        return out
    end
    local packed = table.pack(...)
    for i = 1, packed.n do
        packed[i] = copy(packed[i])
    end
    return table.unpack(packed, 1, packed.n)
end

local remoteEventMethods = {}
function remoteEventMethods.FireServer(self, ...)
    local Players = require("./game").get():GetService("Players")
    local player = Players.LocalPlayer or Players:_AddMockPlayer({ name = "LocalPlayer", isLocal = true, force = true })
    self.OnServerEvent:Fire(player, copyArgs(...))
end
function remoteEventMethods.FireClient(self, player, ...)
    self.OnClientEvent:Fire(copyArgs(...))
end
function remoteEventMethods.FireAllClients(self, ...)
    if self._dropRate == 1 then return end
    self.OnClientEvent:Fire(copyArgs(...))
end

local remoteFunctionMethods = {}
function remoteFunctionMethods.InvokeServer(self, ...)
    if type(self.OnServerInvoke) ~= "function" then
        error("RemoteFunction OnServerInvoke is not set", 2)
    end
    local Players = require("./game").get():GetService("Players")
    local player = Players.LocalPlayer or Players:_AddMockPlayer({ name = "LocalPlayer", isLocal = true, force = true })
    return self.OnServerInvoke(player, copyArgs(...))
end
function remoteFunctionMethods.InvokeClient(self, player, ...)
    if type(self.OnClientInvoke) ~= "function" then
        error("RemoteFunction OnClientInvoke is not set", 2)
    end
    return self.OnClientInvoke(copyArgs(...))
end

local playerMethods = {}
function playerMethods.GetMouse(self)
    if not rawget(self, "_mouse") then
        rawset(self, "_mouse", Instance.new("Mouse"))
    end
    return rawget(self, "_mouse")
end
function playerMethods.IsFriendsWith() return false end
function playerMethods.Kick(self, reason)
    local Players = require("./game").get():GetService("Players")
    Players:_RemoveMockPlayer(self)
    rawget(self, "_props").KickReason = reason
end
function playerMethods.LoadCharacter(self)
    local game = require("./game").get()
    local workspace = game:GetService("Workspace")
    if self.Character then
        self.CharacterRemoving:Fire(self.Character)
        self.Character:Destroy()
    end
    local character = Instance.new("Model")
    character.Name = self.Name
    local root = Instance.new("Part", character)
    root.Name = "HumanoidRootPart"
    Instance.new("Humanoid", character)
    character.Parent = workspace
    self.Character = character
    self.CharacterAdded:Fire(character)
    self.CharacterAppearanceLoaded:Fire(character)
    return character
end

local function initBasePart(inst)
    setMethods(inst, basePartMethods)
    markWritable(inst, {
        "Position", "Size", "CFrame", "Orientation", "Rotation", "Anchored", "CanCollide", "CanTouch", "CanQuery",
        "Transparency", "Reflectance", "Material", "Color", "BrickColor", "Massless", "AssemblyLinearVelocity",
        "AssemblyAngularVelocity", "Velocity", "Shape",
    })
    setProp(inst, "Size", Vector3.new(4, 1, 2))
    setProp(inst, "CFrame", CFrame.new(0, 0, 0))
    setProp(inst, "Position", Vector3.zero)
    setProp(inst, "Orientation", Vector3.zero)
    setProp(inst, "Rotation", Vector3.zero)
    setProp(inst, "Anchored", false)
    setProp(inst, "CanCollide", true)
    setProp(inst, "CanTouch", true)
    setProp(inst, "CanQuery", true)
    setProp(inst, "Transparency", 0)
    setProp(inst, "Reflectance", 0)
    setProp(inst, "Material", Enum.Material.Plastic)
    setProp(inst, "Color", Color3.fromRGB(163, 162, 165))
    setProp(inst, "BrickColor", BrickColor.new("Medium stone grey"))
    setProp(inst, "Massless", false)
    setProp(inst, "AssemblyLinearVelocity", Vector3.zero)
    setProp(inst, "AssemblyAngularVelocity", Vector3.zero)
    setProp(inst, "Velocity", Vector3.zero)
    addSignal(inst, "Touched", true)
    addSignal(inst, "TouchEnded", true)
    local setters = rawget(inst, "_setters")
    setters.Position = function(self, value)
        rawget(self, "_props").Position = value
        rawget(self, "_props").CFrame = CFrame.new(value.X, value.Y, value.Z) * rawget(self, "_props").CFrame.Rotation
    end
    setters.CFrame = function(self, value)
        rawget(self, "_props").CFrame = value
        rawget(self, "_props").Position = value.Position
        local x, y, z = value:ToEulerAnglesXYZ()
        rawget(self, "_props").Orientation = Vector3.new(math.deg(x), math.deg(y), math.deg(z))
        rawget(self, "_props").Rotation = rawget(self, "_props").Orientation
    end
    setters.BrickColor = function(self, value)
        rawget(self, "_props").BrickColor = value
        rawget(self, "_props").Color = value.Color
    end
    setters.Color = function(self, value)
        rawget(self, "_props").Color = value
        rawget(self, "_props").BrickColor = BrickColor.new(value)
    end
end

local function initModel(inst)
    setMethods(inst, modelMethods)
    markWritable(inst, { "PrimaryPart" })
end

local function initWorkspace(inst)
    setMethods(inst, workspaceMethods)
    markWritable(inst, { "CurrentCamera", "Gravity", "FallenPartsDestroyHeight", "StreamingEnabled" })
    setProp(inst, "Gravity", 196.2)
    setProp(inst, "FallenPartsDestroyHeight", -500)
    setProp(inst, "StreamingEnabled", false)
end

local function initCamera(inst)
    setMethods(inst, cameraMethods)
    markWritable(inst, { "CFrame", "Focus", "FieldOfView", "CameraType", "CameraSubject", "ViewportSize" })
    setProp(inst, "CFrame", CFrame.new(0, 0, 0))
    setProp(inst, "Focus", CFrame.new(0, 0, -1))
    setProp(inst, "FieldOfView", 70)
    setProp(inst, "ViewportSize", Vector2.new(800, 600))
end

local function initGui(inst)
    setMethods(inst, guiMethods)
    markWritable(inst, {
        "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel",
        "Visible", "ZIndex", "LayoutOrder", "Active", "AutomaticSize", "Text", "Image", "AbsolutePosition",
        "AbsoluteSize", "TextColor3", "TextSize", "IsFocused",
    })
    setProp(inst, "Position", UDim2.new(0, 0, 0, 0))
    setProp(inst, "Size", UDim2.new(0, 100, 0, 100))
    setProp(inst, "AnchorPoint", Vector2.zero)
    setProp(inst, "BackgroundColor3", Color3.fromRGB(255, 255, 255))
    setProp(inst, "BackgroundTransparency", 0)
    setProp(inst, "BorderSizePixel", 1)
    setProp(inst, "Visible", true)
    setProp(inst, "ZIndex", 1)
    setProp(inst, "LayoutOrder", 0)
    setProp(inst, "Active", false)
    setProp(inst, "Text", "")
    addSignal(inst, "MouseButton1Click", true)
    addSignal(inst, "MouseButton1Down", true)
    addSignal(inst, "MouseButton1Up", true)
    addSignal(inst, "MouseButton2Click", true)
    addSignal(inst, "MouseEnter", true)
    addSignal(inst, "MouseLeave", true)
    addSignal(inst, "Activated", true)
    addSignal(inst, "InputBegan", true)
    addSignal(inst, "InputChanged", true)
    addSignal(inst, "InputEnded", true)
    addSignal(inst, "FocusLost", true)
end

local function initPlayer(inst)
    setMethods(inst, playerMethods)
    markWritable(inst, {
        "UserId", "DisplayName", "Character", "Backpack", "PlayerGui", "PlayerScripts", "Team", "TeamColor",
        "Neutral", "AccountAge", "KickReason",
    })
    setProp(inst, "UserId", 0)
    setProp(inst, "DisplayName", inst.Name)
    setProp(inst, "Neutral", true)
    setProp(inst, "AccountAge", 0)
    addSignal(inst, "CharacterAdded", true)
    addSignal(inst, "CharacterRemoving", true)
    addSignal(inst, "CharacterAppearanceLoaded", true)
    addSignal(inst, "Chatted", true)
    addSignal(inst, "Idled", true)
    local backpack = Instance.new("Folder", inst)
    backpack.Name = "Backpack"
    local playerGui = Instance.new("Folder", inst)
    playerGui.Name = "PlayerGui"
    local playerScripts = Instance.new("Folder", inst)
    playerScripts.Name = "PlayerScripts"
    setProp(inst, "Backpack", backpack)
    setProp(inst, "PlayerGui", playerGui)
    setProp(inst, "PlayerScripts", playerScripts)
end

local function initMouse(inst)
    markWritable(inst, { "X", "Y" })
    setProp(inst, "X", 0)
    setProp(inst, "Y", 0)
    for _, name in { "Button1Down", "Button1Up", "Move", "KeyDown", "KeyUp" } do
        addSignal(inst, name, true)
    end
end

local function initBindableEvent(inst)
    setMethods(inst, bindableEventMethods)
    addSignal(inst, "Event", true)
end

local function initBindableFunction(inst)
    setMethods(inst, bindableFunctionMethods)
    markWritable(inst, { "OnInvoke" })
end

local function initRemoteEvent(inst)
    setMethods(inst, remoteEventMethods)
    addSignal(inst, "OnServerEvent", false)
    addSignal(inst, "OnClientEvent", false)
    rawset(inst, "_dropRate", 0)
end

local function initRemoteFunction(inst)
    setMethods(inst, remoteFunctionMethods)
    markWritable(inst, { "OnServerInvoke", "OnClientInvoke" })
end

local function initHumanoid(inst)
    markWritable(inst, { "Health", "MaxHealth" })
    setProp(inst, "Health", 100)
    setProp(inst, "MaxHealth", 100)
    addSignal(inst, "Died", true)
    addSignal(inst, "HealthChanged", true)
end

local function initAttachment(inst)
    markWritable(inst, { "CFrame", "Position" })
    setProp(inst, "CFrame", CFrame.new(0, 0, 0))
    setProp(inst, "Position", Vector3.zero)
    rawget(inst, "_getters").WorldCFrame = function(self)
        if self.Parent and self.Parent.CFrame then
            return self.Parent.CFrame * self.CFrame
        end
        return self.CFrame
    end
end

local function initWeld(inst)
    markWritable(inst, { "Part0", "Part1", "C0", "C1" })
    setProp(inst, "C0", CFrame.new(0, 0, 0))
    setProp(inst, "C1", CFrame.new(0, 0, 0))
end

local function register()
    if initialized then
        return
    end
    initialized = true

    safeRegister({ name = "DataModel", parent = "Instance", abstract = true, defaults = {} })
    safeRegister({ name = "ServiceProvider", parent = "Instance", abstract = true, defaults = {} })
    safeRegister({ name = "RunService", parent = "Instance", abstract = false, defaults = {} })
    safeRegister({ name = "Workspace", parent = "Instance", abstract = false, defaults = {}, init = initWorkspace })
    safeRegister({ name = "Model", parent = "Instance", abstract = false, defaults = {}, init = initModel })
    safeRegister({ name = "BasePart", parent = "Instance", abstract = true, defaults = {}, init = initBasePart })
    for _, name in { "Part", "WedgePart", "CornerWedgePart", "TrussPart", "MeshPart", "UnionOperation" } do
        safeRegister({ name = name, parent = "BasePart", abstract = false, defaults = {}, init = initBasePart })
    end
    safeRegister({ name = "Camera", parent = "Instance", abstract = false, defaults = {}, init = initCamera })
    safeRegister({ name = "Attachment", parent = "Instance", abstract = false, defaults = {}, init = initAttachment })
    for _, name in { "Weld", "WeldConstraint", "Motor6D" } do
        safeRegister({ name = name, parent = "Instance", abstract = false, defaults = {}, init = initWeld })
    end
    safeRegister({ name = "Humanoid", parent = "Instance", abstract = false, defaults = {}, init = initHumanoid })
    safeRegister({ name = "Player", parent = "Instance", abstract = false, defaults = {}, init = initPlayer })
    safeRegister({ name = "Mouse", parent = "Instance", abstract = false, defaults = {}, init = initMouse })

    for _, name in {
        "ScreenGui", "SurfaceGui", "BillboardGui", "Frame", "ScrollingFrame", "CanvasGroup", "TextLabel",
        "TextButton", "TextBox", "ImageLabel", "ImageButton", "UIListLayout", "UIGridLayout", "UIPadding",
        "UIStroke", "UICorner", "UIScale", "UISizeConstraint", "UIAspectRatioConstraint",
    } do
        safeRegister({ name = name, parent = "Instance", abstract = false, defaults = {}, init = initGui })
    end

    safeRegister({ name = "BindableEvent", parent = "Instance", abstract = false, defaults = {}, init = initBindableEvent })
    safeRegister({ name = "BindableFunction", parent = "Instance", abstract = false, defaults = {}, init = initBindableFunction })
    safeRegister({ name = "RemoteEvent", parent = "Instance", abstract = false, defaults = {}, init = initRemoteEvent })
    safeRegister({ name = "UnreliableRemoteEvent", parent = "RemoteEvent", abstract = false, defaults = {}, init = initRemoteEvent })
    safeRegister({ name = "RemoteFunction", parent = "Instance", abstract = false, defaults = {}, init = initRemoteFunction })

    for _, name in {
        "ReplicatedStorage", "ServerStorage", "ReplicatedFirst", "ServerScriptService", "StarterPlayer",
        "StarterPlayerScripts", "StarterCharacterScripts", "StarterGui", "StarterPack", "Lighting",
        "SoundService", "TweenService", "HttpService", "CollectionService", "MarketplaceService",
        "DataStoreService", "Teams", "Team", "Debris", "Players", "UserInputService", "ContextActionService", "GuiService",
    } do
        safeRegister({ name = name, parent = "Instance", abstract = false, defaults = {} })
    end
end

register()

return {
    register = register,
    setProp = setProp,
    addSignal = addSignal,
    markWritable = markWritable,
    setMethods = setMethods,
    workspaceMethods = workspaceMethods,
}
