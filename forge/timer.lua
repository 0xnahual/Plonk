local Timer = {}
local timers = {}
local next_id = 1

local easing = {}
easing["linear"]      = function(t) return t end
easing["in-quad"]     = function(t) return t * t end
easing["out-quad"]    = function(t) return t * (2 - t) end
easing["in-out-quad"] = function(t) return t < 0.5 and 2 * t * t or -1 + (4 - 2 * t) * t end
easing["in-cubic"]    = function(t) return t * t * t end
easing["out-cubic"]   = function(t) local u = t - 1; return u * u * u + 1 end
easing["in-out-cubic"] = function(t) return t < 0.5 and 4 * t * t * t or (t - 1) * (2 * t - 2) * (2 * t - 2) + 1 end
easing["in-expo"]     = function(t) return t == 0 and 0 or 2 ^ (10 * (t - 1)) end
easing["out-expo"]    = function(t) return t == 1 and 1 or 1 - 2 ^ (-10 * t) end
easing["in-out-expo"] = function(t)
    if t == 0 then return 0 end
    if t == 1 then return 1 end
    return t < 0.5 and 2 ^ (20 * t - 10) / 2 or (2 - 2 ^ (-20 * t + 10)) / 2
end
easing["in-back"]     = function(t) local s = 1.70158; return t * t * ((s + 1) * t - s) end
easing["out-back"]    = function(t) local s = 1.70158; t = t - 1; return t * t * ((s + 1) * t + s) + 1 end
easing["in-out-back"] = function(t)
    local s = 1.70158 * 1.525
    t = t * 2
    if t < 1 then return 0.5 * (t * t * ((s + 1) * t - s))
    else t = t - 2; return 0.5 * (t * t * ((s + 1) * t + s) + 2) end
end
easing["in-elastic"] = function(t)
    if t == 0 or t == 1 then return t end
    return -2 ^ (10 * (t - 1)) * math.sin((t - 1.1) * 5 * math.pi)
end
easing["out-elastic"] = function(t)
    if t == 0 or t == 1 then return t end
    return 2 ^ (-10 * t) * math.sin((t - 0.1) * 5 * math.pi) + 1
end
Timer.easing = easing

function Timer.after(delay, fn)
    local id = next_id; next_id = next_id + 1
    timers[id] = { type = "after", delay = delay, elapsed = 0, fn = fn, paused = false }
    return id
end

function Timer.every(interval, fn, count)
    local id = next_id; next_id = next_id + 1
    timers[id] = { type = "every", interval = interval, elapsed = 0, fn = fn, count = count, done = 0, paused = false }
    return id
end

function Timer.tween(duration, target, values, ease_name, on_complete)
    local id = next_id; next_id = next_id + 1
    local ease_fn = easing[ease_name or "linear"] or easing["linear"]
    local initial = {}
    for k in pairs(values) do initial[k] = target[k] end
    timers[id] = {
        type = "tween", duration = duration, elapsed = 0,
        target = target, values = values, initial = initial,
        ease = ease_fn, on_complete = on_complete, paused = false,
    }
    return id
end

function Timer.cancel(id) timers[id] = nil end
function Timer.pause(id) if timers[id] then timers[id].paused = true end end
function Timer.resume(id) if timers[id] then timers[id].paused = false end end
function Timer.clear() timers = {} end

function Timer.update(dt)
    local to_remove = {}
    for id, t in pairs(timers) do
        if not t.paused then
            t.elapsed = t.elapsed + dt
            if t.type == "after" then
                if t.elapsed >= t.delay then
                    t.fn()
                    to_remove[#to_remove + 1] = id
                end
            elseif t.type == "every" then
                while t.elapsed >= t.interval do
                    t.elapsed = t.elapsed - t.interval
                    t.fn()
                    t.done = t.done + 1
                    if t.count and t.done >= t.count then
                        to_remove[#to_remove + 1] = id
                        break
                    end
                end
            elseif t.type == "tween" then
                local progress = math.min(t.elapsed / t.duration, 1)
                local eased = t.ease(progress)
                for k, v in pairs(t.values) do
                    t.target[k] = t.initial[k] + (v - t.initial[k]) * eased
                end
                if progress >= 1 then
                    if t.on_complete then t.on_complete() end
                    to_remove[#to_remove + 1] = id
                end
            end
        end
    end
    for _, id in ipairs(to_remove) do timers[id] = nil end
end

return Timer
