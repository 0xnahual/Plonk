local Debug = {}

local lg = love.graphics

Debug.active = false

local watches = {}
local log_lines = {}
local max_log = 50

function Debug.toggle()
    Debug.active = not Debug.active
end

function Debug.watch(name, value)
    watches[name] = value
end

function Debug.log(msg)
    log_lines[#log_lines + 1] = tostring(msg)
    if #log_lines > max_log then table.remove(log_lines, 1) end
end

function Debug.draw()
    if not Debug.active then return end

    lg.setColor(0, 0, 0, 0.7)
    lg.rectangle("fill", 4, 4, 220, 20 + 16 * (3 + #(next(watches) and watches or {})))
    lg.setColor(0, 1, 0, 1)

    local y = 8
    lg.print(string.format("FPS: %d", love.timer.getFPS()), 8, y); y = y + 16
    lg.print(string.format("Memory: %.1f KB", collectgarbage("count")), 8, y); y = y + 16
    lg.print(string.format("Draw calls: %d", lg.getStats().drawcalls), 8, y); y = y + 16

    for name, val in pairs(watches) do
        lg.print(name .. ": " .. tostring(val), 8, y)
        y = y + 16
    end

    if #log_lines > 0 then
        local lh = math.min(#log_lines, 8)
        local ly = lg.getHeight() - 8 - lh * 14
        lg.setColor(0, 0, 0, 0.7)
        lg.rectangle("fill", 4, ly - 4, 400, lh * 14 + 8)
        lg.setColor(0.8, 0.8, 0.8, 1)
        for i = math.max(1, #log_lines - lh + 1), #log_lines do
            lg.print(log_lines[i], 8, ly)
            ly = ly + 14
        end
    end

    lg.setColor(1, 1, 1, 1)
end

return Debug
