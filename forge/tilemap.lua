local Tilemap = {}
local Map = {}
Map.__index = Map

function Tilemap.load(path)
    local data
    if love.filesystem.getInfo(path) then
        data = love.filesystem.load(path)()
    else
        local source = love.filesystem.getSource()
        local chunk = loadfile(source .. "/" .. path)
        if chunk then data = chunk() end
    end
    if not data then error("forge.tilemap: cannot load '" .. path .. "'") end

    local map = setmetatable({
        data = data,
        width = data.width or 0,
        height = data.height or 0,
        tilewidth = data.tilewidth or 32,
        tileheight = data.tileheight or 32,
        layers = {},
        tilesets = {},
        images = {},
    }, Map)

    if data.tilesets then
        for _, ts in ipairs(data.tilesets) do
            map.tilesets[#map.tilesets + 1] = ts
            if ts.image then
                local img_path = ts.image:gsub("%.%./", "")
                if love.filesystem.getInfo(img_path) then
                    map.images[ts.firstgid] = {
                        image = love.graphics.newImage(img_path),
                        tilewidth = ts.tilewidth,
                        tileheight = ts.tileheight,
                        columns = ts.columns,
                        firstgid = ts.firstgid,
                    }
                end
            end
        end
    end

    if data.layers then
        for _, layer in ipairs(data.layers) do
            map.layers[#map.layers + 1] = layer
        end
    end

    return map
end

function Map:draw(camera)
    for _, layer in ipairs(self.layers) do
        if layer.type == "tilelayer" and layer.visible ~= false then
            self:drawLayer(layer.name, camera)
        end
    end
end

function Map:drawLayer(name, camera)
    local layer
    for _, l in ipairs(self.layers) do
        if l.name == name then layer = l; break end
    end
    if not layer or layer.type ~= "tilelayer" then return end

    local data = layer.data
    if not data then return end

    local tw, th = self.tilewidth, self.tileheight

    for i, gid in ipairs(data) do
        if gid > 0 then
            local x = ((i - 1) % self.width) * tw
            local y = math.floor((i - 1) / self.width) * th

            for _, ts_info in pairs(self.images) do
                if gid >= ts_info.firstgid then
                    local lid = gid - ts_info.firstgid
                    local cols = ts_info.columns
                    local qx = (lid % cols) * ts_info.tilewidth
                    local qy = math.floor(lid / cols) * ts_info.tileheight
                    local quad = love.graphics.newQuad(qx, qy, ts_info.tilewidth, ts_info.tileheight, ts_info.image:getDimensions())
                    love.graphics.draw(ts_info.image, quad, x, y)
                end
            end
        end
    end
end

function Map:getCollisionRects(layer_name)
    local rects = {}
    for _, layer in ipairs(self.layers) do
        if layer.name == layer_name then
            if layer.type == "objectgroup" and layer.objects then
                for _, obj in ipairs(layer.objects) do
                    rects[#rects + 1] = { x = obj.x, y = obj.y, w = obj.width, h = obj.height }
                end
            elseif layer.type == "tilelayer" and layer.data then
                local tw, th = self.tilewidth, self.tileheight
                for i, gid in ipairs(layer.data) do
                    if gid > 0 then
                        local x = ((i - 1) % self.width) * tw
                        local y = math.floor((i - 1) / self.width) * th
                        rects[#rects + 1] = { x = x, y = y, w = tw, h = th }
                    end
                end
            end
        end
    end
    return rects
end

function Map:getObjects(layer_name)
    for _, layer in ipairs(self.layers) do
        if layer.name == layer_name and layer.type == "objectgroup" then
            return layer.objects or {}
        end
    end
    return {}
end

function Map:getTileAt(layer_name, gx, gy)
    for _, layer in ipairs(self.layers) do
        if layer.name == layer_name and layer.type == "tilelayer" and layer.data then
            local idx = gy * self.width + gx + 1
            return layer.data[idx]
        end
    end
    return nil
end

return Tilemap
