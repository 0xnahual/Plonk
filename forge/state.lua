local FSM = {}
FSM.__index = FSM

function FSM.new(config)
    local self = setmetatable({}, FSM)
    self.states = config.states or {}
    self.current = config.initial or next(self.states)
    self.previous = nil
    self.data = config.data or {}
    local s = self.states[self.current]
    if s and s.enter then s.enter(self) end
    return self
end

function FSM:transition(name)
    if not self.states[name] then
        error("forge.state: no state '" .. tostring(name) .. "'")
    end
    local old = self.states[self.current]
    if old and old.leave then old.leave(self) end
    self.previous = self.current
    self.current = name
    local new = self.states[name]
    if new and new.enter then new.enter(self) end
end

function FSM:update(dt)
    local s = self.states[self.current]
    if s and s.update then s.update(self, dt) end
end

function FSM:draw()
    local s = self.states[self.current]
    if s and s.draw then s.draw(self) end
end

function FSM:is(name) return self.current == name end
function FSM:getCurrent() return self.current end

return { new = function(config) return FSM.new(config) end }
