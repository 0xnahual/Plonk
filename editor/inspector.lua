local Inspector = {}

local lg = love.graphics

local scroll_y = 0
local editing_field = nil
local edit_buffer = ""
local cursor_blink = 0

local C = {
    bg        = {0.06, 0.06, 0.08, 1},
    surface   = {0.10, 0.10, 0.13, 1},
    raised    = {0.07, 0.07, 0.09, 1},
    field_bg  = {0.12, 0.11, 0.15, 1},
    field_act = {0.14, 0.20, 0.30, 1},
    border    = {0.28, 0.26, 0.36, 1},
    accent    = {1.00, 0.84, 0.00, 1},
    accent_bd = {1.00, 0.84, 0.00, 0.5},
    blue      = {0.27, 0.53, 1.00, 1},
    green     = {0.18, 0.84, 0.44, 1},
    text      = {0.93, 0.92, 0.97, 1},
    dim       = {0.50, 0.48, 0.60, 1},
    muted     = {0.30, 0.29, 0.38, 1},
    trigger   = {0.97, 0.78, 0.20, 1},
}

local collapsed = {}

local sprite_cache = {}
local function get_sprite(path)
    if sprite_cache[path] ~= nil then return sprite_cache[path] end
    local ok, img = pcall(love.graphics.newImage, path)
    sprite_cache[path] = ok and img or false
    return sprite_cache[path]
end

local function field_id(path)
    return table.concat(path, ".")
end

local function draw_text_field(x, y, w, h, label, value, fid)
    local is_active = editing_field == fid
    local font = lg.getFont()

    lg.setColor(C.dim)
    lg.print(label, x, y + 1)

    local fx = x + 72
    local fw = w - 76

    lg.setColor(is_active and C.field_act or C.field_bg)
    lg.rectangle("fill", fx, y, fw, h)
    lg.setColor(is_active and C.accent_bd or C.border)
    lg.rectangle("line", fx, y, fw, h)

    lg.setColor(C.text)
    local display = is_active and edit_buffer or tostring(value)
    local max_chars = math.floor(fw / (font:getWidth("W") + 1)) + 1
    if #display > max_chars then display = display:sub(1, max_chars) .. "~" end

    lg.setScissor(fx + 3, y, fw - 6, h)
    lg.print(display, fx + 3, y + 1)
    lg.setScissor()

    if is_active then
        cursor_blink = (cursor_blink + love.timer.getDelta() * 2) % 2
        if cursor_blink < 1 then
            local cw = font:getWidth(edit_buffer)
            lg.setColor(C.accent)
            lg.line(fx + 3 + cw, y + 2, fx + 3 + cw, y + h - 2)
        end
    end

    return fx, y, fw, h
end

local function draw_bool_field(x, y, w, h, label, value, fid)
    local font = lg.getFont()
    local bsize = font:getHeight()

    lg.setColor(C.dim)
    lg.print(label, x, y + 1)

    local bx = x + 72
    lg.setColor(value and {0.08, 0.24, 0.12, 1} or C.field_bg)
    lg.rectangle("fill", bx, y + 1, bsize, bsize)
    lg.setColor(value and C.green or C.border)
    lg.rectangle("line", bx, y + 1, bsize, bsize)

    if value then
        lg.setColor(C.green)
        lg.print("x", bx + 2, y)
    end

    return bx, y + 1, bsize, bsize
end

