-- game/init.lua
-- Your game config. Set up input bindings and pick a starting scene.
-- All callback plumbing is handled by forge — just write game logic.

local forge = require("forge")

-- Input bindings
forge.input.bind("move_left",  {"a", "left"})
forge.input.bind("move_right", {"d", "right"})
forge.input.bind("jump",       {"space", "w", "up"})
forge.input.bind("interact",   {"e"})

-- Starting scene
forge.scene.switch(require("game.scenes.play"))
