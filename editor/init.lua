local Editor = {}

local Viewport = require("editor.viewport")
local Serializer = require("editor.serializer")
local History = require("editor.history")
local HotReload = require("editor.hotreload")
local Selection = require("editor.selection")
local Inspector = require("editor.inspector")
local Hierarchy = require("editor.hierarchy")
local Toolbar = require("editor.toolbar")
local TilemapPainter = require("editor.tilemap_painter")
local Utils = require("forge.utils")

local state = {
    mode = "select",
    scene = nil,
    scene_path = nil,
    scene_name = "untitled",
    camera = { x = 0, y = 0, zoom = 1 },
    selection = {},
    selection_type = nil,
    grid = { size = 32, snap = true, visible = true },
    panels = {
        hierarchy_w = 180,
        inspector_w = 260,
        toolbar_h = 44,
        status_h = 28,
    },
    dirty = false,
    playing = false,
    console_messages = {},

    -- place mode
    place_type = nil,

    -- paint mode
    paint_tile = 1,
    paint_layer = "foreground",

    -- drag state
    dragging = false,
    drag_start_wx = 0,
    drag_start_wy = 0,
    drag_offsets = {},

    -- pan state
    panning = false,
    pan_start_mx = 0,
    pan_start_my = 0,
    pan_start_cx = 0,
    pan_start_cy = 0,

    -- box select
    box_selecting = false,
    box_select = { x1 = 0, y1 = 0, x2 = 0, y2 = 0 },

    -- resize state
    resizing = false,
    resize_handle = nil,
    resize_start = nil,

    -- scene list
    available_scenes = {},
}

local history
local templates = {}
local place_types = {}

local function console_log(msg)
    state.console_messages[#state.console_messages + 1] = {
        text = tostring(msg),
        time = love.timer.getTime(),
    }
    if #state.console_messages > 30 then
        table.remove(state.console_messages, 1)
    end
end

