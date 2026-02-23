local HotReload = {}

local watched = {}
local poll_interval = 0.5
local elapsed = 0

function HotReload.watch(filepath, callback)
    local source = love.filesystem.getSource()
    local full = source .. "/" .. filepath
    local info = love.filesystem.getInfo(filepath)
    watched[filepath] = {
        full_path = full,
        callback = callback,
        modtime = info and info.modtime or 0,
    }
end

function HotReload.unwatch(filepath)
    watched[filepath] = nil
end

function HotReload.update(dt)
    elapsed = elapsed + dt
    if elapsed < poll_interval then return end
    elapsed = 0

    for filepath, entry in pairs(watched) do
        local info = love.filesystem.getInfo(filepath)
        if info and info.modtime and info.modtime ~= entry.modtime then
            entry.modtime = info.modtime
            entry.callback(filepath)
        end
    end
end

function HotReload.setPollInterval(seconds)
    poll_interval = seconds
end

function HotReload.clear()
    watched = {}
end

return HotReload
