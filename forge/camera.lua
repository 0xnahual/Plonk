local Camera = {}
Camera.__index = Camera

local lg = love.graphics

function Camera.new(x, y)
    return setmetatable({
        x = x or 0, y = y or 0,
        scale = 1, rotation = 0,
        follow_target = nil, follow_lerp = 0.1, follow_lead = 0,
        shake_intensity = 0, shake_duration = 0, shake_elapsed = 0,
        shake_ox = 0, shake_oy = 0,
        deadzone_w = 0, deadzone_h = 0,
        bounds = nil,
    }, Camera)
end

function Camera:lookAt(x, y) self.x, self.y = x, y end
function Camera:zoom(s) self.scale = s end
function Camera:rotate(r) self.rotation = r end

function Camera:follow(target, opts)
    self.follow_target = target
    if opts then
        self.follow_lerp = opts.lerp or 0.1
        self.follow_lead = opts.lead or 0
    end
end

function Camera:shake(duration, intensity)
    self.shake_duration = duration
    self.shake_intensity = intensity
    self.shake_elapsed = 0
end

function Camera:setDeadzone(w, h) self.deadzone_w, self.deadzone_h = w, h end

function Camera:setBounds(x, y, w, h)
    self.bounds = { x = x, y = y, w = w, h = h }
end

function Camera:update(dt)
    if self.follow_target then
        local tx = self.follow_target.x or 0
        local ty = self.follow_target.y or 0
        local dx, dy = tx - self.x, ty - self.y
        local hw, hh = self.deadzone_w * 0.5, self.deadzone_h * 0.5
        if math.abs(dx) > hw or math.abs(dy) > hh then
            self.x = self.x + dx * self.follow_lerp
            self.y = self.y + dy * self.follow_lerp
        end
    end

    if self.shake_duration > 0 then
        self.shake_elapsed = self.shake_elapsed + dt
        if self.shake_elapsed < self.shake_duration then
            local decay = 1 - self.shake_elapsed / self.shake_duration
            self.shake_ox = (math.random() * 2 - 1) * self.shake_intensity * decay
            self.shake_oy = (math.random() * 2 - 1) * self.shake_intensity * decay
        else
            self.shake_ox, self.shake_oy = 0, 0
            self.shake_duration = 0
        end
    end

    if self.bounds then
        local b = self.bounds
        local hw = lg.getWidth() / (2 * self.scale)
        local hh = lg.getHeight() / (2 * self.scale)
        self.x = math.max(b.x + hw, math.min(b.x + b.w - hw, self.x))
        self.y = math.max(b.y + hh, math.min(b.y + b.h - hh, self.y))
    end
end

function Camera:attach()
    lg.push()
    local w, h = lg.getDimensions()
    lg.translate(w * 0.5, h * 0.5)
    lg.scale(self.scale)
    lg.rotate(self.rotation)
    lg.translate(-(self.x + self.shake_ox), -(self.y + self.shake_oy))
end

function Camera:detach()
    lg.pop()
end

function Camera:toWorld(sx, sy)
    local w, h = lg.getDimensions()
    return (sx - w * 0.5) / self.scale + self.x,
           (sy - h * 0.5) / self.scale + self.y
end

function Camera:toScreen(wx, wy)
    local w, h = lg.getDimensions()
    return (wx - self.x) * self.scale + w * 0.5,
           (wy - self.y) * self.scale + h * 0.5
end

return Camera
