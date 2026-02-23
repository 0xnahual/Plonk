local Save = {}

local auto_timers = {}

local function serialize(val, indent)
    indent = indent or 0
    local t = type(val)
    if t == "number" then
        if val == math.floor(val) then return tostring(val) end
        return string.format("%.6g", val)
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "boolean" then
        return tostring(val)
    elseif t == "table" then
        local pad = string.rep("    ", indent)
        local pad2 = string.rep("    ", indent + 1)
        local is_array = #val > 0
        local parts = {}
        if is_array then
            for _, v in ipairs(val) do
                parts[#parts + 1] = pad2 .. serialize(v, indent + 1)
            end
        else
            local keys = {}
            for k in pairs(val) do keys[#keys + 1] = k end
            table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
            for _, k in ipairs(keys) do
                local ks
                if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                    ks = k
                else
                    ks = "[" .. serialize(k, indent + 1) .. "]"
                end
                parts[#parts + 1] = pad2 .. ks .. " = " .. serialize(val[k], indent + 1)
            end
        end
        if #parts == 0 then return "{}" end
        return "{\n" .. table.concat(parts, ",\n") .. ",\n" .. pad .. "}"
    elseif t == "function" or t == "userdata" or t == "thread" then
        error("forge.save: cannot serialize " .. t)
    end
    return "nil"
end

function Save.write(slot, data)
    local content = serialize(data)
    love.filesystem.write(slot .. ".sav", content)
end

function Save.read(slot)
    local path = slot .. ".sav"
    if not love.filesystem.getInfo(path) then return nil end
    local content = love.filesystem.read(path)
    local fn, err = loadstring("return " .. content)
    if not fn then error("forge.save: corrupt save '" .. slot .. "': " .. tostring(err)) end
    return fn()
end

function Save.exists(slot)
    return love.filesystem.getInfo(slot .. ".sav") ~= nil
end

function Save.delete(slot)
    love.filesystem.remove(slot .. ".sav")
end

function Save.auto(slot, get_state_fn, interval)
    auto_timers[slot] = { fn = get_state_fn, interval = interval, elapsed = 0 }
end

function Save.update(dt)
    for slot, t in pairs(auto_timers) do
        t.elapsed = t.elapsed + dt
        if t.elapsed >= t.interval then
            t.elapsed = 0
            Save.write(slot, t.fn())
        end
    end
end

return Save
