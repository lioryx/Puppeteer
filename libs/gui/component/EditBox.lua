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

    obj.FocusGainedHandler = nil
    obj.FocusGainedNoSelf = nil
    obj.FocusLostHandler = nil
    obj.FocusLostNoSelf = nil

    frame:SetScript("OnEditFocusGained", function()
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
        local defBorder = PTGuiTheme.Colors.BORDER_DEFAULT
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

function PTGuiEditbox:OnDispose()
    self.FocusGainedHandler = nil
    self.FocusGainedNoSelf = nil
    self.FocusLostHandler = nil
    self.FocusLostNoSelf = nil

    self.super.OnDispose(self)

    local C = PTGuiTheme.Colors
    self:GetHandle():SetBackdropBorderColor(C.BORDER_DEFAULT[1], C.BORDER_DEFAULT[2], C.BORDER_DEFAULT[3], C.BORDER_DEFAULT[4] or 1)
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
