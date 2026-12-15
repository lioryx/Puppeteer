PTGuiTheme = {}

PTGuiTheme.WHITE8X8 = "Interface\\Buttons\\WHITE8X8"

PTGuiTheme.Colors = {
    BG_WINDOW = {0.04, 0.04, 0.04, 0.98},
    BG_CARD = {0.055, 0.055, 0.055, 0.94},
    BG_TOOLBAR = {0.065, 0.065, 0.065, 0.96},
    BG_CONTROL = {0.07, 0.07, 0.07, 0.98},
    BG_MENU = {0.035, 0.035, 0.035, 1.0},
    BG_HOVER = {0.32, 0.19, 0.02, 1.0},
    BG_HOVER_SOFT = {0.32, 0.19, 0.02, 0.55},
    BG_TAB_HOVER = {0.12, 0.12, 0.12, 0.98},
    BG_TAB_ACTIVE = {0.16, 0.16, 0.16, 0.98},
    BG_PRESSED = {0.02, 0.02, 0.02, 1.0},
    BG_DISABLED = {0.045, 0.045, 0.045, 0.75},
    BG_CLOSE = {0.35, 0.08, 0.08, 0.98},
    BG_CLOSE_HOVER = {0.55, 0.12, 0.12, 1.0},
    BORDER_DEFAULT = {0.35, 0.35, 0.35, 0.9},
    BORDER_FOCUS = {0.78, 0.56, 0.25, 1.0},
    BORDER_SUBTLE = {0.22, 0.22, 0.22, 0.9},
    ACCENT = {1.0, 0.565, 0.0},
    ACCENT_FILL = {0.78, 0.56, 0.25, 1.0},
    THUMB = {0.90, 0.87, 0.80, 0.95},
    THUMB_HOVER = {1.0, 0.96, 0.88, 1.0},
    TRACK_OFF = {0.15, 0.15, 0.15, 1.0},
    KNOB_OFF = {0.55, 0.55, 0.55, 1.0},
    TRACK_DISABLED = {0.10, 0.10, 0.10, 0.85},
    KNOB_DISABLED = {0.22, 0.22, 0.22, 0.85},
    SLIDER_RAIL = {0.25, 0.25, 0.25, 0.9},
    SCROLL_TRACK = {0.05, 0.05, 0.05, 0.95},
    TEXT_PRIMARY = {1.0, 1.0, 1.0},
    TEXT_LABEL = {0.88, 0.88, 0.88},
    TEXT_MUTED = {0.62, 0.62, 0.62},
    TEXT_DISABLED = {0.42, 0.42, 0.42},
    TEXT_CLOSE = {1.0, 0.4, 0.4}
}

PTGuiTheme.FLAT_BACKDROP = {
    bgFile = PTGuiTheme.WHITE8X8,
    edgeFile = PTGuiTheme.WHITE8X8,
    tile = true,
    tileSize = 8,
    edgeSize = 1,
    insets = {left = 1, right = 1, top = 1, bottom = 1}
}

function PTGuiTheme.GetFont()
    local font = GameFontNormal and GameFontNormal:GetFont()
    return font or "Fonts\\FRIZQT__.TTF"
end

function PTGuiTheme.ApplyFlatBackdrop(frame, bgColor, borderColor)
    bgColor = bgColor or PTGuiTheme.Colors.BG_CARD
    borderColor = borderColor or PTGuiTheme.Colors.BORDER_DEFAULT
    frame:SetBackdrop(PTGuiTheme.FLAT_BACKDROP)
    frame:SetBackdropColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4] or 1)
    frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1)
end

function PTGuiTheme.ApplyFont(fs, size, color, flags)
    local fontFlags = flags
    if fontFlags == nil then
        fontFlags = "OUTLINE"
    end
    fs:SetFont(PTGuiTheme.GetFont(), size or 12, fontFlags)
    if color then
        fs:SetTextColor(color[1], color[2], color[3])
    end
end

function PTGuiTheme.CreateDivider(parent, orientation, thickness, color)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(PTGuiTheme.WHITE8X8)
    color = color or PTGuiTheme.Colors.BORDER_SUBTLE
    tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
    if orientation == "VERTICAL" then
        tex:SetWidth(thickness or 1)
    else
        tex:SetHeight(thickness or 1)
    end
    return tex
end

local registeredPopups = {}

function PTGuiTheme.RegisterPopup(hideFunc)
    if not hideFunc then
        return
    end
    for _, fn in ipairs(registeredPopups) do
        if fn == hideFunc then
            return
        end
    end
    table.insert(registeredPopups, hideFunc)
end

function PTGuiTheme.HideAllPopups(exceptFunc)
    for _, fn in ipairs(registeredPopups) do
        if fn ~= exceptFunc then
            fn()
        end
    end
end
