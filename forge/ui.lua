local UI = {}

local lg = love.graphics
local lm = love.mouse

local state = {
    hot = nil,
    active = nil,
    mx = 0, my = 0,
    mouse_down = false,
    mouse_pressed = false,
    mouse_released = false,
    focus_index = 0,
    focus_items = {},
}

local theme = {
    bg = { 0.15, 0.15, 0.15, 0.9 },
    fg = { 1, 1, 1, 1 },
    accent = { 0.3, 0.6, 1, 1 },
    hover = { 0.25, 0.25, 0.25, 1 },
    pressed = { 0.1, 0.4, 0.8, 1 },
    font = nil,
}

function UI.setTheme(t)
    for k, v in pairs(t) do theme[k] = v end
end

function UI.begin()
    state.mx, state.my = lm.getPosition()
    state.mouse_down = lm.isDown(1)
    state.hot = nil
    state.focus_items = {}
end

function UI.finish()
    if not state.mouse_down then state.active = nil end
    state.mouse_pressed = false
    state.mouse_released = false
end

function UI.mousepressed() state.mouse_pressed = true end
function UI.mousereleased() state.mouse_released = true end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function UI.label(text, x, y, opts)
    opts = opts or {}
    local font = opts.font or theme.font or lg.getFont()
    local color = opts.color or theme.fg
    local prev = lg.getFont()
    lg.setFont(font)
    lg.setColor(color)
    if opts.align == "center" then
        local tw = font:getWidth(text)
        lg.print(text, x - tw * 0.5, y)
    elseif opts.align == "right" then
        local tw = font:getWidth(text)
        lg.print(text, x - tw, y)
    else
        lg.print(text, x, y)
    end
    lg.setFont(prev)
end

function UI.button(text, x, y, opts)
    opts = opts or {}
    local w = opts.width or 120
    local h = opts.height or 30
    local bx, by = x - w * 0.5, y - h * 0.5
    if opts.align == "left" then bx = x end

    local id = text .. tostring(x) .. tostring(y)
    local hovered = point_in_rect(state.mx, state.my, bx, by, w, h)
    local clicked = false

    if hovered then
        state.hot = id
        if state.mouse_pressed then state.active = id end
    end

    if state.active == id and state.mouse_released and hovered then
        clicked = true
    end

    local color = theme.bg
    if state.active == id and hovered then
        color = theme.pressed
    elseif hovered then
        color = theme.hover
    end

    lg.setColor(color)
    lg.rectangle("fill", bx, by, w, h, 4, 4)
    lg.setColor(theme.fg)
    lg.rectangle("line", bx, by, w, h, 4, 4)

    local font = lg.getFont()
    local tw = font:getWidth(text)
    local th = font:getHeight()
    lg.print(text, bx + (w - tw) * 0.5, by + (h - th) * 0.5)

    return clicked
end

function UI.bar(x, y, w, h, fraction, opts)
    opts = opts or {}
    fraction = math.max(0, math.min(1, fraction))
    local bg = opts.bg or { 0.2, 0.2, 0.2, 1 }
    local color = opts.color or theme.accent

    lg.setColor(bg)
    lg.rectangle("fill", x, y, w, h, 2, 2)
    lg.setColor(color)
    lg.rectangle("fill", x, y, w * fraction, h, 2, 2)
    lg.setColor(theme.fg)
    lg.rectangle("line", x, y, w, h, 2, 2)
end

function UI.panel(x, y, w, h, opts)
    opts = opts or {}
    local color = opts.color or theme.bg
    local radius = opts.radius or 0
    lg.setColor(color)
    lg.rectangle("fill", x, y, w, h, radius, radius)
end

return UI
