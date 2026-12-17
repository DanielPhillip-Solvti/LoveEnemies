local UI = {}

local C = {
    panel        = { 0.07, 0.09, 0.13, 1.00 },
    border       = { 0.30, 0.42, 0.60, 0.95 },
    text         = { 0.90, 0.94, 1.00, 1.00 },
    muted        = { 0.60, 0.69, 0.82, 0.98 },
    dim          = { 0.44, 0.52, 0.64, 0.95 },
    accent       = { 0.44, 0.78, 1.00, 1.00 },
    good         = { 0.42, 0.90, 0.62, 1.00 },
    warn         = { 1.00, 0.78, 0.36, 1.00 },
    danger       = { 0.98, 0.46, 0.46, 1.00 },
    row          = { 0.10, 0.13, 0.18, 0.95 },
    rowActive    = { 0.16, 0.27, 0.40, 0.98 },
    button       = { 0.14, 0.18, 0.25, 1.00 },
    buttonHover  = { 0.21, 0.28, 0.38, 1.00 },
    buttonBorder = { 0.38, 0.50, 0.66, 1.00 },
    key          = { 0.62, 0.84, 1.00, 1.00 },
}
UI.COLORS = C

local fontCache = {}

function UI.font(size)
    if not fontCache[size] then
        fontCache[size] = love.graphics.newFont(size)
    end
    return fontCache[size]
end

local function setColor(c, a)
    love.graphics.setColor(c[1], c[2], c[3], a or c[4] or 1)
end
UI.setColor = setColor

function UI.text(x, y, label, color)
    setColor(color or C.text)
    love.graphics.print(label, x, y)
end

function UI.textRight(right, y, label, color)
    setColor(color or C.text)
    love.graphics.printf(label, right - 400, y, 400, "right")
end

function UI.textCenter(cx, y, label, color)
    setColor(color or C.text)
    love.graphics.printf(label, cx - 300, y, 600, "center")
end

function UI.panel(rect, accent, opts)
    opts = opts or {}
    local radius = opts.radius or 6
    setColor(C.panel, opts.alpha)
    love.graphics.rectangle("fill", rect.x, rect.y, rect.w, rect.h, radius, radius)
    setColor(accent or C.border)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", rect.x, rect.y, rect.w, rect.h, radius, radius)
    if accent then
        setColor(accent, 0.85)
        love.graphics.rectangle("fill", rect.x + 10, rect.y, rect.w - 20, 2, 1, 1)
    end
end

function UI.title(rect, label, accent)
    local prev = love.graphics.getFont()
    love.graphics.setFont(UI.font(14))
    setColor(C.text)
    love.graphics.print(label, rect.x + 14, rect.y + 8)
    love.graphics.setFont(prev)
    setColor(accent or C.border, 0.40)
    love.graphics.line(rect.x + 14, rect.y + 30, rect.x + rect.w - 14, rect.y + 30)
end

function UI.header(rect, title, subtitle, accent)
    local prev = love.graphics.getFont()
    love.graphics.setFont(UI.font(14))
    setColor(C.text)
    love.graphics.print(title, rect.x + 14, rect.y + 8)
    love.graphics.setFont(prev)
    if subtitle then
        setColor(C.muted)
        love.graphics.print(subtitle, rect.x + 14, rect.y + 28)
    end
    setColor(accent or C.border, 0.40)
    love.graphics.line(rect.x + 14, rect.y + 48, rect.x + rect.w - 14, rect.y + 48)
end

function UI.section(x, y, w, label, color)
    setColor(color or C.dim)
    love.graphics.print(label, x, y)
    local tw = love.graphics.getFont():getWidth(label)
    setColor(color or C.dim, 0.30)
    love.graphics.line(x + tw + 8, y + 7, x + w, y + 7)
end

function UI.divider(x, y, w, alpha)
    setColor(C.dim, alpha or 0.35)
    love.graphics.line(x, y, x + w, y)
end

function UI.vline(x, y, h, color)
    setColor(color or C.dim, 0.6)
    love.graphics.rectangle("fill", x, y, 1, h)
end

