--!strict
-- RBXScriptSignal mock.
--
-- Semantics:
--   * Deferred dispatch by default (matches Roblox SignalBehavior = Deferred):
--     handlers run via `task.defer`, not synchronously inside :Fire.
--   * Pass `{ immediate = true }` to Signal.new for synchronous dispatch.
--   * Listener list is snapshotted at fire time:
--       - Handlers connected mid-fire do NOT run for that in-flight fire.
--       - Handlers disconnected mid-fire are skipped if they have not yet run.
--   * Handler errors are caught and logged via `warn`, never re-thrown — one
--     bad handler must not stop the others (Roblox parity).
--   * :Wait resumes every waiter with the fired args.
--   * :ConnectParallel is aliased to :Connect (real parallel Luau out of scope).
--
-- Internal API consumed by the rest of the codebase (not part of the Roblox
-- surface): Signal.new, signal:Fire, signal:_removeConnection,
-- signal:DisconnectAll.

local Connection = require("./connection")

local task = zune.task
local stderr = zune.io.stderr

local function warn(msg: string)
    stderr:write(msg .. "\n")
end

type Conn = Connection.Connection

local Signal = {}
Signal.__index = Signal

export type Signal = {
    Connect: (self: Signal, fn: (...any) -> ()) -> Conn,
    Once: (self: Signal, fn: (...any) -> ()) -> Conn,
    ConnectParallel: (self: Signal, fn: (...any) -> ()) -> Conn,
    Wait: (self: Signal) -> ...any,
    DisconnectAll: (self: Signal) -> (),
    Fire: (self: Signal, ...any) -> (),
    _connections: { Conn },
    _waiters: { thread },
    _immediate: boolean,
}

type Options = {
    immediate: boolean?,
}

function Signal.new(opts: Options?): Signal
    local self = setmetatable({
        _connections = {},
        _waiters = {},
        _immediate = if opts and opts.immediate then true else false,
    }, Signal)
    return (self :: any) :: Signal
end

function Signal:Connect(fn: (...any) -> ()): Conn
    assert(type(fn) == "function", "Signal:Connect expects a function")
    local conn = Connection.new(self, fn)
    table.insert(self._connections, conn)
    return conn
end

function Signal:ConnectParallel(fn: (...any) -> ()): Conn
    return self:Connect(fn)
end

function Signal:Once(fn: (...any) -> ()): Conn
    assert(type(fn) == "function", "Signal:Once expects a function")
    local conn
    conn = self:Connect(function(...)
        if conn then
            conn:Disconnect()
        end
        fn(...)
    end)
    return conn
end

function Signal:Wait(): ...any
    local co = coroutine.running()
    assert(co, "Signal:Wait must be called from a coroutine")
    table.insert(self._waiters, co)
    return coroutine.yield()
end

function Signal:_removeConnection(conn: Conn)
    local list = self._connections
    for i = #list, 1, -1 do
        if list[i] == conn then
            table.remove(list, i)
            break
        end
    end
end

local function dispatchOne(fn: (...any) -> (), ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[Signal] handler error: " .. tostring(err))
    end
end

local function dispatchConn(conn: Conn, ...)
    if conn._disconnected then
        return
    end
    local fn = conn._fn
    if not fn then
        return
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[Signal] handler error: " .. tostring(err))
    end
end

function Signal:Fire(...)
    -- Snapshot so mutations during dispatch (connect/disconnect) don't affect
    -- this fire. Connections added mid-fire are excluded; connections removed
    -- mid-fire are skipped via the _disconnected flag check below.
    local snapshot = table.clone(self._connections)
    local waiters = self._waiters
    self._waiters = {}

    local immediate = self._immediate
    local args = table.pack(...)

    -- Resume Wait()'ers. Order: Roblox resumes them deferred in deferred-mode,
    -- immediately in immediate-mode.
    for _, co in waiters do
        if immediate then
            local ok, err = coroutine.resume(co, table.unpack(args, 1, args.n))
            if not ok then
                warn("[Signal] waiter resume error: " .. tostring(err))
            end
        else
            task.defer(co, table.unpack(args, 1, args.n))
        end
    end

    for _, conn in snapshot do
        if immediate then
            if conn._disconnected then
                continue
            end
            local fn = conn._fn
            if not fn then
                continue
            end
            dispatchOne(fn, table.unpack(args, 1, args.n))
        else
            task.defer(dispatchConn, conn, table.unpack(args, 1, args.n))
        end
    end
end

function Signal:DisconnectAll()
    local list = self._connections
    self._connections = {}
    for _, conn in list do
        conn._disconnected = true
        conn.Connected = false
        conn._fn = nil
        conn._signal = nil
    end
end

return Signal
