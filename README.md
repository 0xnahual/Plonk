# FORGE

A 2D game framework and visual editor for [LÖVE2D](https://love2d.org/), built for vibe-coding with AI.

Clone it. Run `love .`. Build your game.

---

## Requirements

- [LÖVE2D 11.5](https://love2d.org/)

---

## Start a new game

```bash
git clone https://github.com/yourname/forge my-game
cd my-game
rm -rf .git && git init
love .
```

The editor opens. Start placing entities.

---

## Project structure

```
my-game/
├── main.lua           # Entry point — one flag switches editor ↔ release
├── conf.lua           # Window config
├── game/              # YOUR code lives here
│   ├── init.lua       # Input bindings + starting scene
│   └── scenes/
│       └── play.lua   # Your first scene
├── scenes/            # Scene files — editor reads and writes these
├── templates/         # Entity templates for the Place tool
├── assets/            # Sprites, audio, maps
├── forge/             # Framework (don't touch)
└── editor/            # Editor (don't touch)
```

---

## Writing your game

**`game/init.lua`** — set up input and pick a starting scene:

```lua
local forge = require("forge")

forge.input.bind("move_left",  {"a", "left"})
forge.input.bind("move_right", {"d", "right"})
forge.input.bind("jump",       {"space"})

forge.scene.switch(require("game.scenes.play"))
```

**`game/scenes/play.lua`** — your gameplay logic:

```lua
local forge = require("forge")
local PlayScene = {}

function PlayScene:enter()
    self.world = forge.ecs.new()
    -- spawn entities, register systems
end

function PlayScene:update(dt) self.world:update(dt) end
function PlayScene:draw()     self.world:draw() end

return PlayScene
```

That's it. Forge handles all the LÖVE2D callback wiring.

---

## Shipping

Set `RELEASE = true` in `main.lua` and `conf.lua`. The editor is skipped entirely — `game/init.lua` boots directly. Optionally delete `editor/` to reduce file size.

---

## Editor

`love .` opens the editor. Press **F5** to playtest, **Escape** to return.

| Shortcut | Action |
|----------|--------|
| `Ctrl+S` | Save scene |
| `Ctrl+Z / Ctrl+Shift+Z` | Undo / Redo |
| `Ctrl+D` | Duplicate selected |
| `Delete` | Remove selected |
| `F5` | Play mode |
| `Escape` | Back to editor |
| `G` | Toggle grid snap |
| `1` `2` `3` | Select / Place / Paint mode |
| Arrow keys | Nudge selected |
| Scroll | Zoom |
| Middle mouse | Pan |

---

## AI workflow

Scene files are plain Lua tables. An AI can read them, add entities, tweak values, and save — the editor hot-reloads in 0.5 seconds.

```
Editor open → tell AI "add 5 slimes on the platform"
→ AI edits scenes/level1.lua
→ Editor reloads → slimes appear
→ drag them around → Ctrl+S
→ tell AI "make them patrol"
→ done
```

No plugin. No API. No protocol. Just files.

---

## Framework

```lua
local forge = require("forge")
```

| Module | What it does |
|--------|-------------|
| `forge.ecs` | Entity-Component-System |
| `forge.scene` | Stack-based scene manager |
| `forge.input` | Action-based input (keys, mouse, gamepad) |
| `forge.camera` | Follow, shake, zoom, bounds |
| `forge.timer` | Delays, repeating calls, tweens |
| `forge.collision` | AABB/circle with spatial hash |
| `forge.animation` | Spritesheet animation |
| `forge.audio` | Sound pooling, music crossfade |
| `forge.signal` | Pub/sub events |
| `forge.state` | Finite state machine |
| `forge.save` | Save/load via love.filesystem |
| `forge.ui` | Immediate-mode UI |
| `forge.debug` | FPS overlay, watches, console |
| `forge.utils` | Math, table, string helpers |

See [`forge.md`](forge.md) for full API docs.

---

## Updating forge

Pull the latest framework and editor into an existing project without touching your game code:

```bash
git remote add forge https://github.com/yourname/forge
git fetch forge
git checkout forge/main -- forge/ editor/
```

---

## License

MIT
