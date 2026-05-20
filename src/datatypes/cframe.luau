--!nonstrict
-- CFrame value type.
-- Storage: { x, y, z, R00, R01, R02, R10, R11, R12, R20, R21, R22 }
-- Rotation matrix columns:
--   RightVector  = (R00, R10, R20)
--   UpVector     = (R01, R11, R21)
--   LookVector   = -(R02, R12, R22)   (Roblox: -Z is forward)

local Vector3 = require("./vector3")
local typeOf = require("./_typeof")

local CFrame = {}
local mt = {}
mt.__type = "CFrame"

local function newRaw(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
    local self = setmetatable({
        _x = x, _y = y, _z = z,
        _r00 = r00, _r01 = r01, _r02 = r02,
        _r10 = r10, _r11 = r11, _r12 = r12,
        _r20 = r20, _r21 = r21, _r22 = r22,
    }, mt)
    table.freeze(self)
    return self
end

local function identityAt(x, y, z)
    return newRaw(x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end

local function new(...)
    local args = { ... }
    local n = #args
    if n == 0 then
        return identityAt(0, 0, 0)
    elseif n == 3 then
        return identityAt(args[1], args[2], args[3])
    elseif n == 1 and typeOf(args[1]) == "Vector3" then
        local v = args[1]
        return identityAt(v.X, v.Y, v.Z)
    elseif n == 2 and typeOf(args[1]) == "Vector3" and typeOf(args[2]) == "Vector3" then
        -- (position, lookAt)
        return CFrame.lookAt(args[1], args[2])
    elseif n == 7 then
        -- (x,y,z, qx,qy,qz,qw) quaternion form — convert.
        local x, y, z, qx, qy, qz, qw = table.unpack(args)
        local r00 = 1 - 2 * (qy * qy + qz * qz)
        local r01 = 2 * (qx * qy - qz * qw)
        local r02 = 2 * (qx * qz + qy * qw)
        local r10 = 2 * (qx * qy + qz * qw)
        local r11 = 1 - 2 * (qx * qx + qz * qz)
        local r12 = 2 * (qy * qz - qx * qw)
        local r20 = 2 * (qx * qz - qy * qw)
        local r21 = 2 * (qy * qz + qx * qw)
        local r22 = 1 - 2 * (qx * qx + qy * qy)
        return newRaw(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
    elseif n == 12 then
        return newRaw(table.unpack(args))
    end
    error("CFrame.new: unsupported argument signature", 2)
end

function CFrame.lookAt(eye, target, up)
    up = up or Vector3.new(0, 1, 0)
    local f = (target - eye).Unit
    local r = f:Cross(up).Unit
    local u = r:Cross(f)
    -- Columns: r, u, -f
    return newRaw(
        eye.X, eye.Y, eye.Z,
        r.X, u.X, -f.X,
        r.Y, u.Y, -f.Y,
        r.Z, u.Z, -f.Z
    )
end

function CFrame.fromMatrix(pos, xVec, yVec, zVec)
    zVec = zVec or xVec:Cross(yVec).Unit
    return newRaw(
        pos.X, pos.Y, pos.Z,
        xVec.X, yVec.X, zVec.X,
        xVec.Y, yVec.Y, zVec.Y,
        xVec.Z, yVec.Z, zVec.Z
    )
end

function CFrame.Angles(rx, ry, rz)
    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)
    -- R = Rx * Ry * Rz
    local r00 = cy * cz
    local r01 = -cy * sz
    local r02 = sy
    local r10 = sx * sy * cz + cx * sz
    local r11 = -sx * sy * sz + cx * cz
    local r12 = -sx * cy
    local r20 = -cx * sy * cz + sx * sz
    local r21 = cx * sy * sz + sx * cz
    local r22 = cx * cy
    return newRaw(0, 0, 0, r00, r01, r02, r10, r11, r12, r20, r21, r22)
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles

local methods = {}

local function rotateVector(c, vx, vy, vz)
    return
        c._r00 * vx + c._r01 * vy + c._r02 * vz,
        c._r10 * vx + c._r11 * vy + c._r12 * vz,
        c._r20 * vx + c._r21 * vy + c._r22 * vz
end

function methods.Inverse(c)
    -- Transpose rotation. Negate rotated translation.
    local nr00, nr01, nr02 = c._r00, c._r10, c._r20
    local nr10, nr11, nr12 = c._r01, c._r11, c._r21
    local nr20, nr21, nr22 = c._r02, c._r12, c._r22
    local nx = -(nr00 * c._x + nr01 * c._y + nr02 * c._z)
    local ny = -(nr10 * c._x + nr11 * c._y + nr12 * c._z)
    local nz = -(nr20 * c._x + nr21 * c._y + nr22 * c._z)
    return newRaw(nx, ny, nz, nr00, nr01, nr02, nr10, nr11, nr12, nr20, nr21, nr22)
end

function methods.ToWorldSpace(c, other)
    return c * other
end

function methods.ToObjectSpace(c, other)
    return methods.Inverse(c) * other
end

function methods.VectorToWorldSpace(c, v)
    local x, y, z = rotateVector(c, v.X, v.Y, v.Z)
    return Vector3.new(x, y, z)
end

function methods.VectorToObjectSpace(c, v)
    -- Apply transpose rotation.
    local x = c._r00 * v.X + c._r10 * v.Y + c._r20 * v.Z
    local y = c._r01 * v.X + c._r11 * v.Y + c._r21 * v.Z
    local z = c._r02 * v.X + c._r12 * v.Y + c._r22 * v.Z
    return Vector3.new(x, y, z)
end

function methods.PointToWorldSpace(c, v)
    return c * v
end

function methods.PointToObjectSpace(c, v)
    return methods.Inverse(c) * v
end

function methods.Lerp(a, b, t)
    -- Linear interp on translation; nlerp on each row of the rotation matrix
    -- then re-orthonormalise. Cheap and adequate for the mock.
    local x = a._x + (b._x - a._x) * t
    local y = a._y + (b._y - a._y) * t
    local z = a._z + (b._z - a._z) * t
    local function l(p, q) return p + (q - p) * t end
    -- Build columns via slerp-on-rows (approximation).
    local xVec = Vector3.new(
        l(a._r00, b._r00), l(a._r10, b._r10), l(a._r20, b._r20)
    ).Unit
    local yVec = Vector3.new(
        l(a._r01, b._r01), l(a._r11, b._r11), l(a._r21, b._r21)
    ).Unit
    local zVec = xVec:Cross(yVec).Unit
    yVec = zVec:Cross(xVec).Unit
    return newRaw(
        x, y, z,
        xVec.X, yVec.X, zVec.X,
        xVec.Y, yVec.Y, zVec.Y,
        xVec.Z, yVec.Z, zVec.Z
    )
end

function methods.GetComponents(c)
    return c._x, c._y, c._z,
        c._r00, c._r01, c._r02,
        c._r10, c._r11, c._r12,
        c._r20, c._r21, c._r22
end
methods.components = methods.GetComponents

function methods.ToEulerAnglesXYZ(c)
    -- Inverse of CFrame.Angles. sy = r02; cy = sqrt(1 - sy^2).
    local sy = c._r02
    local cy = math.sqrt(math.max(0, 1 - sy * sy))
    local rx, ry, rz
    if cy > 1e-6 then
        rx = math.atan2(-c._r12, c._r22)
        ry = math.atan2(sy, cy)
        rz = math.atan2(-c._r01, c._r00)
    else
        -- Gimbal lock.
        rx = math.atan2(c._r21, c._r11)
        ry = math.atan2(sy, cy)
        rz = 0
    end
    return rx, ry, rz
end
methods.toEulerAnglesXYZ = methods.ToEulerAnglesXYZ

mt.__index = function(self, key)
    if key == "Position" then return Vector3.new(self._x, self._y, self._z) end
    if key == "X" then return self._x end
    if key == "Y" then return self._y end
    if key == "Z" then return self._z end
    if key == "LookVector" then return Vector3.new(-self._r02, -self._r12, -self._r22) end
    if key == "RightVector" then return Vector3.new(self._r00, self._r10, self._r20) end
    if key == "UpVector" then return Vector3.new(self._r01, self._r11, self._r21) end
    if key == "XVector" then return Vector3.new(self._r00, self._r10, self._r20) end
    if key == "YVector" then return Vector3.new(self._r01, self._r11, self._r21) end
    if key == "ZVector" then return Vector3.new(self._r02, self._r12, self._r22) end
    if key == "Rotation" then
        return newRaw(
            0, 0, 0,
            self._r00, self._r01, self._r02,
            self._r10, self._r11, self._r12,
            self._r20, self._r21, self._r22
        )
    end
    return methods[key]
end

mt.__mul = function(a, b)
    if typeOf(b) == "CFrame" then
        -- CFrame * CFrame
        local r00 = a._r00 * b._r00 + a._r01 * b._r10 + a._r02 * b._r20
        local r01 = a._r00 * b._r01 + a._r01 * b._r11 + a._r02 * b._r21
        local r02 = a._r00 * b._r02 + a._r01 * b._r12 + a._r02 * b._r22
        local r10 = a._r10 * b._r00 + a._r11 * b._r10 + a._r12 * b._r20
        local r11 = a._r10 * b._r01 + a._r11 * b._r11 + a._r12 * b._r21
        local r12 = a._r10 * b._r02 + a._r11 * b._r12 + a._r12 * b._r22
        local r20 = a._r20 * b._r00 + a._r21 * b._r10 + a._r22 * b._r20
        local r21 = a._r20 * b._r01 + a._r21 * b._r11 + a._r22 * b._r21
        local r22 = a._r20 * b._r02 + a._r21 * b._r12 + a._r22 * b._r22
        local x, y, z = rotateVector(a, b._x, b._y, b._z)
        return newRaw(a._x + x, a._y + y, a._z + z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
    end
    if typeOf(b) == "Vector3" then
        local x, y, z = rotateVector(a, b.X, b.Y, b.Z)
        return Vector3.new(a._x + x, a._y + y, a._z + z)
    end
    error("CFrame * unsupported type", 2)
end

mt.__add = function(a, v)
    assert(typeOf(v) == "Vector3", "CFrame + Vector3 expected")
    return newRaw(
        a._x + v.X, a._y + v.Y, a._z + v.Z,
        a._r00, a._r01, a._r02,
        a._r10, a._r11, a._r12,
        a._r20, a._r21, a._r22
    )
end

mt.__sub = function(a, v)
    assert(typeOf(v) == "Vector3", "CFrame - Vector3 expected")
    return newRaw(
        a._x - v.X, a._y - v.Y, a._z - v.Z,
        a._r00, a._r01, a._r02,
        a._r10, a._r11, a._r12,
        a._r20, a._r21, a._r22
    )
end

mt.__eq = function(a, b)
    return a._x == b._x and a._y == b._y and a._z == b._z
        and a._r00 == b._r00 and a._r01 == b._r01 and a._r02 == b._r02
        and a._r10 == b._r10 and a._r11 == b._r11 and a._r12 == b._r12
        and a._r20 == b._r20 and a._r21 == b._r21 and a._r22 == b._r22
end

mt.__tostring = function(a)
    return string.format(
        "%g, %g, %g, %g, %g, %g, %g, %g, %g, %g, %g, %g",
        a._x, a._y, a._z,
        a._r00, a._r01, a._r02,
        a._r10, a._r11, a._r12,
        a._r20, a._r21, a._r22
    )
end

CFrame.new = new
CFrame.identity = identityAt(0, 0, 0)

return CFrame
