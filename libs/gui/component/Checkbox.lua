PTGuiCheckbox = PTGuiComponent:Extend("checkbox")

local SWITCH_BG = {0.02, 0.02, 0.02, 1.0}

function PTGuiCheckbox:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Button", self:GenerateName())
    obj:SetHandle(frame)

    PTGuiTheme.ApplyFlatBackdrop(frame, SWITCH_BG, PTGuiTheme.Colors.BORDER_DEFAULT)

    local track = frame:CreateTexture(nil, "ARTWORK")
    track:SetTexture(PTGuiTheme.WHITE8X8)
    track:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    track:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    obj.Track = track

    local knob = frame:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(PTGuiTheme.WHITE8X8)
    knob:SetWidth(12)
    knob:SetHeight(12)
    knob:SetPoint("LEFT", frame, "LEFT", 3, 0)
    obj.Knob = knob

    obj.Checked = false
    obj.Enabled = true
    obj.IsHovered = false
    obj.ClickHandler = nil
    obj.ClickNoSelf = nil

    -- Expose CheckButton-compatible methods on the raw frame so legacy callers using
    -- `this:GetChecked()` inside OnClick scripts continue to work identically.
    frame.GetChecked = function()
        return obj:GetChecked()
    end
    frame.SetChecked = function(_, val)
        obj:SetChecked(val)
    end
    frame.Enable = function()
        obj:Enable()
    end
    frame.Disable = function()
        obj:Disable()
    end
    frame.IsEnabled = function()
        return obj:IsEnabled()
    end

    frame:SetScript("OnClick", function()
        if not obj.Enabled then
            return
        end
        obj.Checked = not obj.Checked
        obj:UpdateVisuals()
        if obj.Checked then
            PlaySound("igMainMenuOptionCheckBoxOn")
        else
            PlaySound("igMainMenuOptionCheckBoxOff")
        end
        if obj.ClickHandler then
            if obj.ClickNoSelf then
                obj.ClickHandler()
            else
                obj.ClickHandler(obj)
            end
        end
    end)

    frame:SetScript("OnEnter", function()
        obj.IsHovered = true
        obj:UpdateVisuals()
    end)

    frame:SetScript("OnLeave", function()
        obj.IsHovered = false
        obj:UpdateVisuals()
    end)

    obj:SetSize(36, 18)
    return obj
end

function PTGuiCheckbox:OnAcquire()
    self.super.OnAcquire(self)
    self.Enabled = true
    self.IsHovered = false
    self:SetSize(36, 18)
    self:SetChecked(false)
end

function PTGuiCheckbox:OnDispose()
    self.ClickHandler = nil
    self.ClickNoSelf = nil
    self.IsHovered = false
    self.Enabled = true
    self.Checked = false
    self.super.OnDispose(self)
    self:UpdateVisuals()
end

function PTGuiCheckbox:UpdateVisuals()
    local frame = self:GetHandle()
    local C = PTGuiTheme.Colors
    local h = frame:GetHeight()
    if not h or h <= 0 then
        h = 18
    end
    local knobSize = math.max(8, h - 6)
    self.Knob:SetWidth(knobSize)
    self.Knob:SetHeight(knobSize)
    self.Knob:ClearAllPoints()
    if self.Checked then
        self.Knob:SetPoint("RIGHT", frame, "RIGHT", -3, 0)
    else
        self.Knob:SetPoint("LEFT", frame, "LEFT", 3, 0)
    end

    local trackColor, knobColor, borderColor
    if not self.Enabled then
        trackColor = C.TRACK_DISABLED
        knobColor = C.KNOB_DISABLED
        borderColor = C.BORDER_SUBTLE
    elseif self.Checked then
        trackColor = C.ACCENT_FILL
        knobColor = self.IsHovered and C.THUMB_HOVER or C.THUMB
        borderColor = self.IsHovered and C.BORDER_FOCUS or C.BORDER_DEFAULT
    else
        trackColor = C.TRACK_OFF
        knobColor = self.IsHovered and C.THUMB_HOVER or C.KNOB_OFF
        borderColor = self.IsHovered and C.BORDER_FOCUS or C.BORDER_DEFAULT
    end

    self.Track:SetVertexColor(trackColor[1], trackColor[2], trackColor[3], trackColor[4] or 1)
    self.Knob:SetVertexColor(knobColor[1], knobColor[2], knobColor[3], knobColor[4] or 1)
    frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1)
end

function PTGuiCheckbox:SetSize(width, height)
    if width and height and width > 0 and height > 0 then
        width = math.max(width, 36)
        height = math.max(16, math.min(height, 22))
    end
    self.super.SetSize(self, width, height)
    self:UpdateVisuals()
    return self
end

function PTGuiCheckbox:SetChecked(val)
    self.Checked = (val and val ~= 0) and true or false
    self:UpdateVisuals()
    return self
end

function PTGuiCheckbox:GetChecked()
    return self.Checked and 1 or nil
end

function PTGuiCheckbox:Enable()
    self.Enabled = true
    self:UpdateVisuals()
    return self
end

function PTGuiCheckbox:Disable()
    self.Enabled = false
    self:UpdateVisuals()
    return self
end

function PTGuiCheckbox:IsEnabled()
    return self.Enabled and 1 or nil
end

function PTGuiCheckbox:SetEnabled(enabled)
    if enabled then
        self:Enable()
    else
        self:Disable()
    end
    return self
end

function PTGuiCheckbox:SetScript(scriptName, script, noSelf)
    if scriptName == "OnClick" then
        self.ClickHandler = script
        self.ClickNoSelf = noSelf
        return self
    end
    return self.super.SetScript(self, scriptName, script, noSelf)
end

PTGuiLib.RegisterComponent(PTGuiCheckbox)