local function draw_table_recursive(x, y, w, tbl, path, fields_out)
    local row_h = 18
    local sorted_keys = {}
    for k in pairs(tbl) do sorted_keys[#sorted_keys + 1] = k end
    table.sort(sorted_keys, function(a, b) return tostring(a) < tostring(b) end)

    for _, k in ipairs(sorted_keys) do
        local v = tbl[k]
        local new_path = {}
        for _, p in ipairs(path) do new_path[#new_path + 1] = p end
        new_path[#new_path + 1] = tostring(k)
        local fid = field_id(new_path)

        if type(v) == "table" then
            local ckey = fid
            local is_collapsed = collapsed[ckey]
            local arrow = is_collapsed and "+ " or "- "
            lg.setColor(C.blue)
            lg.print(arrow .. tostring(k), x, y + 1)
            fields_out[#fields_out + 1] = { type = "section", x = x, y = y, w = w, h = row_h, key = ckey }
            y = y + row_h
            if not is_collapsed then
                y = draw_table_recursive(x + 10, y, w - 10, v, new_path, fields_out)
            end
        elseif type(v) == "boolean" then
            local fx, fy, fw, fh = draw_bool_field(x, y, w, row_h, tostring(k), v, fid)
            fields_out[#fields_out + 1] = { type = "bool", x = fx, y = fy, w = fw, h = fh, fid = fid, tbl = tbl, key = k }
            y = y + row_h
        else
            local fx, fy, fw, fh = draw_text_field(x, y, w, row_h, tostring(k), v, fid)
            fields_out[#fields_out + 1] = { type = "field", x = fx, y = fy, w = fw, h = fh, fid = fid, tbl = tbl, key = k, vtype = type(v) }
            y = y + row_h
        end
    end

    return y
end

local draw_fields = {}

local function section_label(px, cy, pw, label, col)
    col = col or C.blue
    local font = lg.getFont()
    lg.setColor(C.surface)
    lg.rectangle("fill", px, cy, pw, 16)
    lg.setColor(col)
    lg.rectangle("fill", px, cy, 2, 16)
    lg.setColor(col)
    lg.print(label, px + 6, cy + (16 - font:getHeight()) * 0.5)
    return cy + 18
end

function Inspector.draw(state)
    local ww, wh = lg.getDimensions()
    local pw = state.panels.inspector_w
    local px = ww - pw
    local py = state.panels.toolbar_h
    local ph = wh - py - state.panels.status_h

    lg.setScissor(px, py, pw, ph)

    lg.setColor(C.bg)
    lg.rectangle("fill", px, py, pw, ph)
    lg.setColor(C.border)
    lg.line(px, py, px, py + ph)

    draw_fields = {}
    local cy = py + 4 - scroll_y
    local inner_x = px + 8
    local inner_w = pw - 16
    local font = lg.getFont()

    if #state.selection == 0 then
        lg.setColor(C.muted)
        lg.print("// no selection", inner_x, cy + 6)
        lg.setScissor()
        return
    end

    if #state.selection > 1 then
        lg.setColor(C.dim)
        lg.print(#state.selection .. " selected", inner_x, cy + 4)
        lg.setScissor()
        return
    end

    local idx = state.selection[1]

    -- TRIGGER
    if state.selection_type == "trigger" then
        local trig = state.scene and state.scene.triggers and state.scene.triggers[idx]
        if not trig then
            lg.setColor(C.muted); lg.print("// invalid", inner_x, cy + 4); lg.setScissor(); return
        end

        lg.setColor({0.16, 0.12, 0.04, 1})
        lg.rectangle("fill", px, cy, pw, 22)
        lg.setColor(C.trigger)
        lg.rectangle("fill", px, cy, 2, 22)
        lg.setColor(C.trigger)
        lg.print("TRIGGER: " .. (trig.id or "?"), inner_x + 4, cy + (22 - font:getHeight()) * 0.5)
        cy = cy + 26

        local fields = { id = trig.id, action = trig.action, x = trig.x, y = trig.y, w = trig.w, h = trig.h }
        if trig.target then fields.target = trig.target end
        cy = draw_table_recursive(inner_x, cy, inner_w, fields, { "trigger" }, draw_fields)
        lg.setScissor()
        return
    end

    -- ENTITY
    local ent = state.scene and state.scene.entities and state.scene.entities[idx]
    if not ent then
        lg.setColor(C.muted); lg.print("// invalid", inner_x, cy + 4); lg.setScissor(); return
    end

    -- Header
    lg.setColor(C.surface)
    lg.rectangle("fill", px, cy, pw, 22)
    lg.setColor(C.accent)
    lg.rectangle("fill", px, cy, 2, 22)
    lg.setColor(C.accent)
    lg.print(ent.id or "?", inner_x + 4, cy + (22 - font:getHeight()) * 0.5)
    if ent.type then
        lg.setColor(C.dim)
        local tl = "[" .. ent.type .. "]"
        lg.print(tl, px + pw - font:getWidth(tl) - 6, cy + (22 - font:getHeight()) * 0.5)
    end
    cy = cy + 26

    -- Sprite preview
    if ent.components and ent.components.sprite and ent.components.sprite.image then
        local img = get_sprite(ent.components.sprite.image)
        if img then
            local iw, ih = img:getDimensions()
            local max_w, max_h = inner_w - 4, 64
            local scale = math.min(max_w / iw, max_h / ih)
            -- snap to integer scale for pixel art
            local int_scale = math.max(1, math.floor(scale))
            local dw = iw * int_scale
            local dh = ih * int_scale
            local draw_x = inner_x + math.floor((inner_w - dw) / 2)

            lg.setColor(C.raised)
            lg.rectangle("fill", inner_x, cy, inner_w, dh + 6)
            lg.setColor(C.border)
            lg.rectangle("line", inner_x, cy, inner_w, dh + 6)
            lg.setColor(1, 1, 1, 1)
            lg.draw(img, draw_x, cy + 3, 0, int_scale, int_scale)
            cy = cy + dh + 10
        end
    end

    cy = section_label(px, cy, pw, "TRANSFORM", C.accent)
    local base = { x = ent.x, y = ent.y, w = ent.w, h = ent.h }
    cy = draw_table_recursive(inner_x, cy, inner_w, base, { "base" }, draw_fields)

    cy = cy + 2
    cy = section_label(px, cy, pw, "IDENTITY", C.dim)
    cy = draw_table_recursive(inner_x, cy, inner_w, { id = ent.id, type = ent.type }, { "identity" }, draw_fields)

    if ent.components then
        cy = cy + 2
        cy = section_label(px, cy, pw, "COMPONENTS", C.blue)
        cy = draw_table_recursive(inner_x, cy, inner_w, ent.components, { "components" }, draw_fields)
    end

    lg.setScissor()
end

function Inspector.mousepressed(state, sx, sy, button)
    if button ~= 1 then return false end
    local ww = lg.getWidth()
    if sx < ww - state.panels.inspector_w then return false end

    for _, f in ipairs(draw_fields) do
        if sx >= f.x and sx <= f.x + f.w and sy >= f.y and sy <= f.y + f.h then
            if f.type == "section" then
                collapsed[f.key] = not collapsed[f.key]; return true
            elseif f.type == "bool" then
                f.tbl[f.key] = not f.tbl[f.key]; state.dirty = true; return true
            elseif f.type == "field" then
                editing_field = f.fid
                edit_buffer = tostring(f.tbl[f.key])
                cursor_blink = 0; return true
            end
        end
    end
    editing_field = nil
    return true
end

function Inspector.textinput(state, text)
    if not editing_field then return false end
    edit_buffer = edit_buffer .. text
    return true
end

function Inspector.keypressed(state, key)
    if not editing_field then return false end
    if key == "backspace" then
        edit_buffer = edit_buffer:sub(1, -2); return true
    elseif key == "return" or key == "escape" then
        if key == "return" then Inspector.commitEdit(state) end
        editing_field = nil; edit_buffer = ""; return true
    end
    return false
end

function Inspector.commitEdit(state)
    if not editing_field then return end
    for _, f in ipairs(draw_fields) do
        if f.fid == editing_field and f.type == "field" then
            if f.vtype == "number" then
                local n = tonumber(edit_buffer)
                if n then f.tbl[f.key] = n; state.dirty = true end
            elseif f.vtype == "string" then
                f.tbl[f.key] = edit_buffer; state.dirty = true
            end
            break
        end
    end
end

function Inspector.wheelmoved(state, sx, sy, wx, wy)
    if sx < love.graphics.getWidth() - state.panels.inspector_w then return false end
    scroll_y = math.max(0, scroll_y - wy * 20)
    return true
end

function Inspector.isEditing() return editing_field ~= nil end

function Inspector.resetScroll()
    scroll_y = 0; editing_field = nil
end

return Inspector
