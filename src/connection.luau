--!strict
-- RBXScriptConnection mock.
-- Returned by Signal:Connect / :Once / :ConnectParallel.
-- Holds back-ref to the signal so :Disconnect can splice itself out.

local Connection = {}
Connection.__index = Connection

export type Connection = {
    Connected: boolean,
    Disconnect: (self: Connection) -> (),
    -- Internal: used by Signal:Fire to skip dead handlers during snapshot dispatch.
    _signal: any,
    _fn: ((...any) -> ())?,
    _disconnected: boolean,
}

function Connection.new(signal: any, fn: (...any) -> ()): Connection
    local self = setmetatable({
        Connected = true,
        _signal = signal,
        _fn = fn,
        _disconnected = false,
    }, Connection)
    return (self :: any) :: Connection
end

function Connection:Disconnect()
    if self._disconnected then
        return
    end
    self._disconnected = true
    self.Connected = false
    local sig = self._signal
    if sig then
        sig:_removeConnection(self)
    end
    -- Drop refs so closures/upvalues can be GC'd even if user keeps the handle.
    self._fn = nil
    self._signal = nil
end

return Connection
