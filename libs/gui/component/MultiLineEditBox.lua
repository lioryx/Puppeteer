PTGuiMultiLineEditBox = PTGuiComponent:Extend("multi_line_editbox")
PTGuiMultiLineEditBox:Import(true, "SetText", "SetMultiLine", "SetAutoFocus", "SetFocus", "ClearFocus", "HighlightText")
PTGuiMultiLineEditBox:Import(false, "GetText", "IsMultiLine", "IsAutoFocus")
PTGuiMultiLineEditBox:ImportComponent("scroll_frame", true, "Show", "Hide", "ClearAllPoints")

function PTGuiMultiLineEditBox:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("EditBox", self:GenerateName(), nil)
    obj:SetHandle(frame)

    local C = PTGuiTheme.Colors
    frame:SetFont(PTGuiTheme.GetFont(), 11, "")
    frame:SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
    frame:SetTextInsets(6, 6, 6, 6)
    obj:SetAutoFocus(false)
    obj:SetMultiLine(true)

    local scrollFrame = PTGuiScrollFrame:New(obj)
    frame:SetPoint("TOPLEFT", 0, 0)
    obj:AddComponent("scroll_frame", scrollFrame)
    obj:SetPrimary()

    scrollFrame:GetHandle():SetScript("OnMouseDown", function()
        frame:SetFocus()
    end)

    obj:SetScript("OnTextChanged", function()
        local parentScroll = this:GetParent()
        local scrollBar = getglobal(parentScroll:GetName().."ScrollBar")
        scrollFrame:UpdateScrollChildRect()

        if scrollBar then
            local _, max = scrollBar:GetMinMaxValues()
            scrollBar.prevMaxValue = scrollBar.prevMaxValue or max

            if math.abs(scrollBar.prevMaxValue - scrollBar:GetValue()) <= 1 then
                scrollBar:SetValue(max)
            end
            if max ~= scrollBar.prevMaxValue then
                scrollBar.prevMaxValue = max
            end
        end
    end, true)

    obj:SetScript("OnEscapePressed", function()
        this:ClearFocus()
    end, true)
    return obj
end

function PTGuiMultiLineEditBox:OnDispose()
    self.super.OnDispose(self)

    self:SetText("")
    self:SetAutoFocus(false)
end

function PTGuiMultiLineEditBox:GetScrollFrame()
    return self:GetComponent("scroll_frame")
end

function PTGuiMultiLineEditBox:SetParent(obj)
    self:GetScrollFrame():SetParent(obj)
    return self
end

function PTGuiMultiLineEditBox:SetWidth(width)
    self:GetScrollFrame():GetHandle():SetWidth(width)
    return self
end

function PTGuiMultiLineEditBox:SetHeight(height)
    self:GetScrollFrame():GetHandle():SetHeight(height)
    return self
end

function PTGuiMultiLineEditBox:SetPoint(point, relativeFrame, relativePoint, xOffset, yOffset)
    if type(relativeFrame) == "table" and relativeFrame.IsPuppeteerGui then
        relativeFrame = relativeFrame:GetAnchor()
    end
    self:GetScrollFrame():SetPoint(point, relativeFrame, relativePoint, xOffset, yOffset)
    return self
end

PTGuiLib.RegisterComponent(PTGuiMultiLineEditBox)
