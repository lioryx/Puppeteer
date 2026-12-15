PTGuiTabComponent = PTGuiComponent:Extend("tab_component")

PTGuiTabComponent.TabPosition = "TOP"
PTGuiTabComponent.TabOffsetX = 0
PTGuiTabComponent.TabOffsetY = 0
PTGuiTabComponent.TabStyle = "sub"
PTGuiTabComponent.TabHeight = 26
PTGuiTabComponent.TabGap = 6
PTGuiTabComponent.TabMinWidth = 74
PTGuiTabComponent.TabFontSize = 11
PTGuiTabComponent.ContentInsets = {left = 0, right = 0, top = 32, bottom = 0}

function PTGuiTabComponent:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName())
    obj:SetHandle(frame)
    obj.Tabs = {}
    obj.SelectedTabIndex = 1
    obj.ContentInsets = {
        left = self.ContentInsets.left,
        right = self.ContentInsets.right,
        top = self.ContentInsets.top,
        bottom = self.ContentInsets.bottom
    }
    obj:RegisterSizeListener()
    return obj
end

function PTGuiTabComponent:RegisterSizeListener()
    self:SetScript("OnSizeChanged", function()
        self:PositionTabs()
    end, true)
end

function PTGuiTabComponent:SetTabStyle(style)
    if style == "primary" then
        self.TabStyle = "primary"
        self.TabHeight = 28
        self.TabGap = 6
        self.TabMinWidth = 88
        self.TabFontSize = 12
        self.TabPosition = "TOP"
        self.TabOffsetX = 12
        self.TabOffsetY = -42
        self.ContentInsets = {left = 12, right = 12, top = 78, bottom = 12}
    else
        self.TabStyle = "sub"
        self.TabHeight = 26
        self.TabGap = 6
        self.TabMinWidth = 74
        self.TabFontSize = 11
        self.TabPosition = "TOP"
        self.TabOffsetX = 0
        self.TabOffsetY = 0
        self.ContentInsets = {left = 0, right = 0, top = 32, bottom = 0}
    end
    if self:IsInstance() then
        self:ApplyContentInsets()
        self:PositionTabs()
    end
    return self
end

function PTGuiTabComponent:SetContentInsets(left, right, top, bottom)
    self.ContentInsets = {
        left = left or 0,
        right = right or 0,
        top = top or 0,
        bottom = bottom or 0
    }
    if self:IsInstance() then
        self:ApplyContentInsets()
    end
    return self
end

function PTGuiTabComponent:ApplyContentInsets()
    local insets = self.ContentInsets
    local handle = self:GetHandle()
    for _, tabInfo in ipairs(self.Tabs) do
        local root = tabInfo.root
        root:ClearAllPoints()
        root:SetPoint("TOPLEFT", handle, "TOPLEFT", insets.left, -insets.top)
        root:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -insets.right, insets.bottom)
    end
end

function PTGuiTabComponent:UpdateTabVisual(index)
    local tabInfo = self.Tabs[index]
    if not tabInfo then
        return
    end
    local tab = tabInfo.tab
    local C = PTGuiTheme.Colors
    if index == self.SelectedTabIndex then
        tab:SetBackdropColor(C.BG_TAB_ACTIVE[1], C.BG_TAB_ACTIVE[2], C.BG_TAB_ACTIVE[3], C.BG_TAB_ACTIVE[4] or 1)
        tab:SetBackdropBorderColor(C.BORDER_DEFAULT[1], C.BORDER_DEFAULT[2], C.BORDER_DEFAULT[3], C.BORDER_DEFAULT[4] or 1)
        tab.text:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        tab.underline:Show()
    else
        tab:SetBackdropColor(C.BG_TOOLBAR[1], C.BG_TOOLBAR[2], C.BG_TOOLBAR[3], C.BG_TOOLBAR[4] or 1)
        tab:SetBackdropBorderColor(C.BORDER_SUBTLE[1], C.BORDER_SUBTLE[2], C.BORDER_SUBTLE[3], C.BORDER_SUBTLE[4] or 1)
        tab.text:SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        tab.underline:Hide()
    end
end

