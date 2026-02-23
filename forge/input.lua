local Input = {}
local bindings = {}
local pressed_this_frame = {}
local released_this_frame = {}
local down_keys = {}
local down_mouse = {}

function Input.bind(action, keys)
    bindings[action] = keys
end

function Input.unbind(action)
    bindings[action] = nil
end

function Input.pressed(action)
    return pressed_this_frame[action] or false
end

function Input.down(action)
    if not bindings[action] then return false end
    for _, key in ipairs(bindings[action]) do
        if key == "mouse1" then
            if down_mouse[1] then return true end
        elseif key == "mouse2" then
            if down_mouse[2] then return true end
        elseif key == "mouse3" then
            if down_mouse[3] then return true end
        elseif down_keys[key] then
            return true
        end
    end
    return false
end

function Input.released(action)
    return released_this_frame[action] or false
end

function Input.axis(action)
    return 0
end

function Input.keypressed(key)
    down_keys[key] = true
    for action, keys in pairs(bindings) do
        for _, k in ipairs(keys) do
            if k == key then pressed_this_frame[action] = true end
        end
    end
end

function Input.keyreleased(key)
    down_keys[key] = nil
    for action, keys in pairs(bindings) do
        for _, k in ipairs(keys) do
            if k == key then released_this_frame[action] = true end
        end
    end
end

function Input.mousepressed(button)
    down_mouse[button] = true
    local name = "mouse" .. button
    for action, keys in pairs(bindings) do
        for _, k in ipairs(keys) do
            if k == name then pressed_this_frame[action] = true end
        end
    end
end

function Input.mousereleased(button)
    down_mouse[button] = nil
    local name = "mouse" .. button
    for action, keys in pairs(bindings) do
        for _, k in ipairs(keys) do
            if k == name then released_this_frame[action] = true end
        end
    end
end

function Input.update()
    pressed_this_frame = {}
    released_this_frame = {}
end

function Input.getMousePosition()
    return love.mouse.getPosition()
end

return Input
