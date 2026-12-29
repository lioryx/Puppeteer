PTGuiText = PTGuiComponent:Extend("text")
PTGuiText:Import(true, "SetText", "SetFont", "SetNonSpaceWrap", "SetJustifyH", "SetJustifyV", "SetTextColor")
PTGuiText:Import(false, "GetText", "GetFont", "GetStringWidth", "CanNonSpaceWrap", "GetJustifyH", "GetJustifyV", "GetTextColor")

-- Localize all display text. Non-string values pass through unchanged, and on English clients
-- (or untranslated strings) this is a no-op that returns the original text.
local importedSetText = PTGuiText.SetText
function PTGuiText:SetText(text)
    return importedSetText(self, PTLocale.TranslateText(text))
end

function PTGuiText:New()
    local obj = setmetatable({}, self)
    local container = PTGuiLib.Get("container")
    obj:AddComponent("container", container)
    obj:SetHandle(container:GetHandle():CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    local C = PTGuiTheme.Colors
    obj:SetFont(PTGuiTheme.GetFont(), 12)
    obj:SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
    container:GetHandle():SetAllPoints(obj:GetHandle())
    return obj
end

function PTGuiText:OnAcquire()
    self.super.OnAcquire(self)
end

function PTGuiText:OnDispose()
    self.super.OnDispose(self)

    local C = PTGuiTheme.Colors
    self:SetText("")
    self:SetFont(PTGuiTheme.GetFont(), 12)
    self:SetJustifyH("CENTER")
    self:SetJustifyV("MIDDLE")
    self:SetNonSpaceWrap(false)
    self:SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
end

function PTGuiText:GetContainer()
    return self:GetComponent("container")
end

function PTGuiText:SetBackground(params)
    return self:GetContainer():SetBackground(params)
end

function PTGuiText:Show()
    self:GetContainer():Show()
    return self
end

function PTGuiText:Hide()
    self:GetContainer():Hide()
    return self
end

function PTGuiText:IsShown()
    return self:GetContainer():IsShown()
end

function PTGuiText:SetParent(frame)
    self:GetContainer():SetParent(frame)
    return self
end

function PTGuiText:SetFontSize(size)
    local fontName, _, flags = self:GetFont()
    self:SetFont(fontName or PTGuiTheme.GetFont(), size, flags)
    return self
end

function PTGuiText:SetFontFlags(flags)
    local fontName, size = self:GetFont()
    self:SetFont(fontName or PTGuiTheme.GetFont(), size or 12, flags)
    return self
end

PTGuiLib.RegisterComponent(PTGuiText)
