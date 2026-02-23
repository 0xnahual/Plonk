local Collision = {}
Collision.__index = Collision

function Collision.new(cell_size)
    return setmetatable({
        cell_size = cell_size or 64,
        cells = {},
        colliders = {},
    }, Collision)
end

local function cell_key(cx, cy) return cx .. "," .. cy end

local function get_cells(self, x, y, w, h)
    local cs = self.cell_size
    local x1, y1 = math.floor(x / cs), math.floor(y / cs)
    local x2, y2 = math.floor((x + w) / cs), math.floor((y + h) / cs)
    local result = {}
    for cx = x1, x2 do
        for cy = y1, y2 do
            result[#result + 1] = cell_key(cx, cy)
        end
    end
    return result
end

local function insert_into_grid(self, entity)
    local c = self.colliders[entity]
    if not c then return end
    local keys = get_cells(self, c.x, c.y, c.w, c.h)
    c._cells = keys
    for _, k in ipairs(keys) do
        if not self.cells[k] then self.cells[k] = {} end
        self.cells[k][entity] = true
    end
end

local function remove_from_grid(self, entity)
    local c = self.colliders[entity]
    if not c or not c._cells then return end
    for _, k in ipairs(c._cells) do
        if self.cells[k] then self.cells[k][entity] = nil end
    end
    c._cells = nil
end

function Collision:addRect(entity, x, y, w, h, tags)
    self.colliders[entity] = {
        shape = "rect", x = x, y = y, w = w, h = h,
        tags = tags or {}, entity = entity,
    }
    insert_into_grid(self, entity)
end

function Collision:addCircle(entity, x, y, r, tags)
    self.colliders[entity] = {
        shape = "circle", x = x - r, y = y - r, w = r * 2, h = r * 2,
        cx = x, cy = y, r = r,
        tags = tags or {}, entity = entity,
    }
    insert_into_grid(self, entity)
end

function Collision:removeEntity(entity)
    remove_from_grid(self, entity)
    self.colliders[entity] = nil
end

function Collision:update(entity, nx, ny)
    local c = self.colliders[entity]
    if not c then return end
    remove_from_grid(self, entity)
    c.x, c.y = nx, ny
    if c.shape == "circle" then
        c.cx, c.cy = nx + c.r, ny + c.r
    end
    insert_into_grid(self, entity)
end

local function has_tag(collider, tag)
    if not tag then return true end
    for _, t in ipairs(collider.tags) do
        if t == tag then return true end
    end
    return false
end

local function rect_overlap(a, b)
    return a.x < b.x + b.w and a.x + a.w > b.x and
           a.y < b.y + b.h and a.y + a.h > b.y
end

function Collision:check(entity, tag)
    local c = self.colliders[entity]
    if not c then return {} end
    local checked = {}
    local results = {}
    local keys = c._cells or get_cells(self, c.x, c.y, c.w, c.h)
    for _, k in ipairs(keys) do
        if self.cells[k] then
            for other in pairs(self.cells[k]) do
                if other ~= entity and not checked[other] then
                    checked[other] = true
                    local oc = self.colliders[other]
                    if oc and has_tag(oc, tag) and rect_overlap(c, oc) then
                        results[#results + 1] = other
                    end
                end
            end
        end
    end
    return results
end

function Collision:move(entity, goal_x, goal_y, filter)
    local c = self.colliders[entity]
    if not c then return goal_x, goal_y, {} end

    local cols = {}
    local ax, ay = goal_x, goal_y

    local test = { shape = c.shape, x = goal_x, y = goal_y, w = c.w, h = c.h }
    local checked = {}
    local keys = get_cells(self, goal_x, goal_y, c.w, c.h)

    for _, k in ipairs(keys) do
        if self.cells[k] then
            for other in pairs(self.cells[k]) do
                if other ~= entity and not checked[other] then
                    checked[other] = true
                    local oc = self.colliders[other]
                    if oc and (not filter or filter(oc)) and rect_overlap(test, oc) then
                        cols[#cols + 1] = { entity = other, collider = oc }
                        local ox = (test.x < oc.x) and (oc.x - test.w) or (oc.x + oc.w)
                        if math.abs(goal_x - c.x) > math.abs(goal_y - c.y) then
                            ax = ox
                        else
                            local oy = (test.y < oc.y) and (oc.y - test.h) or (oc.y + oc.h)
                            ay = oy
                        end
                    end
                end
            end
        end
    end

    self:update(entity, ax, ay)
    return ax, ay, cols
end

function Collision:getCollider(entity)
    return self.colliders[entity]
end

return Collision
