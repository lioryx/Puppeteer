PTGuiTheme = {}

PTGuiTheme.WHITE8X8 = "Interface\\Buttons\\WHITE8X8"

PTGuiTheme.Colors = {
    BG_WINDOW = {0.04, 0.04, 0.04, 0.98},
    BG_CARD = {0.055, 0.055, 0.055, 0.94},
    BG_TOOLBAR = {0.065, 0.065, 0.065, 0.96},
    BG_CONTROL = {0.07, 0.07, 0.07, 0.98},
    BG_MENU = {0.035, 0.035, 0.035, 1.0},
    BG_ROW_ALT = {1.0, 1.0, 1.0, 0.025},
    BG_BADGE = {0.10, 0.10, 0.10, 0.96},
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
    TEXT_CLOSE = {1.0, 0.4, 0.4},
    STATUS_OK = {0.26, 0.88, 0.42},
    STATUS_WARN = {0.98, 0.78, 0.22},
    STATUS_ERR = {0.96, 0.36, 0.36}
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

PTGuiTheme.UnitFrame = {
    ClassBarColors = {
        ["WARRIOR"] = {0.76, 0.58, 0.41},
        ["PALADIN"] = {0.92, 0.52, 0.70},
        ["HUNTER"]  = {0.58, 0.78, 0.42},
        ["ROGUE"]   = {0.91, 0.82, 0.34},
        ["PRIEST"]  = {0.76, 0.81, 0.88},
        ["SHAMAN"]  = {0.18, 0.54, 0.92},
        ["MAGE"]    = {0.34, 0.76, 0.92},
        ["WARLOCK"] = {0.57, 0.48, 0.84},
        ["DRUID"]   = {0.95, 0.50, 0.16}
    },
    PetBarColor = {0.26, 0.72, 0.48},
    HostileBarColor = {0.78, 0.25, 0.27},
    GreenBarColor = {0.24, 0.72, 0.44},
    GreenToRedColors = {
        {0.82, 0.22, 0.24},
        {0.88, 0.46, 0.20},
        {0.88, 0.76, 0.26},
        {0.48, 0.78, 0.36},
        {0.24, 0.72, 0.44}
    },
    PowerColors = {
        ["mana"]   = {0.22, 0.52, 0.92},
        ["rage"]   = {0.82, 0.24, 0.26},
        ["focus"]  = {0.88, 0.52, 0.24},
        ["energy"] = {0.90, 0.80, 0.28}
    },
    DebuffColors = {
        ["Magic"]   = {0.24, 0.58, 0.96},
        ["Curse"]   = {0.64, 0.34, 0.92},
        ["Disease"] = {0.74, 0.54, 0.24},
        ["Poison"]  = {0.26, 0.76, 0.34}
    },
    IncomingHealColor = {0.30, 0.92, 0.52},
    Backdrop = {
        ContainerBg             = {0.045, 0.052, 0.068},
        ContainerBorder         = {0.20, 0.23, 0.29, 0.95},
        ContainerBorderUnlocked = {0.72, 0.52, 0.24, 0.95},
        CellBorder              = {0.025, 0.03, 0.04, 0.96},
        HealthBgBase            = {0.08, 0.09, 0.115, 0.94},
        HealthBgLow             = {0.32, 0.085, 0.10, 0.94},
        HealthBgDead            = {0.075, 0.08, 0.095, 0.92},
        PowerBg                 = {0.05, 0.055, 0.07, 0.95},
        PowerDivider            = {0.02, 0.025, 0.035, 0.95},
        TopSheen                = {1.0, 1.0, 1.0, 0.09},
        HoverOverlay            = {1.0, 1.0, 1.0, 0.12}
    },
    Text = {
        NameWhite               = {0.96, 0.97, 0.99},
        NameEnemy               = {0.99, 0.93, 0.93},
        NameMuted               = {0.66, 0.70, 0.76},
        HealthNormal            = {0.92, 0.94, 0.98},
        HealthMissing           = {1.0, 0.70, 0.70},
        StatusDead              = {0.95, 0.38, 0.40},
        StatusOffline           = {0.58, 0.63, 0.71},
        StatusGhost             = {0.62, 0.80, 0.96},
        StatusSpirit            = {0.72, 0.88, 1.0},
        StatusResurrecting      = {0.38, 0.94, 0.56},
        StatusResurrectingMulti = {0.76, 0.98, 0.80}
    },
    Outline = {
        Target      = {0.96, 0.98, 1.0, 0.96},
        Aggro       = {0.98, 0.24, 0.24, 1.0},
        AggroTarget = {1.0, 0.60, 0.30, 1.0}
    },
    Header = {
        Height          = 18,
        Padding         = 3,
        AccentWidth     = 2,
        LockedBg        = {0.075, 0.085, 0.105, 0.96},
        LockedDivider   = {0.19, 0.22, 0.28, 0.90},
        LockedAccent    = {0.42, 0.50, 0.62, 0.95},
        LockedText      = {0.86, 0.89, 0.94},
        UnlockedBg      = {0.115, 0.095, 0.065, 0.96},
        UnlockedDivider = {0.78, 0.55, 0.22, 0.92},
        UnlockedAccent  = {1.0, 0.65, 0.18, 1.0},
        UnlockedText    = {1.0, 0.74, 0.30}
    }
}
