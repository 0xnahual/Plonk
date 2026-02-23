local Utils = {}

local sqrt, atan2, max, min, random, abs = math.sqrt, math.atan2, math.max, math.min, math.random, math.abs

function Utils.lerp(a, b, t) return a + (b - a) * t end
function Utils.clamp(val, lo, hi) return max(lo, min(hi, val)) end
function Utils.distance(x1, y1, x2, y2) local dx, dy = x2 - x1, y2 - y1; return sqrt(dx * dx + dy * dy) end
function Utils.angle(x1, y1, x2, y2) return atan2(y2 - y1, x2 - x1) end

function Utils.normalize(x, y)
    local len = sqrt(x * x + y * y)
    if len == 0 then return 0, 0 end
    return x / len, y / len
end

function Utils.random_float(lo, hi) return lo + math.random() * (hi - lo) end
function Utils.sign(x) return x > 0 and 1 or (x < 0 and -1 or 0) end

function Utils.approach(current, target, step)
    if current < target then
        return min(current + step, target)
    else
        return max(current - step, target)
    end
end

function Utils.deep_copy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[Utils.deep_copy(k)] = Utils.deep_copy(v)
    end
    return setmetatable(copy, getmetatable(t))
end

function Utils.merge(t1, t2)
    local r = {}
    for k, v in pairs(t1) do r[k] = v end
    for k, v in pairs(t2) do r[k] = v end
    return r
end

function Utils.keys(t) local r = {}; for k in pairs(t) do r[#r + 1] = k end; return r end
function Utils.values(t) local r = {}; for _, v in pairs(t) do r[#r + 1] = v end; return r end
function Utils.contains(t, value) for _, v in pairs(t) do if v == value then return true end end; return false end

function Utils.filter(t, fn)
    local r = {}
    for i, v in ipairs(t) do if fn(v, i) then r[#r + 1] = v end end
    return r
end

function Utils.map(t, fn)
    local r = {}
    for i, v in ipairs(t) do r[#r + 1] = fn(v, i) end
    return r
end

function Utils.shuffle(t)
    local r = {}
    for i = 1, #t do r[i] = t[i] end
    for i = #r, 2, -1 do
        local j = random(i)
        r[i], r[j] = r[j], r[i]
    end
    return r
end

function Utils.pick(t) return t[random(#t)] end

function Utils.split(str, sep)
    local r = {}
    for part in str:gmatch("([^" .. sep .. "]+)") do r[#r + 1] = part end
    return r
end

function Utils.trim(str) return str:match("^%s*(.-)%s*$") end

return Utils