function UI.badge(x, y, label, color)
    color = color or C.accent
    local w = love.graphics.getFont():getWidth(label) + 14
    setColor(color, 0.16)
    love.graphics.rectangle("fill", x, y, w, 16, 3, 3)
    setColor(color)
    love.graphics.rectangle("line", x, y, w, 16, 3, 3)
    love.graphics.print(label, x + 7, y + 1)
    return x + w
end

function UI.button(rect, label, opts)
    opts = opts or {}
    local hovered = opts.hover
    if hovered == nil then
        local mx, my = love.mouse.getPosition()
        hovered = mx >= rect.x and mx <= rect.x + rect.w
            and my >= rect.y and my <= rect.y + rect.h
    end

    local fill = opts.fill or C.button
    local border = opts.border or C.buttonBorder
    local textColor = opts.textColor or C.text

    if opts.style == "danger" then
        fill = hovered and { 0.44, 0.19, 0.21, 1.0 } or { 0.32, 0.15, 0.17, 1.0 }
        border = C.danger
    elseif opts.style == "primary" then
        fill = hovered and { 0.22, 0.62, 0.36, 1.0 } or { 0.15, 0.46, 0.27, 1.0 }
        border = C.good
    elseif opts.style == "ghost" then
        fill = hovered and { 0.16, 0.20, 0.27, 0.85 } or { 0.10, 0.13, 0.18, 0.65 }
        border = C.buttonBorder
    end

    if opts.active then
        fill = opts.activeFill or C.rowActive
        border = opts.activeBorder or C.accent
        textColor = opts.activeText or C.text
    elseif hovered and not opts.style then
        fill = opts.hoverFill or C.buttonHover
        border = opts.hoverBorder or C.accent
    end

    setColor(fill)
    love.graphics.rectangle("fill", rect.x, rect.y, rect.w, rect.h, 4, 4)
    setColor(border)
    love.graphics.rectangle("line", rect.x, rect.y, rect.w, rect.h, 4, 4)
    setColor(textColor)
    local font = love.graphics.getFont()
    love.graphics.printf(label, rect.x, rect.y + math.floor((rect.h - font:getHeight()) * 0.5), rect.w, "center")
    return hovered
end

function UI.fieldRow(rect, label, valueStr, active, minus, plus)
    if active then
        setColor(C.rowActive)
        love.graphics.rectangle("fill", rect.x, rect.y, rect.w, rect.h, 4, 4)
        setColor(C.accent, 0.75)
        love.graphics.rectangle("fill", rect.x, rect.y + 3, 2, rect.h - 6, 1, 1)
    end
    local font = love.graphics.getFont()
    local ty = rect.y + math.floor((rect.h - font:getHeight()) * 0.5)
    setColor(active and C.text or C.muted)
    love.graphics.print(label, rect.x + 8, ty)
    setColor(C.text)
    love.graphics.printf(valueStr, rect.x + rect.w - 160, ty, 56, "right")
    if minus and plus then
        UI.button(minus, "-")
        UI.button(plus, "+")
    end
end

function UI.empty(x, y, w, label)
    setColor(C.muted, 0.85)
    love.graphics.printf(label, x, y, w, "center")
end

local function hintKeyText(key)
    if key:sub(1, 1) == "[" then
        return key
    end
    return "[" .. key .. "]"
end

function UI.hint(x, y, key, label)
    local font = love.graphics.getFont()
    if key then
        local keyText = hintKeyText(key)
        setColor(C.key)
        love.graphics.print(keyText, x, y)
        x = x + font:getWidth(keyText) + 4
    end
    if label and label ~= "" then
        setColor(C.muted)
        love.graphics.print(label, x, y)
        x = x + font:getWidth(label)
    end
    return x
end

function UI.hintsWidth(hints, gap)
    gap = gap or 18
    local font = love.graphics.getFont()
    local w = 0
    for i, h in ipairs(hints) do
        if h[1] then
            w = w + font:getWidth(hintKeyText(h[1])) + 4
        end
        if h[2] and h[2] ~= "" then
            w = w + font:getWidth(h[2])
        end
        if i < #hints then
            w = w + gap
        end
    end
    return w
end

function UI.hints(x, y, hints, gap)
    gap = gap or 18
    for i, h in ipairs(hints) do
        x = UI.hint(x, y, h[1], h[2])
        if i < #hints then
            x = x + gap
        end
    end
    return x
end

return UI
