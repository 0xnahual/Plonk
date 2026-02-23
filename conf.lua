local RELEASE = false

function love.conf(t)
    t.window.title = RELEASE and "My Game" or "FORGE Editor"
    t.window.width = 1280
    t.window.height = 720
    t.window.resizable = true
    t.window.minwidth = 960
    t.window.minheight = 540
    t.window.highdpi = true
    t.modules.joystick = true
    t.modules.physics = true
end
