local Viewport = {}

local lg = love.graphics

local GRID_DOT   = {0.28, 0.28, 0.32, 0.5}
local GRID_LINE  = {0.22, 0.22, 0.26, 0.4}
local ORIGIN_COL = {0.40, 0.40, 0.50, 0.3}
local ENT_DEFAULT = {0.25, 0.55, 0.95, 0.85}
local TRIG_FILL  = {0.97, 0.78, 0.20, 0.12}
local TRIG_BORDER= {0.97, 0.78, 0.20, 0.55}
local HANDLE_SIZE = 8

local cached_sprites = {}

local function get_sprite(path)
    if cached_sprites[path] ~= nil then return cached_sprites[path] end
    local ok, img = pcall(love.graphics.newImage, path)
    cached_sprites[path] = ok and img or false
    return cached_sprites[path]
end

function Viewport.screenToWorld(state, sx, sy)
    local cam = state.camera
    local vx = state.panels.hierarchy_w
    local vy = state.panels.toolbar_h
    local vw = lg.getWidth() - vx - state.panels.inspector_w
    local vh = lg.getHeight() - vy - state.panels.status_h
    return (sx - vx - vw * 0.5) / cam.zoom + cam.x,
           (sy - vy - vh * 0.5) / cam.zoom + cam.y
end

function Viewport.worldToScreen(state, wx, wy)
    local cam = state.camera
    local vx = state.panels.hierarchy_w
    local vy = state.panels.toolbar_h
    local vw = lg.getWidth() - vx - state.panels.inspector_w
    local vh = lg.getHeight() - vy - state.panels.status_h
    return (wx - cam.x) * cam.zoom + vx + vw * 0.5,
           (wy - cam.y) * cam.zoom + vy + vh * 0.5
end

function Viewport.getRect(state)
    local vx = state.panels.hierarchy_w
    local vy = state.panels.toolbar_h
    local vw = lg.getWidth() - vx - state.panels.inspector_w
    local vh = lg.getHeight() - vy - state.panels.status_h
    return vx, vy, vw, vh
end

function Viewport.isInside(state, sx, sy)
    local vx, vy, vw, vh = Viewport.getRect(state)
    return sx >= vx and sx < vx + vw and sy >= vy and sy < vy + vh
end

-- Returns handle name ("nw","n","ne","e","se","s","sw","w") or nil
local function get_handle_positions(state, ent)
    local sx, sy = Viewport.worldToScreen(state, ent.x, ent.y)
    local zoom = state.camera.zoom
    local sw = (ent.w or 32) * zoom
    local sh = (ent.h or 32) * zoom
    return {
        nw = {sx,        sy,        "nw"},
        n  = {sx + sw/2, sy,        "n" },
        ne = {sx + sw,   sy,        "ne"},
        e  = {sx + sw,   sy + sh/2, "e" },
        se = {sx + sw,   sy + sh,   "se"},
        s  = {sx + sw/2, sy + sh,   "s" },
        sw = {sx,        sy + sh,   "sw"},
        w  = {sx,        sy + sh/2, "w" },
    }
end

function Viewport.hitTestHandle(state, sx, sy)
    if #state.selection ~= 1 or state.selection_type ~= "entity" then return nil end
    local ent = state.scene and state.scene.entities and state.scene.entities[state.selection[1]]
    if not ent then return nil end
    local handles = get_handle_positions(state, ent)
    local hs = HANDLE_SIZE / 2 + 2
    for name, pos in pairs(handles) do
        if sx >= pos[1] - hs and sx <= pos[1] + hs and sy >= pos[2] - hs and sy <= pos[2] + hs then
            return name
        end
    end
    return nil
end

