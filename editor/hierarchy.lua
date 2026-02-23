local Hierarchy = {}

local lg = love.graphics
local Selection = require("editor.selection")

local scroll_y = 0

local C = {
    bg       = {0.06, 0.06, 0.08, 1},
    surface  = {0.10, 0.10, 0.13, 1},
    raised   = {0.16, 0.15, 0.20, 1},
    hover    = {0.20, 0.19, 0.26, 1},
    selected = {0.16, 0.26, 0.44, 1},
    border   = {0.28, 0.26, 0.36, 1},
    accent   = {1.00, 0.84, 0.00, 1},
    text     = {0.93, 0.92, 0.97, 1},
    dim      = {0.50, 0.48, 0.60, 1},
    trigger  = {0.97, 0.78, 0.20, 1},
}

local type_dot = {
    player   = {0.20, 0.85, 0.30},
    slime    = {0.90, 0.24, 0.24},
    coin     = {1.00, 0.85, 0.00},
    chest    = {0.85, 0.60, 0.20},
    platform = {0.50, 0.50, 0.65},
    bat      = {0.65, 0.20, 0.88},
}

local ROW_H = 20
local items = {}

local function section_header(px, cy, pw, label, col)
    col = col or C.accent
    lg.setColor(C.surface)
    lg.rectangle("fill", px, cy, pw, 18)
    lg.setColor(col)
    lg.rectangle("fill", px, cy, 2, 18)
    lg.setColor(col)
    local font = lg.getFont()
    lg.print(label, px + 7, cy + (18 - font:getHeight()) * 0.5)
    -- bottom rule
    lg.setColor(C.border)
    lg.line(px, cy + 18, px + pw, cy + 18)
    return cy + 18
end

function Hierarchy.draw(state)
    local px = 0
    local py = state.panels.toolbar_h
    local pw = state.panels.hierarchy_w
    local ph = lg.getHeight() - py - state.panels.status_h

    lg.setScissor(px, py, pw, ph)

    lg.setColor(C.bg)
    lg.rectangle("fill", px, py, pw, ph)
    lg.setColor(C.border)
    lg.line(pw, py, pw, py + ph)

    items = {}
    local cy = py + 2 - scroll_y
    local mx, my = love.mouse.getPosition()
    local font = lg.getFont()

    cy = section_header(px, cy, pw, "ENTITIES")
    cy = cy + 2

    if state.scene and state.scene.entities then
        for i, ent in ipairs(state.scene.entities) do
            local hovered  = mx >= px and mx < px + pw and my >= cy and my < cy + ROW_H and my >= py
            local selected = Selection.isSelected(state, i) and state.selection_type == "entity"

            if selected then
                lg.setColor(C.selected)
                lg.rectangle("fill", px, cy, pw, ROW_H)
                lg.setColor(C.accent)
                lg.rectangle("fill", px, cy, 2, ROW_H)
            elseif hovered then
                lg.setColor(C.hover)
                lg.rectangle("fill", px, cy, pw, ROW_H)
            end

            -- Type dot (1×3 pixel block style)
            local dot = type_dot[ent.type]
            if dot then
                lg.setColor(dot[1], dot[2], dot[3], 1)
                lg.rectangle("fill", px + 8, cy + ROW_H * 0.5 - 3, 3, 6)
            else
                lg.setColor(C.border)
                lg.rectangle("line", px + 8, cy + ROW_H * 0.5 - 2, 3, 5)
            end

            lg.setColor(selected and C.text or (hovered and C.text or C.dim))
            lg.print(ent.id or ent.type or "?", px + 16, cy + (ROW_H - font:getHeight()) * 0.5)

            items[#items + 1] = { type = "entity", index = i, y = cy, h = ROW_H }
            cy = cy + ROW_H
        end
    end

    cy = cy + 4
    cy = section_header(px, cy, pw, "TRIGGERS", C.trigger)
    cy = cy + 2

    if state.scene and state.scene.triggers then
        for i, trig in ipairs(state.scene.triggers) do
            local hovered  = mx >= px and mx < px + pw and my >= cy and my < cy + ROW_H and my >= py
            local selected = Selection.isTriggerSelected(state, i)

            if selected then
                lg.setColor({0.28, 0.20, 0.06, 1})
                lg.rectangle("fill", px, cy, pw, ROW_H)
                lg.setColor(C.trigger)
                lg.rectangle("fill", px, cy, 2, ROW_H)
            elseif hovered then
                lg.setColor(C.hover)
                lg.rectangle("fill", px, cy, pw, ROW_H)
            end

            lg.setColor(selected and C.trigger or (hovered and C.text or {C.trigger[1]*0.6, C.trigger[2]*0.6, C.trigger[3]*0.6, 1}))
            lg.print("> " .. (trig.id or "trigger_" .. i), px + 8, cy + (ROW_H - font:getHeight()) * 0.5)

            items[#items + 1] = { type = "trigger", index = i, y = cy, h = ROW_H }
            cy = cy + ROW_H
        end
    end

    lg.setScissor()
end

function Hierarchy.mousepressed(state, sx, sy, button)
    if button ~= 1 then return false end
    local pw = state.panels.hierarchy_w
    if sx >= pw then return false end
    if sy < state.panels.toolbar_h then return false end

    for _, item in ipairs(items) do
        if sy >= item.y and sy < item.y + item.h then
            if item.type == "entity" then
                if love.keyboard.isDown("lshift", "rshift") then
                    Selection.toggleSelection(state, item.index)
                else
                    Selection.select(state, item.index)
                end
                return true
            elseif item.type == "trigger" then
                Selection.selectTrigger(state, item.index)
                return true
            end
        end
    end

    Selection.clearSelection(state)
    return true
end

function Hierarchy.wheelmoved(state, sx, sy, wx, wy)
    if sx >= state.panels.hierarchy_w then return false end
    scroll_y = math.max(0, scroll_y - wy * 20)
    return true
end

return Hierarchy
