--!nonstrict
local Scheduler = {
    time = 0,
    frame = 0,
    frameRate = 60,
    _runService = nil,
    _hooks = {},
    _timers = {},
}

function Scheduler.bindRunService(runService)
    Scheduler._runService = runService
end

function Scheduler.onStep(fn)
    table.insert(Scheduler._hooks, fn)
end

function Scheduler.delay(seconds, fn)
    table.insert(Scheduler._timers, { at = Scheduler.time + seconds, fn = fn })
end

local function flushTimers()
    local i = 1
    while i <= #Scheduler._timers do
        local timer = Scheduler._timers[i]
        if timer.at <= Scheduler.time then
            table.remove(Scheduler._timers, i)
            timer.fn()
        else
            i += 1
        end
    end
end

function Scheduler.step(dt)
    dt = dt or (1 / Scheduler.frameRate)
    Scheduler.time += dt
    Scheduler.frame += 1
    local rs = Scheduler._runService
    if rs then
        if rs:IsClient() then
            for _, binding in rawget(rs, "_renderBindings") do
                binding.fn(dt)
            end
            rs.RenderStepped:Fire(dt)
            rs.PreRender:Fire(dt)
        end
        rs.Stepped:Fire(Scheduler.time, dt)
        rs.PreSimulation:Fire(dt)
    end
    for _, hook in Scheduler._hooks do
        hook(dt)
    end
    if rs then
        rs.PostSimulation:Fire(dt)
        rs.Heartbeat:Fire(dt)
        rs.PostRender:Fire(dt)
    end
    flushTimers()
end

function Scheduler.runFrames(n, dt)
    for _ = 1, n do
        Scheduler.step(dt)
    end
end

function Scheduler.reset()
    Scheduler.time = 0
    Scheduler.frame = 0
    table.clear(Scheduler._timers)
end

return Scheduler
