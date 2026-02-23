local Serializer = {}

local function is_identifier(s)
    return type(s) == "string" and s:match("^[%a_][%w_]*$") ~= nil
end

local function is_array(t)
    local n = #t
    if n == 0 then
        return next(t) == nil
    end
    for i = 1, n do
        if t[i] == nil then return false end
    end
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    return count == n
end

local function serialize_value(val, indent)
    local t = type(val)
    if t == "nil" then
        return "nil"
    elseif t == "boolean" then
        return tostring(val)
    elseif t == "number" then
        if val == math.floor(val) and math.abs(val) < 2^53 then
            return tostring(val)
        end
        return string.format("%.6g", val)
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "table" then
        local pad = string.rep("    ", indent)
        local pad2 = string.rep("    ", indent + 1)
        local parts = {}

        if is_array(val) then
            local all_simple = true
            for _, v in ipairs(val) do
                if type(v) == "table" then all_simple = false; break end
            end
            if all_simple and #val <= 8 then
                local inline = {}
                for _, v in ipairs(val) do
                    inline[#inline + 1] = serialize_value(v, indent + 1)
                end
                return "{ " .. table.concat(inline, ", ") .. " }"
            end
            for _, v in ipairs(val) do
                parts[#parts + 1] = pad2 .. serialize_value(v, indent + 1)
            end
        else
            local keys = {}
            for k in pairs(val) do keys[#keys + 1] = k end
            table.sort(keys, function(a, b)
                local ta, tb = type(a), type(b)
                if ta ~= tb then return ta < tb end
                return tostring(a) < tostring(b)
            end)
            for _, k in ipairs(keys) do
                local ks
                if is_identifier(k) then
                    ks = k
                else
                    ks = "[" .. serialize_value(k, 0) .. "]"
                end
                parts[#parts + 1] = pad2 .. ks .. " = " .. serialize_value(val[k], indent + 1)
            end
        end

        if #parts == 0 then return "{}" end
        return "{\n" .. table.concat(parts, ",\n") .. ",\n" .. pad .. "}"
    end
    return "nil"
end

function Serializer.encode(scene_data)
    return "return " .. serialize_value(scene_data, 0) .. "\n"
end

function Serializer.save(filepath, scene_data)
    local content = Serializer.encode(scene_data)
    local source = love.filesystem.getSource()
    local full = source .. "/" .. filepath
    local f, err = io.open(full, "w")
    if not f then error("forge.editor.serializer: cannot write '" .. full .. "': " .. tostring(err)) end
    f:write(content)
    f:close()
    return true
end

function Serializer.load(filepath)
    local source = love.filesystem.getSource()
    local full = source .. "/" .. filepath

    local f = io.open(full, "r")
    if not f then
        if love.filesystem.getInfo(filepath) then
            local content = love.filesystem.read(filepath)
            local fn, err = loadstring(content)
            if not fn then error("forge.editor.serializer: parse error in '" .. filepath .. "': " .. tostring(err)) end
            return fn()
        end
        return nil
    end

    local content = f:read("*a")
    f:close()
    local fn, err = loadstring(content)
    if not fn then error("forge.editor.serializer: parse error in '" .. filepath .. "': " .. tostring(err)) end
    return fn()
end

return Serializer
