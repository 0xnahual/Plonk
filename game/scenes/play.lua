-- game/scenes/play.lua
-- Example gameplay scene. This is where your game logic lives.

local forge = require("forge")

local PlayScene = {}

function PlayScene:enter()
    self.world = forge.ecs.new()
    -- TODO: load scene data, spawn entities, register systems
end

function PlayScene:update(dt)
    self.world:update(dt)
end

function PlayScene:draw()
    self.world:draw()
end

function PlayScene:keypressed(key)
    if key == "escape" then love.event.quit() end
end

return PlayScene