local function scan_scenes()
    local scenes = {}
    local ok, items = pcall(love.filesystem.getDirectoryItems, "scenes")
    if ok and items then
        for _, name in ipairs(items) do
            if name:match("%.lua$") then
                scenes[#scenes + 1] = "scenes/" .. name
            end
        end
        table.sort(scenes)
    end
    state.available_scenes = scenes
end

local function load_templates()
    local ok, t = pcall(Serializer.load, "templates/entities.lua")
    if ok and t then
        templates = t
        place_types = {}
        for name in pairs(templates) do
            place_types[#place_types + 1] = name
        end
        table.sort(place_types)
        if #place_types > 0 and not state.place_type then
            state.place_type = place_types[1]
        end
    end
end

local function gen_id(base)
    if not state.scene or not state.scene.entities then return base .. "_1" end
    local max_n = 0
    for _, ent in ipairs(state.scene.entities) do
        if ent.id then
            local prefix, num = ent.id:match("^(" .. base .. "_?)(%d+)$")
            if prefix then max_n = math.max(max_n, tonumber(num)) end
        end
    end
    return base .. "_" .. (max_n + 1)
end

function Editor.load(scene_path)
    history = History.new()

    scan_scenes()
    load_templates()

    if scene_path then
        Editor.loadScene(scene_path)
    else
        state.scene = { name = "untitled", entities = {}, triggers = {}, camera = { x = 0, y = 0, zoom = 1 } }
        state.scene_path = nil
        state.scene_name = "untitled"
    end
end

function Editor.loadScene(path)
    local data = Serializer.load(path)
    if data then
        state.scene = data
        state.scene_path = path
        state.scene_name = data.name or path:match("([^/]+)%.lua$") or path
        state.selection = {}
        state.dirty = false
        Inspector.resetScroll()
        console_log("Loaded " .. path)

        HotReload.clear()
        HotReload.watch(path, function()
            local new_data = Serializer.load(path)
            if new_data then
                local cam = { x = state.camera.x, y = state.camera.y, zoom = state.camera.zoom }
                local sel = {}
                for i, v in ipairs(state.selection) do sel[i] = v end
                state.scene = new_data
                state.scene_name = new_data.name or state.scene_name
                state.camera = cam
                state.selection = sel
                state.dirty = false
                console_log("Hot-reloaded " .. path)
            end
        end)
    else
        console_log("Failed to load " .. path)
    end
end

function Editor.saveScene()
    if not state.scene then return end
    local path = state.scene_path or "scenes/untitled.lua"
    Serializer.save(path, state.scene)
    state.dirty = false
    scan_scenes()
    console_log("Saved " .. path)
end

function Editor.update(dt)
    if state.playing then return end
    HotReload.update(dt)
end

function Editor.draw()
    if state.playing then return end

    Viewport.drawBackground(state)
    TilemapPainter.drawTiles(state)
    Viewport.drawForeground(state)
    Viewport.endDraw()

    Hierarchy.draw(state)
    Inspector.draw(state)
    Toolbar.draw(state, state.available_scenes)
    Toolbar.drawScenePicker(state, state.available_scenes)
    TilemapPainter.drawPalette(state)

    if state.mode == "place" and state.place_type then
        Editor.drawPlacePalette()
    end

    Editor.drawStatusBar()
end

function Editor.drawPlacePalette()
    local lg = love.graphics
    local vx, vy, vw, vh = Viewport.getRect(state)
    local pw = 150
    local ph = 20 + #place_types * 22
    local px = vx + 8
    local py = vy + 8

    lg.setColor(0.08, 0.08, 0.10, 0.97)
    lg.rectangle("fill", px, py, pw, ph)
    lg.setColor(0.28, 0.26, 0.36, 1)
    lg.rectangle("line", px, py, pw, ph)

    lg.setColor(1.00, 0.84, 0.00, 1)
    lg.print("PLACE ENTITY", px + 6, py + 3)

    local iy = py + 18
    for _, name in ipairs(place_types) do
        local active = state.place_type == name
        if active then
            lg.setColor(1.00, 0.84, 0.00, 0.14)
            lg.rectangle("fill", px + 2, iy, pw - 4, 18)
            lg.setColor(1.00, 0.84, 0.00, 1)
        else
            lg.setColor(0.50, 0.48, 0.60, 1)
        end
        lg.print("> " .. name, px + 6, iy + 2)
        iy = iy + 20
    end
end

function Editor.drawStatusBar()
    local lg = love.graphics
    local ww, wh = lg.getDimensions()
    local sh = state.panels.status_h
    local sy = wh - sh
    local font = lg.getFont()
    local fh = font:getHeight()
    local ty = sy + (sh - fh) * 0.5

    lg.setColor(0.06, 0.06, 0.08, 1)
    lg.rectangle("fill", 0, sy, ww, sh)
    lg.setColor(0.28, 0.26, 0.36, 1)
    lg.line(0, sy, ww, sy)

    -- Left: stats pills
    local ent_count = state.scene and state.scene.entities and #state.scene.entities or 0
    local stats = {
        { label = "Entities",  value = tostring(ent_count) },
        { label = "Mode",      value = state.mode },
        { label = "Zoom",      value = string.format("%.0f%%", state.camera.zoom * 100) },
        { label = "FPS",       value = tostring(love.timer.getFPS()) },
    }

    local sx2 = state.panels.hierarchy_w + 8
    for _, s in ipairs(stats) do
        lg.setColor(0.52, 0.52, 0.62, 1)
        lg.print(s.label .. " ", sx2, ty)
        sx2 = sx2 + font:getWidth(s.label .. " ")
        lg.setColor(0.92, 0.92, 0.96, 1)
        lg.print(s.value, sx2, ty)
        sx2 = sx2 + font:getWidth(s.value)
        lg.setColor(0.22, 0.22, 0.28, 1)
        lg.print("  │  ", sx2, ty)
        sx2 = sx2 + font:getWidth("  │  ")
    end

    -- Right: console message
    if #state.console_messages > 0 then
        local last = state.console_messages[#state.console_messages]
        local age = love.timer.getTime() - last.time
        if age < 4 then
            local alpha = math.max(0, 1 - age / 4)
            lg.setColor(0.35, 0.85, 0.45, alpha)
            local tw = font:getWidth(last.text)
            lg.print(last.text, ww - tw - 12, ty)
        end
    end
end

-- Input handling

function Editor.mousepressed(x, y, button)
    if state.playing then return end

    local handled, action, action_arg = Toolbar.mousepressed(state, x, y, button, state.available_scenes)
    if handled then
        if action == "save" then Editor.saveScene()
        elseif action == "play" then Editor.togglePlay()
        elseif action == "load_scene" then Editor.loadScene(action_arg)
        end
        return
    end

    -- Close scene picker on any click outside
    if Toolbar.isPickerOpen() then
        Toolbar.closePicker()
    end

    if Hierarchy.mousepressed(state, x, y, button) then return end

    if Inspector.mousepressed(state, x, y, button) then
        state.dirty = true
        return
    end

    if state.mode == "paint" then
        if TilemapPainter.mousepressed(state, x, y, button) then return end
    end

    if not Viewport.isInside(state, x, y) then return end

    if button == 3 then
        state.panning = true
        state.pan_start_mx = x
        state.pan_start_my = y
        state.pan_start_cx = state.camera.x
        state.pan_start_cy = state.camera.y
        return
    end

    if button == 1 and state.mode == "select" then
        -- Resize handle takes priority over entity body drag
        if #state.selection == 1 and state.selection_type == "entity" then
            local handle = Viewport.hitTestHandle(state, x, y)
            if handle then
                local ent = state.scene.entities[state.selection[1]]
                if ent then
                    state.resizing = true
                    state.resize_handle = handle
                    state.resize_start = { x = ent.x, y = ent.y, w = ent.w or 32, h = ent.h or 32 }
                end
                return
            end
        end

        local hit = Selection.hitTest(state, x, y)
        if hit then
            local shift = love.keyboard.isDown("lshift", "rshift")
            if shift then
                Selection.toggleSelection(state, hit)
            elseif not Selection.isSelected(state, hit) then
                Selection.select(state, hit)
            end

            state.dragging = true
            local wx, wy = Viewport.screenToWorld(state, x, y)
            state.drag_start_wx = wx
            state.drag_start_wy = wy
            state.drag_offsets = {}
            for _, idx in ipairs(state.selection) do
                local ent = state.scene.entities[idx]
                if ent then
                    state.drag_offsets[idx] = { x = ent.x - wx, y = ent.y - wy }
                end
            end
        else
            local trig_hit = Selection.hitTestTrigger(state, x, y)
            if trig_hit then
                Selection.selectTrigger(state, trig_hit)

                state.dragging = true
                local wx, wy = Viewport.screenToWorld(state, x, y)
                state.drag_start_wx = wx
                state.drag_start_wy = wy
                state.drag_offsets = {}
                local trig = state.scene.triggers[trig_hit]
                if trig then
                    state.drag_offsets[trig_hit] = { x = trig.x - wx, y = trig.y - wy }
                end
            else
                if not love.keyboard.isDown("lshift", "rshift") then
                    Selection.clearSelection(state)
                end
                state.box_selecting = true
                state.box_select = { x1 = x, y1 = y, x2 = x, y2 = y }
            end
        end
        return
    end

    if button == 1 and state.mode == "place" then
        if Editor.handlePlacePaletteClick(x, y) then return end
        if state.place_type then
            Editor.placeEntity(x, y)
        end
        return
    end
end

function Editor.mousereleased(x, y, button)
    if state.playing then return end

    if button == 3 then
        state.panning = false
        return
    end

    if button == 1 then
        if state.resizing then
            local ent = state.scene.entities[state.selection[1]]
            local rs = state.resize_start
            if ent and rs then
                local new_x, new_y, new_w, new_h = ent.x, ent.y, ent.w, ent.h
                local idx = state.selection[1]
                History.push(history, {
                    name = "Resize " .. (ent.id or "entity"),
                    undo = function()
                        local e = state.scene.entities[idx]
                        if e then e.x, e.y, e.w, e.h = rs.x, rs.y, rs.w, rs.h end
                    end,
                    redo = function()
                        local e = state.scene.entities[idx]
                        if e then e.x, e.y, e.w, e.h = new_x, new_y, new_w, new_h end
                    end,
                })
                state.dirty = true
            end
            state.resizing = false
            state.resize_handle = nil
            state.resize_start = nil
            return
        end

        if state.dragging then
            local is_trigger = state.selection_type == "trigger"
            local moved = false
            for _, idx in ipairs(state.selection) do
                local off = state.drag_offsets[idx]
                if off then
                    local obj = is_trigger and state.scene.triggers[idx] or state.scene.entities[idx]
                    if obj and (obj.x ~= state.drag_start_wx + off.x or obj.y ~= state.drag_start_wy + off.y) then
                        moved = true
                    end
                end
            end
            if moved then
                state.dirty = true
                local old_positions = {}
                local new_positions = {}
                for _, idx in ipairs(state.selection) do
                    local obj = is_trigger and state.scene.triggers[idx] or state.scene.entities[idx]
                    local off = state.drag_offsets[idx]
                    if obj and off then
                        new_positions[idx] = { x = obj.x, y = obj.y }
                        old_positions[idx] = { x = state.drag_start_wx + off.x, y = state.drag_start_wy + off.y }
                    end
                end
                local sel_copy = {}
                for i, v in ipairs(state.selection) do sel_copy[i] = v end
                local sel_type = state.selection_type
                History.push(history, {
                    name = "Move " .. (is_trigger and "trigger" or "entities"),
                    undo = function()
                        local list = sel_type == "trigger" and state.scene.triggers or state.scene.entities
                        for _, idx in ipairs(sel_copy) do
                            local obj = list[idx]
                            local p = old_positions[idx]
                            if obj and p then obj.x, obj.y = p.x, p.y end
                        end
                    end,
                    redo = function()
                        local list = sel_type == "trigger" and state.scene.triggers or state.scene.entities
                        for _, idx in ipairs(sel_copy) do
                            local obj = list[idx]
                            local p = new_positions[idx]
                            if obj and p then obj.x, obj.y = p.x, p.y end
                        end
                    end,
                })
            end
            state.dragging = false
            state.drag_offsets = {}
        end

        if state.box_selecting then
            Selection.boxSelect(state, state.box_select.x1, state.box_select.y1,
                state.box_select.x2, state.box_select.y2)
            state.box_selecting = false
        end
    end
end

function Editor.mousemoved(x, y, dx, dy)
    if state.playing then return end

    if state.panning then
        local zoom = state.camera.zoom
        state.camera.x = state.pan_start_cx - (x - state.pan_start_mx) / zoom
        state.camera.y = state.pan_start_cy - (y - state.pan_start_my) / zoom
        return
    end

    if state.resizing and state.resize_start then
        local wx, wy = Viewport.screenToWorld(state, x, y)
        local ent = state.scene.entities[state.selection[1]]
        if ent then
            local rs = state.resize_start
            local orig_right  = rs.x + rs.w
            local orig_bottom = rs.y + rs.h
            local h = state.resize_handle
            local nx, ny, nw, nh = rs.x, rs.y, rs.w, rs.h

            if h == "e" or h == "ne" or h == "se" then nw = math.max(1, wx - rs.x) end
            if h == "w" or h == "nw" or h == "sw" then
                nx = math.min(wx, orig_right - 1)
                nw = math.max(1, orig_right - wx)
            end
            if h == "s" or h == "se" or h == "sw" then nh = math.max(1, wy - rs.y) end
            if h == "n" or h == "ne" or h == "nw" then
                ny = math.min(wy, orig_bottom - 1)
                nh = math.max(1, orig_bottom - wy)
            end

            if state.grid.snap then
                local gs = state.grid.size
                nx = Selection.snapToGrid(nx, gs)
                ny = Selection.snapToGrid(ny, gs)
                nw = math.max(gs, Selection.snapToGrid(nw, gs))
                nh = math.max(gs, Selection.snapToGrid(nh, gs))
            end

            ent.x, ent.y, ent.w, ent.h = nx, ny, nw, nh
        end
        return
    end

    if state.dragging and state.mode == "select" then
        local wx, wy = Viewport.screenToWorld(state, x, y)
        for _, idx in ipairs(state.selection) do
            local off = state.drag_offsets[idx]
            if off then
                local obj = state.selection_type == "trigger"
                    and state.scene.triggers[idx]
                    or state.scene.entities[idx]
                if obj then
                    local nx, ny = wx + off.x, wy + off.y
                    if state.grid.snap then
                        nx = Selection.snapToGrid(nx, state.grid.size)
                        ny = Selection.snapToGrid(ny, state.grid.size)
                    end
                    obj.x, obj.y = nx, ny
                end
            end
        end
        return
    end

    if state.box_selecting then
        state.box_select.x2 = x
        state.box_select.y2 = y
        return
    end

    if state.mode == "paint" then
        TilemapPainter.mousemoved(state, x, y, dx, dy)
    end
end

function Editor.wheelmoved(wx, wy)
    if state.playing then return end

    local mx, my = love.mouse.getPosition()

    if Inspector.wheelmoved(state, mx, my, wx, wy) then return end
    if Hierarchy.wheelmoved(state, mx, my, wx, wy) then return end

    if Viewport.isInside(state, mx, my) then
        local old_zoom = state.camera.zoom
        local factor = wy > 0 and 1.15 or (1 / 1.15)
        state.camera.zoom = Utils.clamp(state.camera.zoom * factor, 0.1, 10)

        local bwx, bwy = Viewport.screenToWorld(state, mx, my)
        state.camera.x = state.camera.x + (bwx - state.camera.x) * (1 - old_zoom / state.camera.zoom) * 0
    end
end

function Editor.keypressed(key)
    if state.playing then
        if key == "escape" then Editor.togglePlay() end
        return
    end

    if Inspector.keypressed(state, key) then return end

    local ctrl = love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui")
    local shift = love.keyboard.isDown("lshift", "rshift")

    if ctrl and key == "s" then
        Editor.saveScene()
    elseif ctrl and shift and key == "z" then
        local ok, name = History.redo(history)
        if ok then console_log("Redo: " .. (name or "")) end
    elseif ctrl and key == "z" then
        local ok, name = History.undo(history)
        if ok then console_log("Undo: " .. (name or "")) end
    elseif ctrl and key == "d" then
        Editor.duplicateSelected()
    elseif key == "delete" or key == "backspace" then
        Editor.deleteSelected()
    elseif key == "f5" then
        Editor.togglePlay()
    elseif key == "g" then
        state.grid.snap = not state.grid.snap
        console_log("Grid snap: " .. (state.grid.snap and "ON" or "OFF"))
    elseif key == "1" then
        state.mode = "select"
    elseif key == "2" then
        state.mode = "place"
    elseif key == "3" then
        state.mode = "paint"
    elseif key == "up" or key == "down" or key == "left" or key == "right" then
        Editor.nudgeSelected(key)
    end
end

function Editor.textinput(text)
    if state.playing then return end
    Inspector.textinput(state, text)
end

function Editor.placeEntity(sx, sy)
    if not state.scene or not state.place_type then return end
    local template = templates[state.place_type]
    if not template then return end

    local wx, wy = Viewport.screenToWorld(state, sx, sy)
    if state.grid.snap then
        wx = Selection.snapToGrid(wx, state.grid.size)
        wy = Selection.snapToGrid(wy, state.grid.size)
    end

    local ent = {
        id = gen_id(state.place_type),
        type = state.place_type,
        x = wx, y = wy,
        w = template.w or 32, h = template.h or 32,
        components = Utils.deep_copy(template.components or {}),
    }

    state.scene.entities[#state.scene.entities + 1] = ent
    state.dirty = true

    local idx = #state.scene.entities
    Selection.select(state, idx)

    History.push(history, {
        name = "Place " .. ent.id,
        undo = function()
            for i, e in ipairs(state.scene.entities) do
                if e == ent then
                    table.remove(state.scene.entities, i)
                    state.selection = {}
                    break
                end
            end
        end,
        redo = function()
            state.scene.entities[#state.scene.entities + 1] = ent
            state.selection = { #state.scene.entities }
        end,
    })

    console_log("Placed " .. ent.id)
end

function Editor.deleteSelected()
    if #state.selection == 0 then return end
    if not state.scene then return end

    if state.selection_type == "trigger" then
        local removed = {}
        local indices = {}
        for i, v in ipairs(state.selection) do indices[i] = v end
        table.sort(indices, function(a, b) return a > b end)

        for _, idx in ipairs(indices) do
            local trig = state.scene.triggers[idx]
            if trig then
                removed[#removed + 1] = { index = idx, trigger = trig }
                table.remove(state.scene.triggers, idx)
            end
        end

        state.selection = {}
        state.selection_type = nil
        state.dirty = true

        History.push(history, {
            name = "Delete " .. #removed .. " trigger(s)",
            undo = function()
                table.sort(removed, function(a, b) return a.index < b.index end)
                for _, r in ipairs(removed) do
                    table.insert(state.scene.triggers, r.index, r.trigger)
                end
            end,
            redo = function()
                table.sort(removed, function(a, b) return a.index > b.index end)
                for _, r in ipairs(removed) do
                    table.remove(state.scene.triggers, r.index)
                end
                state.selection = {}
            end,
        })

        console_log("Deleted " .. #removed .. " trigger(s)")
        return
    end

    if not state.scene.entities then return end

    local removed = {}
    local indices = {}
    for i, v in ipairs(state.selection) do indices[i] = v end
    table.sort(indices, function(a, b) return a > b end)

    for _, idx in ipairs(indices) do
        local ent = state.scene.entities[idx]
        if ent then
            removed[#removed + 1] = { index = idx, entity = ent }
            table.remove(state.scene.entities, idx)
        end
    end

    state.selection = {}
    state.dirty = true

    History.push(history, {
        name = "Delete " .. #removed .. " entities",
        undo = function()
            table.sort(removed, function(a, b) return a.index < b.index end)
            for _, r in ipairs(removed) do
                table.insert(state.scene.entities, r.index, r.entity)
            end
        end,
        redo = function()
            table.sort(removed, function(a, b) return a.index > b.index end)
            for _, r in ipairs(removed) do
                table.remove(state.scene.entities, r.index)
            end
            state.selection = {}
        end,
    })

    console_log("Deleted " .. #removed .. " entities")
end

function Editor.duplicateSelected()
    if #state.selection == 0 then return end
    if not state.scene or not state.scene.entities then return end

    local new_selection = {}
    local new_ents = {}
    for _, idx in ipairs(state.selection) do
        local ent = state.scene.entities[idx]
        if ent then
            local copy = Utils.deep_copy(ent)
            copy.id = gen_id(ent.type or "entity")
            copy.x = copy.x + state.grid.size
            copy.y = copy.y + state.grid.size
            state.scene.entities[#state.scene.entities + 1] = copy
            new_ents[#new_ents + 1] = copy
            new_selection[#new_selection + 1] = #state.scene.entities
        end
    end

    state.selection = new_selection
    state.dirty = true

    History.push(history, {
        name = "Duplicate " .. #new_ents .. " entities",
        undo = function()
            for i = #new_ents, 1, -1 do
                for j, e in ipairs(state.scene.entities) do
                    if e == new_ents[i] then
                        table.remove(state.scene.entities, j)
                        break
                    end
                end
            end
            state.selection = {}
        end,
        redo = function()
            local sel = {}
            for _, e in ipairs(new_ents) do
                state.scene.entities[#state.scene.entities + 1] = e
                sel[#sel + 1] = #state.scene.entities
            end
            state.selection = sel
        end,
    })

    console_log("Duplicated " .. #new_ents .. " entities")
end

function Editor.nudgeSelected(direction)
    if #state.selection == 0 then return end
    local step = state.grid.snap and state.grid.size or 1

    for _, idx in ipairs(state.selection) do
        local obj = state.selection_type == "trigger"
            and state.scene.triggers[idx]
            or state.scene.entities[idx]
        if obj then
            if direction == "left" then obj.x = obj.x - step
            elseif direction == "right" then obj.x = obj.x + step
            elseif direction == "up" then obj.y = obj.y - step
            elseif direction == "down" then obj.y = obj.y + step
            end
        end
    end
    state.dirty = true
end

function Editor.togglePlay()
    state.playing = not state.playing
    if state.playing then
        Editor.saveScene()
        console_log("Play mode started (press Escape to stop)")
    else
        if state.scene_path then
            Editor.loadScene(state.scene_path)
        end
        console_log("Returned to editor")
    end
end

-- Place mode palette click handling
function Editor.handlePlacePaletteClick(sx, sy)
    local vx, vy = Viewport.getRect(state)
    local px = vx + 8
    local py = vy + 8 + 20

    for _, name in ipairs(place_types) do
        if sx >= px and sx < px + 150 and sy >= py and sy < py + 22 then
            state.place_type = name
            return true
        end
        py = py + 22
    end
    return false
end

function Editor.getState()
    return state
end

return Editor