function PTGuiTabComponent:CreateTab(name, useScrollFrame)
    local tabIndex = self:GetTabCount() + 1
    local tabLabel = "Tab"..tabIndex
    local handle = self:GetHandle()
    local insets = self.ContentInsets
    local container
    local scrollFrame
    if not useScrollFrame then
        container = PTGuiContainer:New("$parent"..tabLabel.."Container", handle)
        container:ClearAllPoints()
        container:SetPoint("TOPLEFT", handle, "TOPLEFT", insets.left, -insets.top)
        container:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -insets.right, insets.bottom)
        container:Hide()
    else
        scrollFrame = PTGuiLib.Get("scroll_frame", handle)
        scrollFrame:ClearAllPoints()
        scrollFrame:SetPoint("TOPLEFT", handle, "TOPLEFT", insets.left, -insets.top)
        scrollFrame:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", -insets.right, insets.bottom)
        scrollFrame:Hide()
        container = scrollFrame:GetComponent("content")
    end
    self:AddComponent(tabLabel, container)
    self:SetPrimary()

    local C = PTGuiTheme.Colors
    local tab = CreateFrame("Button", "$parent"..tabLabel, handle)
    tab:SetHeight(self.TabHeight)
    PTGuiTheme.ApplyFlatBackdrop(tab, C.BG_TOOLBAR, C.BORDER_SUBTLE)

    local text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(text, self.TabFontSize, C.TEXT_MUTED, "OUTLINE")
    text:SetPoint("CENTER", tab, "CENTER", 0, 1)
    text:SetText(PTLocale.TranslateText(name))
    tab.text = text

    local underline = tab:CreateTexture(nil, "OVERLAY")
    underline:SetTexture(PTGuiTheme.WHITE8X8)
    underline:SetHeight(2)
    underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 1, 1)
    underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -1, 1)
    underline:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 1)
    underline:Hide()
    tab.underline = underline

    local tabWidth = math.max((text:GetStringWidth() or 0) + 28, self.TabMinWidth)
    tab:SetWidth(tabWidth)
    tab:RegisterForClicks("LeftButtonUp")

    tab:SetScript("OnEnter", function()
        if self.SelectedTabIndex ~= tabIndex then
            tab:SetBackdropColor(C.BG_TAB_HOVER[1], C.BG_TAB_HOVER[2], C.BG_TAB_HOVER[3], C.BG_TAB_HOVER[4] or 1)
        end
    end)

    tab:SetScript("OnLeave", function()
        self:UpdateTabVisual(tabIndex)
    end)

    tab:SetScript("OnClick", function()
        self:SetSelectedTab(tabIndex)
        self:PlayTabSound()
    end)

    local tabInfo = {
        tab = tab,
        container = container,
        scrollFrame = scrollFrame,
        root = scrollFrame or container,
        name = name
    }
    table.insert(self.Tabs, tabInfo)
    self:UpdateTabCount()
    self:PositionTabs()
    return container, scrollFrame
end

function PTGuiTabComponent:GetTabCount()
    return table.getn(self.Tabs)
end

function PTGuiTabComponent:GetTab(indexOrName)
    if type(indexOrName) == "string" then
        for _, tab in ipairs(self.Tabs) do
            if tab.name == indexOrName then
                return tab
            end
        end
    end
    return self.Tabs[indexOrName]
end

function PTGuiTabComponent:GetTabContainer(indexOrName)
    local tab = self:GetTab(indexOrName)
    return tab and tab.container or nil
end

function PTGuiTabComponent:GetTabFrame(indexOrName)
    local container = self:GetTabContainer(indexOrName)
    return container and container:GetHandle() or nil
end

function PTGuiTabComponent:GetSelectedTab()
    return self:GetTabContainer(self.SelectedTabIndex)
end

function PTGuiTabComponent:GetSelectedTabIndex()
    return self.SelectedTabIndex
end

function PTGuiTabComponent:UpdateTabCount()
    self:SetSelectedTab(1)
end

function PTGuiTabComponent:SetSelectedTab(index)
    if type(index) == "string" then
        for i, tabInfo in ipairs(self.Tabs) do
            if tabInfo.name == index then
                index = i
                break
            end
        end
    end
    PTGuiTheme.HideAllPopups()
    PTGuiComponent.HideInfoTooltip()
    self.SelectedTabIndex = index
    for i, tabInfo in ipairs(self.Tabs) do
        self:UpdateTabVisual(i)
        if i == index then
            tabInfo.root:Show()
        else
            tabInfo.root:Hide()
        end
    end
end

function PTGuiTabComponent:PlayTabSound()
    PlaySoundFile("Sound\\Interface\\uCharacterSheetTab.wav")
end

function PTGuiTabComponent:PositionTabs()
    local handle = self:GetHandle()
    local availWidth = (self:GetWidth() or 0) - (self.TabOffsetX or 0) * 2
    local gap = self.TabGap or 6
    local tabH = self.TabHeight or 26
    local usedSpace = 0
    local row = 0
    local col = 0

    for i, tabInfo in ipairs(self.Tabs) do
        local tab = tabInfo.tab
        local tabWidth = tab:GetWidth() or self.TabMinWidth
        tab:ClearAllPoints()

        if col > 0 and availWidth > 0 and (usedSpace + gap + tabWidth) > availWidth then
            row = row + 1
            col = 0
            usedSpace = 0
        end

        if col > 0 then
            tab:SetPoint("LEFT", self.Tabs[i - 1].tab, "RIGHT", gap, 0)
            usedSpace = usedSpace + gap + tabWidth
        else
            local yOffset = (self.TabOffsetY or 0) - row * (tabH + gap)
            tab:SetPoint("TOPLEFT", handle, "TOPLEFT", self.TabOffsetX or 0, yOffset)
            usedSpace = tabWidth
        end
        col = col + 1
    end
end

function PTGuiTabComponent:SetTabPosition(pos, xOffset, yOffset)
    self.TabPosition = pos
    self.TabOffsetX = xOffset or 0
    self.TabOffsetY = yOffset or 0
    if self:IsInstance() then
        self:PositionTabs()
    end
    return self
end
