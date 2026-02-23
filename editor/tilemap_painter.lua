local TilemapPainter = {}

local lg = love.graphics
local Viewport = require("editor.viewport")

local TILE_COLORS = {
    [0] = { 0, 0, 0, 0 },
    [1] = { 0.4, 0.35, 0.25, 0.8 },
    [2] = { 0.3, 0.5, 0.3, 0.8 },
    [3] = { 0.5, 0.5, 0.55, 0.8 },
    [4] = { 0.2, 0.3, 0.6, 0.8 },
    [5] = { 0.6, 0.2, 0.2, 0.8 },
}

local PALETTE_BG = { 0.14, 0.14, 0.16, 1 }

function TilemapPainter.ensureTilemap(state)
    if not state.scene then return end
    if not state.scene.tilemap_data then
        state.scene.tilemap_data = {
            tile_size = state.grid.size,
            width = 64,
            height = 64,
            layers = {
                background = {},
                foreground = {},
                collision = {},
            },
        }
    end
end

function TilemapPainter.paint(state, sx, sy, tile_id)
    TilemapPainter.ensureTilemap(state)
    local tm = state.scene.tilemap_data
    local wx, wy = Viewport.screenToWorld(state, sx, sy)
    local gx = math.floor(wx / tm.tile_size)
    local gy = math.floor(wy / tm.tile_size)

    if gx < 0 or gx >= tm.width or gy < 0 or gy >= tm.height then return end

    local layer = state.paint_layer or "foreground"
    local data = tm.layers[layer]
    if not data then return end

    local key = gy * tm.width + gx
    data[key] = tile_id
    state.dirty = true
end

function TilemapPainter.erase(state, sx, sy)
    TilemapPainter.paint(state, sx, sy, 0)
end

function TilemapPainter.drawTiles(state)
    if not state.scene or not state.scene.tilemap_data then return end
    local tm = state.scene.tilemap_data
    local zoom = state.camera.zoom
    local ts = tm.tile_size
    local vx, vy, vw, vh = Viewport.getRect(state)

    local cam = state.camera
    local left = cam.x - vw * 0.5 / zoom
    local top = cam.y - vh * 0.5 / zoom

    local gx0 = math.max(0, math.floor(left / ts))
    local gy0 = math.max(0, math.floor(top / ts))
    local gx1 = math.min(tm.width - 1, math.ceil((left + vw / zoom) / ts))
    local gy1 = math.min(tm.height - 1, math.ceil((top + vh / zoom) / ts))

    local layers_order = { "background", "foreground", "collision" }
    for _, layer_name in ipairs(layers_order) do
        local data = tm.layers[layer_name]
        if data then
            local is_collision = layer_name == "collision"
            for gy = gy0, gy1 do
                for gx = gx0, gx1 do
                    local key = gy * tm.width + gx
                    local tid = data[key]
                    if tid and tid > 0 then
                        local sx, sy_pos = Viewport.worldToScreen(state, gx * ts, gy * ts)
                        local sw, sh = ts * zoom, ts * zoom
                        local col = TILE_COLORS[tid] or TILE_COLORS[1]
                        if is_collision then
                            lg.setColor(1, 0, 0, 0.25)
                        else
                            lg.setColor(col)
                        end
                        lg.rectangle("fill", sx, sy_pos, sw, sh)
                        if is_collision then
                            lg.setColor(1, 0, 0, 0.5)
                            lg.rectangle("line", sx, sy_pos, sw, sh)
                        end
                    end
                end
            end
        end
    end
end

