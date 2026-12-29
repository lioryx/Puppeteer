PTGuiEditbox = PTGuiComponent:Extend("editbox")
PTGuiEditbox:Import(true, "SetText", "SetMultiLine", "SetAutoFocus", "SetFocus", "ClearFocus", "SetNumeric", "SetJustifyH", "HighlightText")
PTGuiEditbox:Import(false, "GetText", "IsMultiLine", "IsAutoFocus", "IsNumeric")

function PTGuiEditbox:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("EditBox", self:GenerateName())
    obj:SetHandle(frame)

    local C = PTGuiTheme.Colors
    PTGuiTheme.ApplyFlatBackdrop(frame, C.BG_CONTROL, C.BORDER_DEFAULT)
    frame:SetFont(PTGuiTheme.GetFont(), 11, "")
    frame:SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
    frame:SetTextInsets(6, 6, 0, 0)
    frame:SetAutoFocus(false)

    obj.Enabled = true
    obj.FocusGainedHandler = nil
    obj.FocusGainedNoSelf = nil
    obj.FocusLostHandler = nil
    obj.FocusLostNoSelf = nil

    frame:SetScript("OnEditFocusGained", function()
        if not obj.Enabled then
            frame:ClearFocus()
            return
        end
        local focusBorder = PTGuiTheme.Colors.BORDER_FOCUS
        frame:SetBackdropBorderColor(focusBorder[1], focusBorder[2], focusBorder[3], focusBorder[4] or 1)
        if obj.FocusGainedHandler then
            if obj.FocusGainedNoSelf then
                obj.FocusGainedHandler()
            else
                obj.FocusGainedHandler(obj)
            end
        end
    end)

    frame:SetScript("OnEditFocusLost", function()
        local defBorder = obj.Enabled and PTGuiTheme.Colors.BORDER_DEFAULT or PTGuiTheme.Colors.BORDER_SUBTLE
        frame:SetBackdropBorderColor(defBorder[1], defBorder[2], defBorder[3], defBorder[4] or 1)
        if obj.FocusLostHandler then
            if obj.FocusLostNoSelf then
                obj.FocusLostHandler()
            else
                obj.FocusLostHandler(obj)
            end
        end
    end)

    frame:SetScript("OnEscapePressed", function()
        this:ClearFocus()
    end)

    return obj
end

function PTGuiEditbox:OnAcquire()
    self.super.OnAcquire(self)
    self:SetEnabled(true)
end

function PTGuiEditbox:OnDispose()
    self.FocusGainedHandler = nil
    self.FocusGainedNoSelf = nil
    self.FocusLostHandler = nil
    self.FocusLostNoSelf = nil
    self.Enabled = true

    self.super.OnDispose(self)

    local C = PTGuiTheme.Colors
    self:GetHandle():SetBackdropColor(C.BG_CONTROL[1], C.BG_CONTROL[2], C.BG_CONTROL[3], C.BG_CONTROL[4] or 1)
    self:GetHandle():SetBackdropBorderColor(C.BORDER_DEFAULT[1], C.BORDER_DEFAULT[2], C.BORDER_DEFAULT[3], C.BORDER_DEFAULT[4] or 1)
    self:GetHandle():SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
    self:SetText("")
    self:SetMultiLine(false)
    self:SetAutoFocus(false)
    self:SetNumeric(false)
    self:SetJustifyH("LEFT")
    self:GetHandle():SetScript("OnTextChanged", nil)
    self:GetHandle():SetScript("OnEnterPressed", nil)
    self:GetHandle():SetScript("OnTabPressed", nil)
    self:GetHandle():SetScript("OnEscapePressed", function()
        this:ClearFocus()
    end)
end

function PTGuiEditbox:SetEnabled(enabled)
    self.Enabled = enabled and true or false
    local frame = self:GetHandle()
    local C = PTGuiTheme.Colors
    if self.Enabled then
        frame:SetBackdropColor(C.BG_CONTROL[1], C.BG_CONTROL[2], C.BG_CONTROL[3], C.BG_CONTROL[4] or 1)
        frame:SetBackdropBorderColor(C.BORDER_DEFAULT[1], C.BORDER_DEFAULT[2], C.BORDER_DEFAULT[3], C.BORDER_DEFAULT[4] or 1)
        frame:SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
    else
        frame:ClearFocus()
        frame:SetBackdropColor(C.BG_DISABLED[1], C.BG_DISABLED[2], C.BG_DISABLED[3], C.BG_DISABLED[4] or 0.75)
        frame:SetBackdropBorderColor(C.BORDER_SUBTLE[1], C.BORDER_SUBTLE[2], C.BORDER_SUBTLE[3], C.BORDER_SUBTLE[4] or 0.9)
        frame:SetTextColor(C.TEXT_DISABLED[1], C.TEXT_DISABLED[2], C.TEXT_DISABLED[3])
    end
    return self
end

function PTGuiEditbox:Enable()
    return self:SetEnabled(true)
end

function PTGuiEditbox:Disable()
    return self:SetEnabled(false)
end

function PTGuiEditbox:IsEnabled()
    return self.Enabled and 1 or nil
end

function PTGuiEditbox:SetScript(scriptName, script, noSelf)
    if scriptName == "OnEditFocusGained" then
        self.FocusGainedHandler = script
        self.FocusGainedNoSelf = noSelf
        return self
    elseif scriptName == "OnEditFocusLost" then
        self.FocusLostHandler = script
        self.FocusLostNoSelf = noSelf
        return self
    end
    return self.super.SetScript(self, scriptName, script, noSelf)
end

function PTGuiEditbox:HookScript(scriptName, script)
    if scriptName == "OnEditFocusGained" then
        local prev = self.FocusGainedHandler
        local prevNoSelf = self.FocusGainedNoSelf
        self.FocusGainedHandler = function(s)
            if prev then
                if prevNoSelf then prev() else prev(s) end
            end
            if script then
                script(s)
            end
        end
        self.FocusGainedNoSelf = nil
        return self
    elseif scriptName == "OnEditFocusLost" then
        local prev = self.FocusLostHandler
        local prevNoSelf = self.FocusLostNoSelf
        self.FocusLostHandler = function(s)
            if prev then
                if prevNoSelf then prev() else prev(s) end
            end
            if script then
                script(s)
            end
        end
        self.FocusLostNoSelf = nil
        return self
    end
    return self.super.HookScript(self, scriptName, script)
end

PTGuiLib.RegisterComponent(PTGuiEditbox)
