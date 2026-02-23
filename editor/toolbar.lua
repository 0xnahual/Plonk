local Toolbar = {}

local lg = love.graphics

-- Pixel art palette
local C = {
    bg        = {0.06, 0.06, 0.08, 1},
    surface   = {0.11, 0.11, 0.14, 1},
    raised    = {0.16, 0.15, 0.20, 1},
    hover     = {0.22, 0.21, 0.28, 1},
    border    = {0.28, 0.26, 0.36, 1},
    accent    = {1.00, 0.84, 0.00, 1},   -- gold
    accent_bg = {1.00, 0.84, 0.00, 0.14},
    accent_bd = {1.00, 0.84, 0.00, 0.6},
    green     = {0.18, 0.84, 0.44, 1},
    green_bg  = {0.08, 0.28, 0.16, 1},
    red       = {1.00, 0.27, 0.27, 1},
    red_bg    = {0.32, 0.08, 0.08, 1},
    text      = {0.93, 0.92, 0.97, 1},
    dim       = {0.50, 0.48, 0.60, 1},
}

local buttons = {}
local picker_open = false

function Toolbar.draw(state, available_scenes)
    local ww = lg.getWidth()
    local th = state.panels.toolbar_h
    buttons = {}
    local mx, my = love.mouse.getPosition()
    local font = lg.getFont()

    -- Background
    lg.setColor(C.bg)
    lg.rectangle("fill", 0, 0, ww, th)
    lg.setColor(C.border)
    lg.line(0, th, ww, th)

    local by = 7
    local bh = th - 14

    -- Mode buttons
    local bx = state.panels.hierarchy_w + 10
    local modes = {
        { id = "select", label = "[ SELECT ]" },
        { id = "place",  label = "[ PLACE ]"  },
        { id = "paint",  label = "[ PAINT ]"  },
    }

    for _, m in ipairs(modes) do
        local bw = font:getWidth(m.label) + 14
        local active  = state.mode == m.id
        local hovered = mx >= bx and mx < bx + bw and my >= by and my < by + bh

        if active then
            lg.setColor(C.accent_bg)
            lg.rectangle("fill", bx, by, bw, bh)
            lg.setColor(C.accent)
            lg.rectangle("line", bx, by, bw, bh)
        elseif hovered then
            lg.setColor(C.hover)
            lg.rectangle("fill", bx, by, bw, bh)
            lg.setColor(C.border)
            lg.rectangle("line", bx, by, bw, bh)
        else
            lg.setColor(C.raised)
            lg.rectangle("fill", bx, by, bw, bh)
            lg.setColor(C.border)
            lg.rectangle("line", bx, by, bw, bh)
        end

        lg.setColor(active and C.accent or (hovered and C.text or C.dim))
        local tw = font:getWidth(m.label)
        lg.print(m.label, bx + (bw - tw) * 0.5, by + (bh - font:getHeight()) * 0.5)

        buttons[#buttons + 1] = { x = bx, y = by, w = bw, h = bh, id = "mode_" .. m.id }
        bx = bx + bw + 4
    end

    -- Separator
    bx = bx + 4
    lg.setColor(C.border)
    lg.line(bx, by + 2, bx, by + bh - 2)
    bx = bx + 8

    -- Scene picker
    local scene_label = "▼ " .. (state.scene_name or "none")
    local scene_bw = math.max(font:getWidth(scene_label) + 16, 100)
    local scene_hover = mx >= bx and mx < bx + scene_bw and my >= by and my < by + bh

    if picker_open then
        lg.setColor(C.accent_bg)
        lg.rectangle("fill", bx, by, scene_bw, bh)
        lg.setColor(C.accent)
        lg.rectangle("line", bx, by, scene_bw, bh)
        lg.setColor(C.accent)
    elseif scene_hover then
        lg.setColor(C.hover)
        lg.rectangle("fill", bx, by, scene_bw, bh)
        lg.setColor(C.border)
        lg.rectangle("line", bx, by, scene_bw, bh)
        lg.setColor(C.text)
    else
        lg.setColor(C.raised)
        lg.rectangle("fill", bx, by, scene_bw, bh)
        lg.setColor(C.border)
        lg.rectangle("line", bx, by, scene_bw, bh)
        lg.setColor(C.dim)
    end
    local slw = font:getWidth(scene_label)
    lg.print(scene_label, bx + (scene_bw - slw) * 0.5, by + (bh - font:getHeight()) * 0.5)
    buttons[#buttons + 1] = { x = bx, y = by, w = scene_bw, h = bh, id = "scene_picker" }

    -- Right side
    local right_x = ww - 8

    -- Play / Stop
    local pbw = 72
    right_x = right_x - pbw
    local play_hover = mx >= right_x and mx < right_x + pbw and my >= by and my < by + bh
    local pbg = state.playing and C.red_bg or C.green_bg
    local ptc = state.playing and C.red    or C.green
    local play_label = state.playing and "■ STOP" or "▶ PLAY"

    lg.setColor(pbg)
    lg.rectangle("fill", right_x, by, pbw, bh)
    lg.setColor(ptc)
    lg.rectangle("line", right_x, by, pbw, bh)
    lg.setColor(ptc)
    local ptw = font:getWidth(play_label)
    lg.print(play_label, right_x + (pbw - ptw) * 0.5, by + (bh - font:getHeight()) * 0.5)
    buttons[#buttons + 1] = { x = right_x, y = by, w = pbw, h = bh, id = "play" }

    -- Save
    right_x = right_x - 60 - 4
    local sbw = 60
    if state.dirty then
        lg.setColor(C.accent_bg)
        lg.rectangle("fill", right_x, by, sbw, bh)
        lg.setColor(C.accent)
        lg.rectangle("line", right_x, by, sbw, bh)
        lg.setColor(C.accent)
    else
        local sh = mx >= right_x and mx < right_x + sbw and my >= by and my < by + bh
        lg.setColor(sh and C.hover or C.raised)
        lg.rectangle("fill", right_x, by, sbw, bh)
        lg.setColor(C.border)
        lg.rectangle("line", right_x, by, sbw, bh)
        lg.setColor(sh and C.text or C.dim)
    end
    local save_label = state.dirty and "SAVE *" or "SAVE"
    local stw = font:getWidth(save_label)
    lg.print(save_label, right_x + (sbw - stw) * 0.5, by + (bh - font:getHeight()) * 0.5)
    buttons[#buttons + 1] = { x = right_x, y = by, w = sbw, h = bh, id = "save" }

    -- Grid
    right_x = right_x - 72 - 4
    local gbw = 72
    local grid_on = state.grid.snap
    local gh = mx >= right_x and mx < right_x + gbw and my >= by and my < by + bh
    lg.setColor(grid_on and {0.08, 0.22, 0.10, 1} or (gh and C.hover or C.raised))
    lg.rectangle("fill", right_x, by, gbw, bh)
    lg.setColor(grid_on and C.green or (gh and C.text or C.border))
    lg.rectangle("line", right_x, by, gbw, bh)
    lg.setColor(grid_on and C.green or (gh and C.text or C.dim))
    local grid_label = grid_on and "GRID: ON" or "GRID: OFF"
    local gtw = font:getWidth(grid_label)
    lg.print(grid_label, right_x + (gbw - gtw) * 0.5, by + (bh - font:getHeight()) * 0.5)
    buttons[#buttons + 1] = { x = right_x, y = by, w = gbw, h = bh, id = "grid" }
end

function Toolbar.drawScenePicker(state, available_scenes)
    if not picker_open then return end

    local picker_btn = nil
    for _, b in ipairs(buttons) do
        if b.id == "scene_picker" then picker_btn = b; break end
    end
    if not picker_btn then return end

    local scenes = available_scenes or {}
    local font = love.graphics.getFont()
    local row_h = font:getHeight() + 10
    local pw = math.max(picker_btn.w, 160)
    local ph = #scenes * row_h + 4
    local px = picker_btn.x
    local py = state.panels.toolbar_h

    local mx, my = love.mouse.getPosition()

    lg.setColor(0.08, 0.08, 0.10, 1)
    lg.rectangle("fill", px, py, pw, ph)
    lg.setColor(C.border)
    lg.rectangle("line", px, py, pw, ph)

    local iy = py + 2
    for _, path in ipairs(scenes) do
        local name = path:match("([^/]+)%.lua$") or path
        local hovered = mx >= px and mx < px + pw and my >= iy and my < iy + row_h
        local active  = state.scene_path == path

        if active then
            lg.setColor(C.accent_bg)
            lg.rectangle("fill", px + 1, iy, pw - 2, row_h)
            lg.setColor(C.accent)
        elseif hovered then
            lg.setColor(C.hover)
            lg.rectangle("fill", px + 1, iy, pw - 2, row_h)
            lg.setColor(C.text)
        else
            lg.setColor(C.dim)
        end

        lg.print("> " .. name, px + 8, iy + (row_h - font:getHeight()) * 0.5)
        iy = iy + row_h
    end
end

function Toolbar.isPickerOpen() return picker_open end
function Toolbar.closePicker()  picker_open = false  end

function Toolbar.mousepressed(state, sx, sy, button, available_scenes)
    if button ~= 1 then return false end

    if picker_open then
        local picker_btn = nil
        for _, b in ipairs(buttons) do
            if b.id == "scene_picker" then picker_btn = b; break end
        end
        if picker_btn then
            local scenes = available_scenes or {}
            local font = love.graphics.getFont()
            local row_h = font:getHeight() + 10
            local pw = math.max(picker_btn.w, 160)
            local px = picker_btn.x
            local py = state.panels.toolbar_h
            local ph = #scenes * row_h + 4

            if sx >= px and sx < px + pw and sy >= py and sy < py + ph then
                local iy = py + 2
                for _, path in ipairs(scenes) do
                    if sy >= iy and sy < iy + row_h then
                        picker_open = false
                        return true, "load_scene", path
                    end
                    iy = iy + row_h
                end
                picker_open = false
                return true
            end
        end
        picker_open = false
    end

    if sy >= state.panels.toolbar_h then return false end

    for _, btn in ipairs(buttons) do
        if sx >= btn.x and sx < btn.x + btn.w and sy >= btn.y and sy < btn.y + btn.h then
            if     btn.id == "mode_select" then state.mode = "select"
            elseif btn.id == "mode_place"  then state.mode = "place"
            elseif btn.id == "mode_paint"  then state.mode = "paint"
            elseif btn.id == "save"         then return true, "save"
            elseif btn.id == "play"         then return true, "play"
            elseif btn.id == "grid"         then state.grid.snap = not state.grid.snap
            elseif btn.id == "scene_picker" then picker_open = not picker_open
            end
            return true
        end
    end
    return false
end

return Toolbar
