local Animation = {}

local Sheet = {}
Sheet.__index = Sheet

function Animation.newSheet(path, frame_w, frame_h)
    local img = love.graphics.newImage(path)
    local iw, ih = img:getDimensions()
    local cols = math.floor(iw / frame_w)
    local rows = math.floor(ih / frame_h)
    local quads = {}
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            quads[#quads + 1] = love.graphics.newQuad(
                col * frame_w, row * frame_h,
                frame_w, frame_h, iw, ih
            )
        end
    end
    return setmetatable({
        image = img, quads = quads,
        frame_w = frame_w, frame_h = frame_h,
        cols = cols, rows = rows,
    }, Sheet)
end

local Anim = {}
Anim.__index = Anim

function Animation.new(sheet, frames, duration, mode)
    local durations
    if type(duration) == "table" then
        durations = duration
    else
        durations = {}
        for i = 1, #frames do durations[i] = duration end
    end
    return setmetatable({
        sheet = sheet,
        frames = frames,
        durations = durations,
        mode = mode or "loop",
        current = 1,
        elapsed = 0,
        playing = true,
        finished = false,
        on_complete = nil,
        direction = 1,
    }, Anim)
end

function Anim:update(dt)
    if not self.playing or self.finished then return end

    self.elapsed = self.elapsed + dt
    local dur = self.durations[self.current]
    while self.elapsed >= dur do
        self.elapsed = self.elapsed - dur

        if self.mode == "loop" then
            self.current = self.current % #self.frames + 1
        elseif self.mode == "once" then
            if self.current < #self.frames then
                self.current = self.current + 1
            else
                self.finished = true
                self.playing = false
                if self.on_complete then self.on_complete() end
                return
            end
        elseif self.mode == "bounce" then
            self.current = self.current + self.direction
            if self.current > #self.frames then
                self.direction = -1
                self.current = #self.frames - 1
            elseif self.current < 1 then
                self.direction = 1
                self.current = 2
            end
        end

        dur = self.durations[self.current]
    end
end

function Anim:draw(x, y, r, sx, sy, ox, oy)
    if not self.sheet then return end
    local quad = self.sheet.quads[self.frames[self.current]]
    if quad then
        love.graphics.draw(self.sheet.image, quad, x, y, r or 0, sx or 1, sy or 1, ox or 0, oy or 0)
    end
end

function Anim:play() self.playing = true end
function Anim:pause() self.playing = false end
function Anim:reset()
    self.current = 1
    self.elapsed = 0
    self.finished = false
    self.playing = true
    self.direction = 1
end

function Anim:onComplete(fn) self.on_complete = fn end

return Animation
