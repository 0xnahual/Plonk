local ECS = {}
ECS.__index = ECS

function ECS.new()
    return setmetatable({
        entities = {},
        components = {},
        systems = {},
        draw_systems = {},
        next_id = 1,
        to_destroy = {},
    }, ECS)
end

function ECS:spawn()
    local id = self.next_id
    self.next_id = self.next_id + 1
    self.entities[id] = true
    self.components[id] = {}
    return id
end

function ECS:add(entity, name, data)
    if not self.entities[entity] then
        error("forge.ecs: cannot add component '" .. name .. "' — entity " .. tostring(entity) .. " does not exist")
    end
    self.components[entity][name] = data or {}
end

function ECS:remove(entity, name)
    if self.components[entity] then self.components[entity][name] = nil end
end

function ECS:get(entity, name)
    local c = self.components[entity]
    return c and c[name]
end

function ECS:has(entity, name)
    local c = self.components[entity]
    return c ~= nil and c[name] ~= nil
end

function ECS:system(required, fn, priority)
    self.systems[#self.systems + 1] = { required = required, fn = fn, priority = priority or 0 }
    table.sort(self.systems, function(a, b) return a.priority < b.priority end)
end

function ECS:drawSystem(required, fn, priority)
    self.draw_systems[#self.draw_systems + 1] = { required = required, fn = fn, priority = priority or 0 }
    table.sort(self.draw_systems, function(a, b) return a.priority < b.priority end)
end

function ECS:query(required)
    local results = {}
    for entity in pairs(self.entities) do
        local match = true
        for _, name in ipairs(required) do
            if not self:has(entity, name) then match = false; break end
        end
        if match then results[#results + 1] = entity end
    end
    return results
end

local function run_systems(self, list, dt)
    for _, sys in ipairs(list) do
        for entity in pairs(self.entities) do
            local match = true
            local args = { entity }
            for _, name in ipairs(sys.required) do
                local c = self:get(entity, name)
                if not c then match = false; break end
                args[#args + 1] = c
            end
            if match then
                if dt then args[#args + 1] = dt end
                sys.fn(unpack(args))
            end
        end
    end
end

function ECS:update(dt)
    run_systems(self, self.systems, dt)
    for _, entity in ipairs(self.to_destroy) do
        self.entities[entity] = nil
        self.components[entity] = nil
    end
    self.to_destroy = {}
end

function ECS:draw()
    run_systems(self, self.draw_systems, nil)
end

function ECS:destroy(entity)
    self.to_destroy[#self.to_destroy + 1] = entity
end

function ECS:count()
    local n = 0
    for _ in pairs(self.entities) do n = n + 1 end
    return n
end

return ECS
