PTGuiSlider = PTGuiComponent:Extend("slider")
local _G = getfenv(0)
PTGuiSlider:Import(true, "SetOrientation", "SetValueStep")
PTGuiSlider:Import(false, "GetMinMaxValues", "GetOrientation", "GetValue", "GetValueStep")

function PTGuiSlider:New()
    local obj = setmetatable({}, self)
    local name = self:GenerateName()
    local frame = CreateFrame("Slider", name)
    obj:SetHandle(frame)

    local C = PTGuiTheme.Colors
    frame:SetOrientation("HORIZONTAL")
    frame:SetHeight(16)

    local rail = frame:CreateTexture(nil, "BACKGROUND")
    rail:SetTexture(PTGuiTheme.WHITE8X8)
    rail:SetHeight(4)
    rail:SetPoint("LEFT", frame, "LEFT", 0, 0)
    rail:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
    rail:SetVertexColor(C.SLIDER_RAIL[1], C.SLIDER_RAIL[2], C.SLIDER_RAIL[3], C.SLIDER_RAIL[4] or 1)
    obj.Rail = rail

    local fill = frame:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(PTGuiTheme.WHITE8X8)
    fill:SetHeight(4)
    fill:SetPoint("LEFT", frame, "LEFT", 0, 0)
    fill:SetWidth(1)
    fill:SetVertexColor(C.ACCENT_FILL[1], C.ACCENT_FILL[2], C.ACCENT_FILL[3], C.ACCENT_FILL[4] or 1)
    obj.Fill = fill

    frame:SetThumbTexture(PTGuiTheme.WHITE8X8)
    local thumb = frame:GetThumbTexture()
    if thumb then
        thumb:SetWidth(12)
        thumb:SetHeight(12)
        thumb:SetVertexColor(C.THUMB[1], C.THUMB[2], C.THUMB[3], C.THUMB[4] or 1)
    end
    obj.Thumb = thumb

    local lowText = frame:CreateFontString(name.."Low", "OVERLAY", "GameFontNormalSmall")
    PTGuiTheme.ApplyFont(lowText, 9, C.TEXT_MUTED, "OUTLINE")
    lowText:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 2)
    obj.LowText = lowText

    local highText = frame:CreateFontString(name.."High", "OVERLAY", "GameFontNormalSmall")
    PTGuiTheme.ApplyFont(highText, 9, C.TEXT_MUTED, "OUTLINE")
    highText:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, 2)
    obj.HighText = highText

    local labelText = frame:CreateFontString(name.."Text", "OVERLAY", "GameFontNormalSmall")
    PTGuiTheme.ApplyFont(labelText, 10, C.TEXT_PRIMARY, "OUTLINE")
    labelText:SetPoint("BOTTOM", frame, "TOP", 0, 2)
    obj.LabelText = labelText

    obj.Enabled = true

    frame:SetScript("OnValueChanged", function()
        obj:UpdateFill()
    end)

    frame:SetScript("OnShow", function()
        obj:UpdateFill()
    end)

    frame:SetScript("OnSizeChanged", function()
        obj:UpdateFill()
    end)

    frame:SetScript("OnEnter", function()
        if obj.Enabled and obj.Thumb then
            obj.Thumb:SetVertexColor(C.THUMB_HOVER[1], C.THUMB_HOVER[2], C.THUMB_HOVER[3], C.THUMB_HOVER[4] or 1)
        end
    end)

    frame:SetScript("OnLeave", function()
        if obj.Enabled and obj.Thumb then
            obj.Thumb:SetVertexColor(C.THUMB[1], C.THUMB[2], C.THUMB[3], C.THUMB[4] or 1)
        end
    end)

    return obj
end

function PTGuiSlider:OnAcquire()
    self.super.OnAcquire(self)
    self:Enable()
    self:SetMinMaxValues(1, 10)
    self:SetValueStep(1)
    self:SetValue(1)
end

function PTGuiSlider:OnDispose()
    self.super.OnDispose(self)
    self:SetText("")
    self:SetLowText("")
    self:SetHighText("")
    self:SetFontSize(9)
    self:SetOrientation("HORIZONTAL")
    self:Enable()
    self:GetHandle():SetScript("OnValueChanged", function()
        self:UpdateFill()
    end)
