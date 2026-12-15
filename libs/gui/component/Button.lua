PTGuiButton = PTGuiComponent:Extend("button")
PTGuiButton:Import(true, "Enable", "Disable")
PTGuiButton:Import(false, "IsEnabled")
local _G = getfenv(0)

function PTGuiButton:New()
    local obj = setmetatable({}, self)
    obj:SetHandle(CreateFrame("Button", self:GenerateName(), nil, "UIPanelButtonTemplate"))
    obj:SetupTextures()
    return obj
end

function PTGuiButton:OnAcquire()
    self.super.OnAcquire(self)
    self.ButtonStyle = "default"
    self.IsHovered = false
    self.IsPressed = false
    self:SetClickSound(_G.PlaySound, "GAMESPELLBUTTONMOUSEDOWN")
    self:UpdateVisuals()
end

function PTGuiButton:OnDispose()
    self.super.OnDispose(self)
    self.IsHovered = false
    self.IsPressed = false
    self.ButtonStyle = "default"
    self:SetText("")
    self:SetEnabled(true)
    self:SetUseDefaultTextures(false)
    self:UpdateVisuals()
end

function PTGuiButton:SetupTextures()
    local button = self:GetHandle()

    self.NormalTexture = button:GetNormalTexture()
    self.NormalTexture:SetTexture(nil)
    self.PushedTexture = button:GetPushedTexture()
    self.PushedTexture:SetTexture(nil)
    self.DisabledTexture = button:GetDisabledTexture()
    self.DisabledTexture:SetTexture(nil)
    self.HighlightTexture = button:GetHighlightTexture()
    self.HighlightTexture:SetTexture(nil)

    local origFS = (button.GetFontString and button:GetFontString()) or _G[button:GetName().."Text"]
    if origFS then
        origFS:SetText("")
        origFS:Hide()
    end
    self.OrigFontString = origFS

    local flatText = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(flatText, 11, PTGuiTheme.Colors.TEXT_PRIMARY, "OUTLINE")
    flatText:SetPoint("CENTER", button, "CENTER", 0, 0)
    flatText:SetJustifyH("CENTER")
    flatText:SetJustifyV("MIDDLE")
    self.FlatText = flatText

    self.ButtonText = ""
    self.ButtonStyle = "default"
    self.IsHovered = false
    self.IsPressed = false
    self.HasFlatBackdrop = false

    button:SetScript("OnEnter", function()
        self.IsHovered = true
        self:UpdateVisuals()
    end)

    button:SetScript("OnLeave", function()
        self.IsHovered = false
        self.IsPressed = false
        self:UpdateVisuals()
    end)

    button:SetScript("OnMouseDown", function()
        if button:IsEnabled() == 1 then
            self.IsPressed = true
            self:UpdateVisuals()
        end
    end)

    button:SetScript("OnMouseUp", function()
        self.IsPressed = false
        self:UpdateVisuals()
    end)

    local realEnable = button.Enable
    button.Enable = function(buttonSelf)
        realEnable(buttonSelf)
        self:UpdateVisuals()
    end

    local realDisable = button.Disable
    button.Disable = function(buttonSelf)
        realDisable(buttonSelf)
        self.IsPressed = false
        self:UpdateVisuals()
    end

    self:UpdateVisuals()
end

function PTGuiButton:UpdateVisuals()
    if self.UsingDefaultTextures then
        return
    end
    local button = self:GetHandle()
    local C = PTGuiTheme.Colors
    local enabled = button:IsEnabled() == 1
    local style = self.ButtonStyle or "default"

    local bg, border, textColor
    if not enabled then
        bg = C.BG_DISABLED
        border = C.BORDER_SUBTLE
        textColor = C.TEXT_DISABLED
    elseif self.IsPressed then
        if style == "danger" then
            bg = C.BG_CLOSE
            border = C.BORDER_DEFAULT
            textColor = C.TEXT_CLOSE
        else
            bg = C.BG_PRESSED
            border = C.BORDER_FOCUS
            textColor = C.ACCENT
        end
    elseif self.IsHovered then
        if style == "danger" then
            bg = C.BG_CLOSE_HOVER
            border = C.BORDER_DEFAULT
            textColor = C.TEXT_PRIMARY
        else
            bg = C.BG_HOVER
            border = C.BORDER_FOCUS
            textColor = C.ACCENT
        end
    else
        if style == "danger" then
            bg = C.BG_CLOSE
            border = C.BORDER_DEFAULT
            textColor = C.TEXT_CLOSE
        elseif style == "primary" then
            bg = C.BG_CONTROL
            border = C.BORDER_FOCUS
            textColor = C.TEXT_PRIMARY
        else
            bg = C.BG_CONTROL
            border = C.BORDER_DEFAULT
            textColor = C.TEXT_PRIMARY
        end
    end

    if not self.HasFlatBackdrop then
        PTGuiTheme.ApplyFlatBackdrop(button, bg, border)
        self.HasFlatBackdrop = true
    else
        button:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
        button:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
    end

    self.FlatText:SetTextColor(textColor[1], textColor[2], textColor[3])
    self.FlatText:ClearAllPoints()
    if enabled and self.IsPressed then
        self.FlatText:SetPoint("CENTER", button, "CENTER", 1, -1)
    else
        self.FlatText:SetPoint("CENTER", button, "CENTER", 0, 0)
    end
end

function PTGuiButton:SetButtonStyle(style)
    self.ButtonStyle = style or "default"
    self:UpdateVisuals()
    return self
end

function PTGuiButton:SetText(text)
    local localized = PTLocale.TranslateText(text)
    self.ButtonText = localized ~= nil and tostring(localized) or ""
    self.FlatText:SetText(self.ButtonText)
    if self.UsingDefaultTextures then
        self:GetHandle():SetText(self.ButtonText)
    end
    return self
end

function PTGuiButton:GetText()
    return self.ButtonText or ""
end

function PTGuiButton:SetUseDefaultTextures(useDefault)
    local button = self:GetHandle()
    if not useDefault and self.UsingDefaultTextures then
        self.UsingDefaultTextures = nil
        self.NormalTexture:SetTexture(nil)
        self.PushedTexture:SetTexture(nil)
        self.DisabledTexture:SetTexture(nil)
        self.HighlightTexture:SetTexture(nil)
        if self.OrigFontString then
            self.OrigFontString:SetText("")
            self.OrigFontString:Hide()
        end
        self.FlatText:Show()
        self.HasFlatBackdrop = false
        self:UpdateVisuals()
    elseif useDefault then
        self.UsingDefaultTextures = true
        self.HasFlatBackdrop = false
        button:SetBackdrop(nil)
        self.FlatText:Hide()
    end
    return self
end

function PTGuiButton:SetEnabled(enabled)
    (enabled and self.Enable or self.Disable)(self)
    return self
end

function PTGuiButton:SetScript(scriptName, script, noSelf)
    if scriptName ~= "OnClick" then
        return self.super.SetScript(self, scriptName, script, noSelf)
    end
    self:GetHandle():SetScript(scriptName, function()
        self:PlayClickSound()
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

function PTGuiButton:PlayClickSound()
    if self.ClickSoundFunc then
        self.ClickSoundFunc(self.ClickSoundName)
    end
end

function PTGuiButton:SetClickSound(soundFunc, soundName)
    self.ClickSoundFunc = soundFunc
    self.ClickSoundName = soundName
    return self
end

PTGuiLib.RegisterComponent(PTGuiButton)
