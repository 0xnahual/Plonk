-- main.lua
-- RELEASE = false → editor (default)
-- RELEASE = true  → game only, no editor

local RELEASE = false

local forge = require("forge")
local Editor = not RELEASE and require("editor") or nil

function love.load()
    love.graphics.setBackgroundColor(0.1, 0.1, 0.12)
    love.keyboard.setKeyRepeat(true)
    love.graphics.setLineStyle("rough")
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.graphics.setFont(love.graphics.newFont(9))

    if RELEASE then
        require("game.init")
    else
        local scene = love.filesystem.getInfo("scenes/level1.lua") and "scenes/level1.lua" or nil
        Editor.load(scene)
    end
end

local function playing()
    return RELEASE or Editor.getState().playing
end

function love.update(dt)
    if playing() then
        forge.timer.update(dt)
        forge.input.update()
        forge.scene.update(dt)
    else
        Editor.update(dt)
    end
end

function love.draw()
    if playing() then
        forge.scene.draw()
        if not RELEASE then
            love.graphics.setColor(1, 0.3, 0.3, 0.8)
            love.graphics.print("PLAYING — Press Escape to return to editor", 10, 10)
        end
    else
        Editor.draw()
    end
end

function love.keypressed(key)
    if playing() then
        forge.input.keypressed(key)
        if not RELEASE and key == "escape" then
            Editor.keypressed(key)
        else
            forge.scene.keypressed(key)
        end
    else
        Editor.keypressed(key)
    end
end

function love.keyreleased(key)
    if playing() then
        forge.input.keyreleased(key)
        forge.scene.keyreleased(key)
    end
end

function love.mousepressed(x, y, button)
    if playing() then
        forge.input.mousepressed(button)
        forge.scene.mousepressed(x, y, button)
    else
        Editor.mousepressed(x, y, button)
    end
end

function love.mousereleased(x, y, button)
    if playing() then
        forge.input.mousereleased(button)
        forge.scene.mousereleased(x, y, button)
    else
        Editor.mousereleased(x, y, button)
    end
end

function love.mousemoved(x, y, dx, dy)
    if playing() then
        forge.scene.mousemoved(x, y, dx, dy)
    else
        Editor.mousemoved(x, y, dx, dy)
    end
end

function love.wheelmoved(x, y)
    if playing() then
        forge.scene.wheelmoved(x, y)
    else
        Editor.wheelmoved(x, y)
    end
end

function love.textinput(text)
    if playing() then
        forge.scene.textinput(text)
    else
        Editor.textinput(text)
    end
end

function love.resize(w, h)
    if playing() then
        forge.scene.resize(w, h)
    end
end