function TilemapPainter.drawPalette(state)
    if state.mode ~= "paint" then return end

    local vx, vy, vw, vh = Viewport.getRect(state)
    local pw = 180
    local ph = 160
    local px = vx + vw - pw - 8
    local py = vy + 8

    lg.setColor(PALETTE_BG)
    lg.rectangle("fill", px, py, pw, ph, 6, 6)
    lg.setColor(0.3, 0.3, 0.35, 1)
    lg.rectangle("line", px, py, pw, ph, 6, 6)

    lg.setColor(0.9, 0.9, 0.9, 1)
    lg.print("Tile Palette", px + 8, py + 4)

    local tx = px + 8
    local ty = py + 24
    local ts = 28

    for tid = 0, 5 do
        local col = TILE_COLORS[tid] or { 0.5, 0.5, 0.5, 1 }
        if tid == 0 then
            lg.setColor(0.2, 0.2, 0.22, 1)
        else
            lg.setColor(col)
        end
        lg.rectangle("fill", tx, ty, ts, ts, 3, 3)

        if state.paint_tile == tid then
            lg.setColor(1, 1, 0, 0.9)
            lg.setLineWidth(2)
            lg.rectangle("line", tx - 1, ty - 1, ts + 2, ts + 2, 3, 3)
            lg.setLineWidth(1)
        else
            lg.setColor(0.4, 0.4, 0.45, 1)
            lg.rectangle("line", tx, ty, ts, ts, 3, 3)
        end

        tx = tx + ts + 4
        if tx + ts > px + pw then
            tx = px + 8
            ty = ty + ts + 4
        end
    end

    ty = ty + ts + 12
    lg.setColor(0.9, 0.9, 0.9, 1)
    lg.print("Layer: " .. (state.paint_layer or "foreground"), px + 8, ty)

    local layers = { "background", "foreground", "collision" }
    ty = ty + 18
    for _, lname in ipairs(layers) do
        local active = state.paint_layer == lname
        lg.setColor(active and { 0.3, 0.55, 0.85, 1 } or { 0.3, 0.3, 0.35, 1 })
        lg.rectangle("fill", px + 8, ty, pw - 16, 18, 3, 3)
        lg.setColor(0.9, 0.9, 0.9, 1)
        lg.print("  " .. lname, px + 8, ty + 1)
        ty = ty + 20
    end
end

TilemapPainter._palette_items = {}

function TilemapPainter.mousepressed(state, sx, sy, button)
    if state.mode ~= "paint" then return false end
    if not Viewport.isInside(state, sx, sy) then return false end

    local vx, vy, vw, vh = Viewport.getRect(state)
    local pw = 180
    local ph = 160
    local px = vx + vw - pw - 8
    local py = vy + 8

    if sx >= px and sx < px + pw and sy >= py and sy < py + ph then
        local tx = px + 8
        local ty = py + 24
        local ts = 28
        for tid = 0, 5 do
            if sx >= tx and sx < tx + ts and sy >= ty and sy < ty + ts then
                state.paint_tile = tid
                return true
            end
            tx = tx + ts + 4
            if tx + ts > px + pw then
                tx = px + 8
                ty = ty + ts + 4
            end
        end

        ty = ty + ts + 12 + 18
        local layers = { "background", "foreground", "collision" }
        for _, lname in ipairs(layers) do
            if sy >= ty and sy < ty + 18 then
                state.paint_layer = lname
                return true
            end
            ty = ty + 20
        end
        return true
    end

    if button == 1 then
        TilemapPainter.paint(state, sx, sy, state.paint_tile or 1)
        return true
    elseif button == 2 then
        TilemapPainter.erase(state, sx, sy)
        return true
    end

    return false
end

function TilemapPainter.mousemoved(state, sx, sy, dx, dy)
    if state.mode ~= "paint" then return false end
    if not love.mouse.isDown(1) and not love.mouse.isDown(2) then return false end
    if not Viewport.isInside(state, sx, sy) then return false end

    if love.mouse.isDown(1) then
        TilemapPainter.paint(state, sx, sy, state.paint_tile or 1)
        return true
    elseif love.mouse.isDown(2) then
        TilemapPainter.erase(state, sx, sy)
        return true
    end
    return false
end

return TilemapPainter