end

function PTGuiSlider:UpdateFill()
    local frame = self:GetHandle()
    local minV, maxV = frame:GetMinMaxValues()
    local val = frame:GetValue()
    local span = (maxV or 0) - (minV or 0)
    local ratio = 0
    if span > 0 and val ~= nil then
        ratio = (val - minV) / span
    end
    if ratio < 0 then
        ratio = 0
    elseif ratio > 1 then
        ratio = 1
    end
    local w = (frame:GetWidth() or 0) - 12
    if w < 0 then
        w = 0
    end
    local fillWidth = w * ratio
    if fillWidth <= 0.5 then
        self.Fill:Hide()
    else
        self.Fill:SetWidth(fillWidth)
        self.Fill:Show()
    end
end

function PTGuiSlider:SetMinMaxValues(minValue, maxValue)
    self:GetHandle():SetMinMaxValues(minValue, maxValue)
    self:UpdateFill()
    return self
end

function PTGuiSlider:SetValue(value)
    self:GetHandle():SetValue(value)
    self:UpdateFill()
    return self
end

function PTGuiSlider:Enable()
    self.Enabled = true
    local C = PTGuiTheme.Colors
    self:GetHandle():EnableMouse(true)
    self.Fill:SetVertexColor(C.ACCENT_FILL[1], C.ACCENT_FILL[2], C.ACCENT_FILL[3], C.ACCENT_FILL[4] or 1)
    if self.Thumb then
        self.Thumb:SetVertexColor(C.THUMB[1], C.THUMB[2], C.THUMB[3], C.THUMB[4] or 1)
    end
    return self
end

function PTGuiSlider:Disable()
    self.Enabled = false
    local C = PTGuiTheme.Colors
    self:GetHandle():EnableMouse(false)
    self.Fill:SetVertexColor(C.TRACK_DISABLED[1], C.TRACK_DISABLED[2], C.TRACK_DISABLED[3], C.TRACK_DISABLED[4] or 1)
    if self.Thumb then
        self.Thumb:SetVertexColor(C.KNOB_DISABLED[1], C.KNOB_DISABLED[2], C.KNOB_DISABLED[3], C.KNOB_DISABLED[4] or 1)
    end
    return self
end

function PTGuiSlider:SetScript(scriptName, script, noSelf)
    if scriptName == "OnValueChanged" then
        self:GetHandle():SetScript("OnValueChanged", function()
            self:UpdateFill()
            if script then
                if noSelf then
                    script()
                else
                    script(self)
                end
            end
        end)
        return self
    end
    return self.super.SetScript(self, scriptName, script, noSelf)
end

function PTGuiSlider:HookScript(scriptName, script)
    if scriptName == "OnValueChanged" then
        local prevScript = self:GetScript("OnValueChanged")
        self:GetHandle():SetScript("OnValueChanged", function()
            self:UpdateFill()
            if prevScript then
                prevScript(self)
            end
            if script then
                script(self)
            end
        end)
        return self
    end
    return self.super.HookScript(self, scriptName, script)
end

function PTGuiSlider:SetText(text)
    _G[self:GetName().."Text"]:SetText(PTLocale.TranslateText(text))
    return self
end

function PTGuiSlider:SetLowText(text)
    _G[self:GetName().."Low"]:SetText(PTLocale.TranslateText(text))
    return self
end

function PTGuiSlider:SetHighText(text)
    _G[self:GetName().."High"]:SetText(PTLocale.TranslateText(text))
    return self
end

function PTGuiSlider:SetNumberedText()
    local min, max = self:GetMinMaxValues()
    self:SetLowText(min)
    self:SetHighText(max)
    return self
end

function PTGuiSlider:SetFontSize(fontSize)
    local font = PTGuiTheme.GetFont()
    _G[self:GetName().."Text"]:SetFont(font, fontSize, "OUTLINE")
    _G[self:GetName().."Low"]:SetFont(font, fontSize, "OUTLINE")
    _G[self:GetName().."High"]:SetFont(font, fontSize, "OUTLINE")
    return self
end

PTGuiLib.RegisterComponent(PTGuiSlider)
