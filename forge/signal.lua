local Signal = {}
local listeners = {}
local next_id = 1

function Signal.on(event, fn)
    if not listeners[event] then listeners[event] = {} end
    local id = next_id
    next_id = next_id + 1
    listeners[event][id] = fn
    return id
end

function Signal.once(event, fn)
    local id
    id = Signal.on(event, function(...)
        Signal.off(id)
        fn(...)
    end)
    return id
end

function Signal.off(handle)
    for _, evts in pairs(listeners) do
        if evts[handle] then evts[handle] = nil; return end
    end
end

function Signal.emit(event, ...)
    if not listeners[event] then return end
    for _, fn in pairs(listeners[event]) do fn(...) end
end

function Signal.clear(event)
    if event then
        listeners[event] = nil
    else
        listeners = {}
    end
end

return Signal
