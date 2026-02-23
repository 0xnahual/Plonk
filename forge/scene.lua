local Scene = {}
local stack = {}

local function current() return stack[#stack] end

function Scene.switch(scene, ...)
    local old = current()
    if old and old.leave then old:leave() end
    stack = { scene }
    if scene.enter then scene:enter(old, ...) end
end

function Scene.push(scene, ...)
    local old = current()
    if old and old.pause then old:pause() end
    stack[#stack + 1] = scene
    if scene.enter then scene:enter(old, ...) end
end

function Scene.pop(...)
    local old = current()
    if old and old.leave then old:leave() end
    stack[#stack] = nil
    local top = current()
    if top and top.resume then top:resume(...) end
end

function Scene.update(dt)
    local s = current()
    if s and s.update then s:update(dt) end
end

function Scene.draw()
    local s = current()
    if s and s.draw then s:draw() end
end

local callbacks = {
    "keypressed", "keyreleased", "mousepressed", "mousereleased",
    "mousemoved", "wheelmoved", "textinput", "resize",
}

for _, cb in ipairs(callbacks) do
    Scene[cb] = function(...)
        local s = current()
        if s and s[cb] then s[cb](s, ...) end
    end
end

function Scene.current() return current() end
function Scene.depth() return #stack end

return Scene