local function draw_grid(state)
    local cam = state.camera
    local vx, vy, vw, vh = Viewport.getRect(state)
    local grid = state.grid.size
    local left = cam.x - vw * 0.5 / cam.zoom
    local top  = cam.y - vh * 0.5 / cam.zoom
    local right  = left + vw / cam.zoom
    local bottom = top  + vh / cam.zoom
    local gx0 = math.floor(left / grid) * grid
    local gy0 = math.floor(top  / grid) * grid

    if cam.zoom >= 0.5 then
        lg.setColor(GRID_DOT)
        for x = gx0, right, grid do
            for y = gy0, bottom, grid do
                local sx, sy = Viewport.worldToScreen(state, x, y)
                lg.rectangle("fill", sx - 1, sy - 1, 2, 2)
            end
        end
    else
        local major = grid * 4
        gx0 = math.floor(left / major) * major
        gy0 = math.floor(top  / major) * major
        lg.setColor(GRID_LINE)
        for x = gx0, right, major do
            local sx = Viewport.worldToScreen(state, x, 0)
            lg.line(sx, vy, sx, vy + vh)
        end
        for y = gy0, bottom, major do
            local _, sy = Viewport.worldToScreen(state, 0, y)
            lg.line(vx, sy, vx + vw, sy)
        end
    end

    local ox, oy = Viewport.worldToScreen(state, 0, 0)
    lg.setColor(ORIGIN_COL)
    if ox >= vx and ox <= vx + vw then lg.line(ox, vy, ox, vy + vh) end
    if oy >= vy and oy <= vy + vh then lg.line(vx, oy, vx + vw, oy) end
end

local function draw_camera_preview(state)
    -- Show what 1280×720 at zoom=1 looks like in world space
    local game_w, game_h = 1280, 720
    local cx, cy = state.camera.x, state.camera.y
    local x1, y1 = Viewport.worldToScreen(state, cx - game_w * 0.5, cy - game_h * 0.5)
    local x2, y2 = Viewport.worldToScreen(state, cx + game_w * 0.5, cy + game_h * 0.5)
    local rw, rh = x2 - x1, y2 - y1

    lg.setColor(0.35, 0.55, 0.95, 0.06)
    lg.rectangle("fill", x1, y1, rw, rh)
    lg.setColor(0.35, 0.55, 0.95, 0.35)
    lg.rectangle("line", x1, y1, rw, rh)

    local font = lg.getFont()
    lg.setColor(0.35, 0.55, 0.95, 0.5)
    lg.print("1280×720", x1 + 5, y1 + 3)
end

local type_colors = {
    player   = {0.20, 0.85, 0.30, 0.85},
    slime    = {0.85, 0.25, 0.25, 0.85},
    coin     = {1.00, 0.85, 0.00, 0.85},
    chest    = {0.85, 0.60, 0.20, 0.85},
    platform = {0.50, 0.50, 0.65, 0.85},
    bat      = {0.65, 0.20, 0.88, 0.85},
}

local function draw_entities(state)
    if not state.scene or not state.scene.entities then return end
    local zoom = state.camera.zoom
    local font = lg.getFont()
    local single_selected = #state.selection == 1 and state.selection_type == "entity"

    for i, ent in ipairs(state.scene.entities) do
        local sx, sy = Viewport.worldToScreen(state, ent.x, ent.y)
        local sw = (ent.w or 32) * zoom
        local sh = (ent.h or 32) * zoom

        local sprite_img = nil
        if ent.components and ent.components.sprite and ent.components.sprite.image then
            sprite_img = get_sprite(ent.components.sprite.image)
        end

        if sprite_img then
            lg.setColor(1, 1, 1, 1)
            local iw, ih = sprite_img:getDimensions()
            lg.draw(sprite_img, math.floor(sx), math.floor(sy), 0, sw / iw, sh / ih)
        else
            local color = type_colors[ent.type] or ENT_DEFAULT
            lg.setColor(color)
            lg.rectangle("fill", sx, sy, sw, sh, 2, 2)
            lg.setColor(color[1], color[2], color[3], 0.4)
            lg.rectangle("line", sx, sy, sw, sh, 2, 2)
        end

        if zoom >= 0.8 then
            lg.setColor(1, 1, 1, 0.6)
            local label = ent.id or ent.type or ("entity_" .. i)
            local tw = font:getWidth(label)
            lg.print(label, sx + (sw - tw) * 0.5, sy - 15)
        end

        local selected = false
        for _, sel in ipairs(state.selection) do
            if sel == i then selected = true; break end
        end

        if selected and state.selection_type == "entity" then
            lg.setColor(1.00, 0.84, 0.00, 0.9)
            lg.setLineWidth(1)
            lg.rectangle("line", sx - 2, sy - 2, sw + 4, sh + 4)
            -- dashed feel: corner dots
            lg.rectangle("fill", sx - 2, sy - 2, 3, 3)
            lg.rectangle("fill", sx + sw + 1, sy - 2, 3, 3)
            lg.rectangle("fill", sx - 2, sy + sh + 1, 3, 3)
            lg.rectangle("fill", sx + sw + 1, sy + sh + 1, 3, 3)

            -- Resize handles (only for single selection)
            if single_selected then
                local handles = get_handle_positions(state, ent)
                for _, pos in pairs(handles) do
                    local hx, hy = pos[1], pos[2]
                    local hs = HANDLE_SIZE / 2
                    lg.setColor(0.06, 0.06, 0.08, 1)
                    lg.rectangle("fill", hx - hs, hy - hs, HANDLE_SIZE, HANDLE_SIZE)
                    lg.setColor(1.00, 0.84, 0.00, 1)
                    lg.rectangle("line", hx - hs, hy - hs, HANDLE_SIZE, HANDLE_SIZE)
                end
            end
        end
    end
