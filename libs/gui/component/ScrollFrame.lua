PTGuiScrollFrame = PTGuiComponent:Extend("scroll_frame")
local _G = getfenv(0)

PTGuiScrollFrame.ApplyScrollbarPadding = true
PTGuiScrollFrame.SCROLL_STEP = 36
PTGuiScrollFrame.SCROLLBAR_PADDING = 14

function PTGuiScrollFrame:New(content)
    local obj = setmetatable({}, self)
    local scrollFrame = CreateFrame("ScrollFrame", self:GenerateName())
    scrollFrame:EnableMouse(true)
    scrollFrame:EnableMouseWheel(true)

    if content then
        content:GetHandle():SetParent(scrollFrame)
    else
        content = PTGuiLib.Get("container", scrollFrame)
    end
    local contentHandle = content:GetHandle()
    contentHandle:EnableMouseWheel(true)
    scrollFrame:SetScrollChild(contentHandle)

    obj:SetHandle(scrollFrame)
    obj:AddComponent("content", content)
    obj:SetPrimary()
    obj.ContentHeight = nil
    obj:SetupScrollbar()

    local function onMouseWheel()
        local _, maxV = obj.ScrollBar:GetMinMaxValues()
        maxV = maxV or 0
        if maxV <= 0 then
            return
        end
        local current = scrollFrame:GetVerticalScroll() or 0
        local nextVal = current - (arg1 or 0) * obj.SCROLL_STEP
        if nextVal < 0 then
            nextVal = 0
        elseif nextVal > maxV then
            nextVal = maxV
        end
        obj.ScrollBar:SetValue(nextVal)
        scrollFrame:SetVerticalScroll(nextVal)
    end

    scrollFrame:SetScript("OnMouseWheel", onMouseWheel)
    contentHandle:SetScript("OnMouseWheel", onMouseWheel)

    scrollFrame:SetScript("OnScrollRangeChanged", function()
        obj:UpdateScrollRange(true)
    end)

    scrollFrame:SetScript("OnSizeChanged", function()
        local pad = obj.ApplyScrollbarPadding and obj.SCROLLBAR_PADDING or 0
        obj:GetHandle():SetScrollChild(obj:GetContainer())
        obj:GetContainer():SetWidth(math.max(this:GetWidth() - pad, 0))
        obj:GetContainer():SetHeight(obj.ContentHeight or this:GetHeight())
        obj:UpdateScrollRange()
    end)

    return obj
end

function PTGuiScrollFrame:OnDispose()
    self.ContentHeight = nil
    self.ApplyScrollbarPadding = true
    local scrollFrame = self:GetHandle()
    scrollFrame:SetVerticalScroll(0)
    if self.ScrollBar then
        self.ScrollBar:SetMinMaxValues(0, 0)
        self.ScrollBar:SetValue(0)
        self.ScrollBar:SetAlpha(0.25)
    end
    self.super.OnDispose(self)
end

function PTGuiScrollFrame:SetParent(parent)
    self.super.SetParent(self, parent)
    self:GetHandle():SetScrollChild(self:GetContainer())
    return self
end

function PTGuiScrollFrame:GetContainer()
    return self:GetComponent("content"):GetHandle()
end

function PTGuiScrollFrame:GetAnchor()
    return self:GetComponent("content"):GetHandle()
end

function PTGuiScrollFrame:SetWidth(width)
    self.super.SetWidth(self, width)
    return self
end

function PTGuiScrollFrame:SetHeight(height)
    self.super.SetHeight(self, height)
    return self
end

function PTGuiScrollFrame:SetApplyScrollbarPadding(applyPadding)
    self.ApplyScrollbarPadding = applyPadding
    return self
end

function PTGuiScrollFrame:SetContentHeight(height)
    self.ContentHeight = height
    if height then
        self:GetContainer():SetHeight(height)
    end
    self:UpdateScrollRange()
    return self
end

function PTGuiScrollFrame:UpdateScrollRange(skipUpdateRect)
    local scrollFrame = self:GetHandle()
    if not skipUpdateRect then
        scrollFrame:UpdateScrollChildRect()
    end
    local maxScroll
    if self.ContentHeight then
        maxScroll = self.ContentHeight - (scrollFrame:GetHeight() or 0)
    else
        maxScroll = scrollFrame:GetVerticalScrollRange() or 0
    end
    if maxScroll < 0 then
        maxScroll = 0
    end

    local scrollBar = self.ScrollBar
    scrollBar:SetMinMaxValues(0, maxScroll)

    local current = scrollFrame:GetVerticalScroll() or 0
    if current < 0 then
        current = 0
    elseif current > maxScroll then
        current = maxScroll
    end
    scrollFrame:SetVerticalScroll(current)
    scrollBar:SetValue(current)

    if maxScroll <= 0 then
        scrollBar:SetAlpha(0.25)
    else
        scrollBar:SetAlpha(1)
    end
    return self
end

function PTGuiScrollFrame:UpdateScrollChildRect()
    self:GetHandle():UpdateScrollChildRect()
    self:UpdateScrollRange(true)
    return self
end

function PTGuiScrollFrame:FixNextUpdate()
    PTUtil.RunLater(function()
        local pad = self.ApplyScrollbarPadding and self.SCROLLBAR_PADDING or 0
        self:GetHandle():SetScrollChild(self:GetContainer())
        self:GetContainer():SetWidth(math.max(self:GetWidth() - pad, 0))
        self:GetContainer():SetHeight(self.ContentHeight or self:GetHeight())
        self:UpdateScrollRange()
    end)
end

function PTGuiScrollFrame:SetupScrollbar()
    local scrollFrame = self:GetHandle()
    local C = PTGuiTheme.Colors
    local scrollBarName = scrollFrame:GetName().."ScrollBar"
    local scrollBar = CreateFrame("Slider", scrollBarName, scrollFrame)
    _G[scrollBarName] = scrollBar

    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetWidth(10)
    scrollBar:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", -2, -2)
    scrollBar:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", -2, 2)
    scrollBar:SetMinMaxValues(0, 0)
    scrollBar:SetValueStep(1)
    scrollBar:SetValue(0)
    scrollBar:SetAlpha(0.25)

    local track = scrollBar:CreateTexture(nil, "BACKGROUND")
    track:SetTexture(PTGuiTheme.WHITE8X8)
    track:SetAllPoints()
    track:SetVertexColor(C.SCROLL_TRACK[1], C.SCROLL_TRACK[2], C.SCROLL_TRACK[3], C.SCROLL_TRACK[4] or 0.95)

    scrollBar:SetThumbTexture(PTGuiTheme.WHITE8X8)
    local thumb = scrollBar:GetThumbTexture()
    if thumb then
        thumb:SetWidth(8)
        thumb:SetHeight(34)
        thumb:SetVertexColor(C.THUMB[1], C.THUMB[2], C.THUMB[3], C.THUMB[4] or 0.95)
    end

    scrollBar:SetScript("OnValueChanged", function()
        scrollFrame:SetVerticalScroll(arg1 or 0)
    end)

    self.ScrollBar = scrollBar
end

PTGuiLib.RegisterComponent(PTGuiScrollFrame)