end

local function draw_triggers(state)
    if not state.scene or not state.scene.triggers then return end
    local zoom = state.camera.zoom
    local font = lg.getFont()

    for i, trig in ipairs(state.scene.triggers) do
        local sx, sy = Viewport.worldToScreen(state, trig.x, trig.y)
        local sw = trig.w * zoom
        local sh = trig.h * zoom

        lg.setColor(TRIG_FILL)
        lg.rectangle("fill", sx, sy, sw, sh)
        lg.setColor(TRIG_BORDER)
        lg.rectangle("line", sx, sy, sw, sh)

        if zoom >= 0.5 then
            lg.setColor(0.97, 0.78, 0.20, 0.75)
            lg.print(trig.id or trig.action or "trigger", sx + 5, sy + 3)
        end

        local selected = state.selection_type == "trigger"
        if selected then
            for _, sel in ipairs(state.selection) do
                if sel == i then
                    lg.setColor(0.97, 0.78, 0.20, 0.9)
                    lg.setLineWidth(1)
                    lg.rectangle("line", sx - 2, sy - 2, sw + 4, sh + 4)
                    -- corner dots
                    lg.rectangle("fill", sx - 2, sy - 2, 3, 3)
                    lg.rectangle("fill", sx + sw + 1, sy - 2, 3, 3)
                    lg.rectangle("fill", sx - 2, sy + sh + 1, 3, 3)
                    lg.rectangle("fill", sx + sw + 1, sy + sh + 1, 3, 3)
                    break
                end
            end
        end
    end
end

function Viewport.drawBackground(state)
    local vx, vy, vw, vh = Viewport.getRect(state)
    lg.setScissor(vx, vy, vw, vh)
    lg.setColor(0.10, 0.10, 0.12, 1)
    lg.rectangle("fill", vx, vy, vw, vh)
    if state.grid.visible then draw_grid(state) end
    draw_camera_preview(state)
end

function Viewport.drawForeground(state)
    draw_triggers(state)
    draw_entities(state)

    if state.box_selecting then
        local bs = state.box_select
        local x = math.min(bs.x1, bs.x2)
        local y = math.min(bs.y1, bs.y2)
        local w = math.abs(bs.x2 - bs.x1)
        local h = math.abs(bs.y2 - bs.y1)
        lg.setColor(0.35, 0.60, 1, 0.10)
        lg.rectangle("fill", x, y, w, h)
        lg.setColor(0.35, 0.60, 1, 0.50)
        lg.rectangle("line", x, y, w, h)
    end
end

function Viewport.endDraw()
    lg.setScissor()
end

function Viewport.invalidateSprite(path)
    cached_sprites[path] = nil
end

function Viewport.clearSpriteCache()
    cached_sprites = {}
end

return Viewport
