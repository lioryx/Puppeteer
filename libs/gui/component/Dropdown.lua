-- Flat Cat2 dropdown & context menu component:
-- - When parent is any non-UIParent frame (form dropdown), renders as a flat Cat2 button with
--   a scrollable flat dark popup menu.
-- - When parent is UIParent (or nil), renders as a flat Cat2 context menu (supporting dynamic
--   options, titles, dividers, checkmarks, tooltips, scrolling, and level-2 cascading submenus).

PTGuiDropdown = PTGuiComponent:Extend("dropdown")
local _G = getfenv(0)
local compost = AceLibrary("Compost-2.0")

PTGuiDropdown.Options = nil

-- Shared flat popup menu + level-2 submenu + click-catcher
local FLAT_MAX_VISIBLE = 12
local FLAT_ROW_HEIGHT = 22
local FLAT_SEP_HEIGHT = 9

local flatCatcher
local flatMenu
local flatSubMenu
local flatMeasureFS
local flatScrollThumb
local flatRows = {}
local flatSubRows = {}
local activeFlatDropdown = nil
local activeFlatOptions = nil
local activeFlatSubOptions = nil
local activeFlatSubOwnerRow = nil
local activeFlatAnchor = nil
local activeFlatOffsetX = 0
local activeFlatOffsetY = 0
local flatScrollOffset = 0

local function isSeparatorOption(option)
    return option and option.disabled and (not option.text or option.text == "")
end

local function isTitleOption(option)
    return option and (option.isTitle or (option.disabled and option.text and option.text ~= ""))
end

local function hideFlatSubMenu()
    if flatSubMenu and flatSubMenu:IsShown() then
        flatSubMenu:Hide()
    end
    activeFlatSubOptions = nil
    activeFlatSubOwnerRow = nil
end

local function hideFlatPopup()
    hideFlatSubMenu()
    if flatMenu and flatMenu:IsShown() then
        flatMenu:Hide()
    end
    if flatCatcher and flatCatcher:IsShown() then
        flatCatcher:Hide()
    end
    activeFlatDropdown = nil
    activeFlatOptions = nil
    activeFlatAnchor = nil
    activeFlatOffsetX = 0
    activeFlatOffsetY = 0
    PTGuiComponent.HideInfoTooltip()
end

local function showOptionTooltip(owner, option)
    if not option then
        return
    end
    if option.tooltipTitle or option.tooltipText then
        local lines = {}
        if option.tooltipTitle and option.tooltipTitle ~= "" then
            table.insert(lines, option.tooltipTitle)
        end
        if option.tooltipText and option.tooltipText ~= "" then
            table.insert(lines, option.tooltipText)
        end
        if table.getn(lines) > 0 then
            PTGuiComponent.ShowInfoTooltip(owner, lines)
        end
    end
end

local function measureOptionsWidth(list, minWidth, hasCheckColumn, hasArrowColumn)
    local maxTextWidth = 0
    for _, option in ipairs(list) do
        if not isSeparatorOption(option) then
            local label = type(option.text) == "string" and PTLocale.TranslateText(option.text) or tostring(option.text or "")
            flatMeasureFS:SetText(label)
            local w = flatMeasureFS:GetStringWidth() or 0
            if w > maxTextWidth then
                maxTextWidth = w
            end
        end
    end
    local extra = (hasCheckColumn and 22 or 16) + (hasArrowColumn and 16 or 8)
    return math.max(minWidth or 110, math.min(320, maxTextWidth + extra + 8))
end

local function analyzeOptionsColumns(list)
    local hasCheck = false
    local hasArrow = false
    for _, option in ipairs(list) do
        if not isSeparatorOption(option) then
            if not option.notCheckable and not isTitleOption(option) then
                hasCheck = true
            end
            if option.children and table.getn(option.children) > 0 then
                hasArrow = true
            end
        end
    end
    return hasCheck, hasArrow
end

local function configureMenuRow(row, option, rowWidth, yPos, hasCheckColumn)
    local C = PTGuiTheme.Colors
    row.option = option
    row:SetWidth(rowWidth)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", row:GetParent(), "TOPLEFT", 1, yPos)
    row.highlight:Hide()

    if isSeparatorOption(option) then
        row:SetHeight(FLAT_SEP_HEIGHT)
        row.separator:Show()
        row.checkDot:Hide()
        row.text:Hide()
        row.arrow:Hide()
        row:Show()
        return FLAT_SEP_HEIGHT
    end

    row:SetHeight(FLAT_ROW_HEIGHT)
    row.separator:Hide()
    row.text:Show()

    local displayText = ""
    if type(option.text) == "string" then
        displayText = PTLocale.TranslateText(option.text)
    elseif option.text ~= nil then
        displayText = tostring(option.text)
    end
    local fontSize = option.textHeight and math.max(10, math.min(13, option.textHeight)) or 11
    PTGuiTheme.ApplyFont(row.text, fontSize, nil, "OUTLINE")
    row.text:SetText(displayText)

    local hasChildren = option.children and table.getn(option.children) > 0
    if hasChildren then
        row.arrow:Show()
    else
        row.arrow:Hide()
    end

    local leftInset = (hasCheckColumn and not option.notCheckable and not isTitleOption(option)) and 16 or 8
    local rightInset = hasChildren and -18 or -8
    row.text:ClearAllPoints()
    row.text:SetPoint("LEFT", row, "LEFT", leftInset, 0)
    row.text:SetPoint("RIGHT", row, "RIGHT", rightInset, 0)

    if option.checked and not option.notCheckable and not isTitleOption(option) then
        row.checkDot:Show()
    else
        row.checkDot:Hide()
    end

    if option.isTitle then
        row.text:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    elseif option.disabled then
        row.text:SetTextColor(C.TEXT_DISABLED[1], C.TEXT_DISABLED[2], C.TEXT_DISABLED[3])
    elseif option.checked and not option.notCheckable then
        row.text:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    else
        row.text:SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
    end

    row:Show()
    return FLAT_ROW_HEIGHT
end

local function openFlatSubMenu(ownerRow, children)
    if not flatSubMenu or not children or table.getn(children) == 0 then
        hideFlatSubMenu()
        return
    end
    local dd = activeFlatDropdown
    for _, option in ipairs(children) do
        if option.initFunc then
            option:initFunc(dd)
        end
    end
    activeFlatSubOptions = children
    activeFlatSubOwnerRow = ownerRow

    local count = table.getn(children)
    local visible = count
    if visible > FLAT_MAX_VISIBLE then
        visible = FLAT_MAX_VISIBLE
    end

    local hasCheck, hasArrow = analyzeOptionsColumns(children)
    local subWidth = measureOptionsWidth(children, 110, hasCheck, hasArrow)
    flatSubMenu:SetWidth(subWidth)

    local rowWidth = subWidth - 2
    local yPos = -2
    local totalH = 4
    for i = 1, visible do
        local row = flatSubRows[i]
        local h = configureMenuRow(row, children[i], rowWidth, yPos, hasCheck)
        yPos = yPos - h
        totalH = totalH + h
    end
    for i = visible + 1, table.getn(flatSubRows) do
        flatSubRows[i].option = nil
        flatSubRows[i]:Hide()
    end
    flatSubMenu:SetHeight(totalH)

    flatSubMenu:ClearAllPoints()
    local screenW = UIParent and UIParent:GetWidth() or 1024
    local menuRight = flatMenu:GetRight()
    if menuRight and (menuRight + subWidth + 4) > screenW then
        flatSubMenu:SetPoint("TOPRIGHT", ownerRow, "TOPLEFT", -2, 2)
    else
        flatSubMenu:SetPoint("TOPLEFT", ownerRow, "TOPRIGHT", 2, 2)
    end
    flatSubMenu:Show()
end

local function refreshFlatPopupRows()
    if not flatMenu or not activeFlatOptions then
        return
    end
    hideFlatSubMenu()
    local list = activeFlatOptions
    local count = table.getn(list)
    local visible = count
    if visible > FLAT_MAX_VISIBLE then
        visible = FLAT_MAX_VISIBLE
    end
    local maxScroll = count - visible
    if maxScroll < 0 then
        maxScroll = 0
    end
    if flatScrollOffset > maxScroll then
        flatScrollOffset = maxScroll
    end
    if flatScrollOffset < 0 then
        flatScrollOffset = 0
    end

    local hasCheck = analyzeOptionsColumns(list)
    local menuWidth = flatMenu:GetWidth()
    local rowWidth = menuWidth - (maxScroll > 0 and 8 or 2)
    local yPos = -2
    local totalH = 4

    for i = 1, visible do
        local row = flatRows[i]
        local optIndex = flatScrollOffset + i
        local option = list[optIndex]
        if option then
            local h = configureMenuRow(row, option, rowWidth, yPos, hasCheck)
            yPos = yPos - h
            totalH = totalH + h
        else
            row.option = nil
            row:Hide()
        end
    end

    for i = visible + 1, table.getn(flatRows) do
        flatRows[i].option = nil
        flatRows[i]:Hide()
    end

    flatMenu:SetHeight(totalH)

    if maxScroll > 0 then
        local trackH = math.max(20, totalH - 8)
        local thumbH = math.max(18, math.floor(trackH * (visible / count)))
        local travel = trackH - thumbH
        local offsetY = 0
        if travel > 0 then
            offsetY = math.floor(travel * (flatScrollOffset / maxScroll))
        end
        flatScrollThumb:SetHeight(thumbH)
        flatScrollThumb:ClearAllPoints()
        flatScrollThumb:SetPoint("TOPRIGHT", flatMenu, "TOPRIGHT", -2, -4 - offsetY)
        flatScrollThumb:Show()
    else
        flatScrollThumb:Hide()
    end
end

local function scrollFlatPopup(delta)
    if not activeFlatOptions then
        return
    end
    local count = table.getn(activeFlatOptions)
    local visible = count
    if visible > FLAT_MAX_VISIBLE then
        visible = FLAT_MAX_VISIBLE
    end
    local maxScroll = count - visible
    if maxScroll <= 0 then
        return
    end
    -- Wheel down gives arg1 = -1 -> advance down list (increase offset)
    flatScrollOffset = flatScrollOffset - (delta or 0)
    if flatScrollOffset < 0 then
        flatScrollOffset = 0
    elseif flatScrollOffset > maxScroll then
        flatScrollOffset = maxScroll
    end
    refreshFlatPopupRows()
end

local function createFlatMenuRow(parentMenu, isSubRow)
    local C = PTGuiTheme.Colors
    local row = CreateFrame("Button", nil, parentMenu)
    row:SetHeight(FLAT_ROW_HEIGHT)
    row:EnableMouse(true)
    row:EnableMouseWheel(true)
    row:RegisterForClicks("LeftButtonUp")

    local highlight = row:CreateTexture(nil, "BACKGROUND")
    highlight:SetAllPoints()
    highlight:SetTexture(PTGuiTheme.WHITE8X8)
    highlight:SetVertexColor(C.BG_HOVER_SOFT[1], C.BG_HOVER_SOFT[2], C.BG_HOVER_SOFT[3], C.BG_HOVER_SOFT[4] or 0.55)
    highlight:Hide()
    row.highlight = highlight

    local separator = row:CreateTexture(nil, "ARTWORK")
    separator:SetTexture(PTGuiTheme.WHITE8X8)
    separator:SetVertexColor(C.BORDER_SUBTLE[1], C.BORDER_SUBTLE[2], C.BORDER_SUBTLE[3], C.BORDER_SUBTLE[4] or 0.9)
    separator:SetHeight(1)
    separator:SetPoint("LEFT", row, "LEFT", 6, 0)
    separator:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    separator:Hide()
    row.separator = separator

    local checkDot = row:CreateTexture(nil, "ARTWORK")
    checkDot:SetTexture(PTGuiTheme.WHITE8X8)
    checkDot:SetWidth(4)
    checkDot:SetHeight(4)
    checkDot:SetPoint("LEFT", row, "LEFT", 6, 0)
    checkDot:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 1)
    checkDot:Hide()
    row.checkDot = checkDot

    local text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(text, 11, C.TEXT_PRIMARY, "OUTLINE")
    text:SetHeight(14)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("MIDDLE")
    text:SetNonSpaceWrap(false)
    row.text = text

    local arrow = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(arrow, 10, C.ACCENT, "OUTLINE")
    arrow:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    arrow:SetText(">")
    arrow:Hide()
    row.arrow = arrow

    row:SetScript("OnEnter", function()
        local option = this.option
        if not option then
            return
        end
        if not option.disabled and not option.isTitle then
            this.highlight:Show()
        end
        if not isSubRow then
            if option.children and table.getn(option.children) > 0 and not option.disabled then
                openFlatSubMenu(this, option.children)
            else
                hideFlatSubMenu()
            end
        end
        showOptionTooltip(this, option)
    end)

    row:SetScript("OnLeave", function()
        if isSubRow or activeFlatSubOwnerRow ~= this then
            this.highlight:Hide()
        end
        PTGuiComponent.HideInfoTooltip()
    end)

    if not isSubRow then
        row:SetScript("OnMouseWheel", function()
            scrollFlatPopup(arg1)
        end)
    end

    row:SetScript("OnClick", function()
        local option = this.option
        local dd = activeFlatDropdown
        if not option or option.disabled or option.isTitle or not dd then
            return
        end
        if not isSubRow and option.children and table.getn(option.children) > 0 and not option.func then
            openFlatSubMenu(this, option.children)
            return
        end
        local keepOpen = option.keepShownOnClick
        local prevAnchor = activeFlatAnchor
        local prevX = activeFlatOffsetX
        local prevY = activeFlatOffsetY
        if not keepOpen then
            hideFlatPopup()
        end
        PlaySound("igMainMenuOptionCheckBoxOn")
        if option.func then
            option.func(option, dd)
        end
        if keepOpen and activeFlatDropdown == dd then
            dd:OpenFlatPopup(prevAnchor, prevX, prevY)
        end
    end)

    row:Hide()
    return row
end

local function ensureFlatPopup()
    if flatMenu then
        return
    end
    local C = PTGuiTheme.Colors

    flatCatcher = CreateFrame("Button", "PTGuiFlatDropdownCatcher", UIParent)
    flatCatcher:SetAllPoints(UIParent)
    flatCatcher:SetFrameStrata("FULLSCREEN_DIALOG")
    flatCatcher:SetFrameLevel(119)
    flatCatcher:EnableMouse(true)
    flatCatcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    flatCatcher:SetScript("OnClick", function()
        hideFlatPopup()
    end)
    flatCatcher:Hide()

    flatMenu = CreateFrame("Frame", "PTGuiFlatDropdownMenu", UIParent)
    flatMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    flatMenu:SetFrameLevel(120)
    flatMenu:EnableMouse(true)
    flatMenu:EnableMouseWheel(true)
    flatMenu:SetClampedToScreen(true)
    PTGuiTheme.ApplyFlatBackdrop(flatMenu, C.BG_MENU, C.BORDER_DEFAULT)
    flatMenu:Hide()

    flatSubMenu = CreateFrame("Frame", "PTGuiFlatDropdownSubMenu", UIParent)
    flatSubMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    flatSubMenu:SetFrameLevel(125)
    flatSubMenu:EnableMouse(true)
    flatSubMenu:SetClampedToScreen(true)
    PTGuiTheme.ApplyFlatBackdrop(flatSubMenu, C.BG_MENU, C.BORDER_DEFAULT)
    flatSubMenu:Hide()

    flatMeasureFS = flatMenu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(flatMeasureFS, 11, C.TEXT_PRIMARY, "OUTLINE")
    flatMeasureFS:Hide()

    flatScrollThumb = flatMenu:CreateTexture(nil, "OVERLAY")
    flatScrollThumb:SetTexture(PTGuiTheme.WHITE8X8)
    flatScrollThumb:SetWidth(3)
    flatScrollThumb:SetVertexColor(C.THUMB[1], C.THUMB[2], C.THUMB[3], C.THUMB[4] or 0.95)
    flatScrollThumb:Hide()

    flatMenu:SetScript("OnMouseWheel", function()
        scrollFlatPopup(arg1)
    end)

    flatMenu:SetScript("OnHide", function()
        hideFlatSubMenu()
        if flatCatcher and flatCatcher:IsShown() then
            flatCatcher:Hide()
        end
        activeFlatDropdown = nil
        activeFlatOptions = nil
        activeFlatAnchor = nil
        PTGuiComponent.HideInfoTooltip()
    end)

    for i = 1, FLAT_MAX_VISIBLE do
        table.insert(flatRows, createFlatMenuRow(flatMenu, false))
        table.insert(flatSubRows, createFlatMenuRow(flatSubMenu, true))
    end

    PTGuiTheme.RegisterPopup(hideFlatPopup)
end

local dynamicOptions
local function addDynamicOption(k1,v1,k2,v2,k3,v3,k4,v4,k5,v5,k6,v6,k7,v7,k8,v8,k9,v9,k10,v10)
    local option = compost:AcquireHash(k1,v1,k2,v2,k3,v3,k4,v4,k5,v5,k6,v6,k7,v7,k8,v8,k9,v9,k10,v10)
    table.insert(dynamicOptions, option)
end

function PTGuiDropdown:ResolveFlatOptions()
    if not self.Options then
        return nil
    end
    local options = self.Options
    if type(options) == "function" then
        if self.DynamicOptions then
            compost:Reclaim(self.DynamicOptions, 1)
        end
        self.DynamicOptions = compost:GetTable()
        dynamicOptions = self.DynamicOptions
        options(addDynamicOption, 1, self.DynamicOptionsArgs)
        options = dynamicOptions
        self:BakeOptions(options)
    end
    for _, option in ipairs(options) do
        if option.initFunc then
            option:initFunc(self)
        end
    end
    return options
end

function PTGuiDropdown:IsMouseOverPopup()
    if flatMenu and flatMenu:IsShown() and MouseIsOver(flatMenu) then
        return true
    end
    if flatSubMenu and flatSubMenu:IsShown() and MouseIsOver(flatSubMenu) then
        return true
    end
    return false
end

function PTGuiDropdown:OpenFlatPopup(anchor, xOffset, yOffset)
    if self.Enabled == false then
        return
    end
    ensureFlatPopup()
    PTGuiTheme.HideAllPopups(hideFlatPopup)

    local options = self:ResolveFlatOptions()
    if not options or table.getn(options) == 0 then
        hideFlatPopup()
        return
    end

    activeFlatDropdown = self
    activeFlatOptions = options
    activeFlatAnchor = anchor
    activeFlatOffsetX = xOffset or 0
    activeFlatOffsetY = yOffset or 0
    flatScrollOffset = 0

    local dropdown = self:GetHandle()
    local hasCheck, hasArrow = analyzeOptionsColumns(options)
    local minWidth = self.IsFlatMode and (dropdown:GetWidth() or 100) or 120
    local desiredWidth = measureOptionsWidth(options, minWidth, hasCheck, hasArrow)
    flatMenu:SetWidth(desiredWidth)
    refreshFlatPopupRows()

    flatMenu:ClearAllPoints()
    local menuW = flatMenu:GetWidth() or desiredWidth
    local menuH = flatMenu:GetHeight() or 26
    local skipCatcher = false

    if anchor then
        if anchor.GetObjectType and anchor:GetObjectType() == "EditBox" then
            skipCatcher = true
        end
        local aLeft = anchor.GetLeft and anchor:GetLeft()
        local aBottom = anchor.GetBottom and anchor:GetBottom()
        local screenW = UIParent and UIParent:GetWidth() or 1024
        local screenH = UIParent and UIParent:GetHeight() or 768
        if aLeft and aBottom then
            local left = aLeft + (xOffset or 0)
            local top = aBottom + (yOffset or 0)
            if left + menuW > screenW - 4 then
                left = aLeft - menuW - 2
                if left < 4 then
                    left = math.max(4, screenW - menuW - 4)
                end
            end
            if top - menuH < 4 then
                top = math.min(screenH - 4, menuH + 4)
            end
            if top > screenH - 4 then
                top = screenH - 4
            end
            flatMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        else
            flatMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", xOffset or 0, yOffset or 0)
        end
    elseif self.IsFlatMode then
        local bBottom = dropdown:GetBottom()
        if bBottom and (bBottom - menuH - 2) < 0 then
            flatMenu:SetPoint("BOTTOMLEFT", dropdown, "TOPLEFT", 0, 2)
        else
            flatMenu:SetPoint("TOPLEFT", dropdown, "BOTTOMLEFT", 0, -2)
        end
    else
        flatMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end

    if skipCatcher then
        if flatCatcher:IsShown() then
            flatCatcher:Hide()
        end
    else
        flatCatcher:Show()
    end
    flatMenu:Show()
end

function PTGuiDropdown:New()
    local obj = setmetatable({}, self)
    local dropdown = CreateFrame("Frame", self:GenerateName(), nil, "UIDropDownMenuTemplate")
    obj:SetHandle(dropdown)

    local C = PTGuiTheme.Colors
    local flatText = dropdown:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(flatText, 11, C.TEXT_PRIMARY, "OUTLINE")
    flatText:SetHeight(14)
    flatText:SetPoint("LEFT", dropdown, "LEFT", 8, 0)
    flatText:SetPoint("RIGHT", dropdown, "RIGHT", -22, 0)
    flatText:SetJustifyH("LEFT")
    flatText:SetJustifyV("MIDDLE")
    flatText:SetNonSpaceWrap(false)
    flatText:Hide()
    obj.FlatText = flatText

    local flatArrow = dropdown:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    PTGuiTheme.ApplyFont(flatArrow, 11, C.ACCENT, "OUTLINE")
    flatArrow:SetPoint("RIGHT", dropdown, "RIGHT", -7, 0)
    flatArrow:SetText("v")
    flatArrow:Hide()
    obj.FlatArrow = flatArrow

    obj.IsFlatMode = false
    obj.Enabled = true

    local dropdownSetWidth = dropdown.SetWidth
    dropdownSetWidth(dropdown, 0)
    dropdown.SetWidth = function(self, width)
        if obj.IsFlatMode then
            dropdownSetWidth(self, width)
            dropdown.noResize = 1
            return
        end
        _G[dropdown:GetName().."Middle"]:SetWidth(width - 15)
        dropdownSetWidth(self, width)
        _G[dropdown:GetName().."Text"]:SetWidth(width - 25)
        dropdown.noResize = 1
    end

    local dropdownSetHeight = dropdown.SetHeight
    dropdown.SetHeight = function(self, height)
        dropdownSetHeight(self, obj.IsFlatMode and 24 or 25)
    end

    obj:SetShowShadow(true)
    dropdown:EnableMouse(true)

    dropdown:SetScript("OnEnter", function()
        if obj.IsFlatMode and obj.Enabled ~= false then
            local bg = PTGuiTheme.Colors.BG_HOVER
            local bd = PTGuiTheme.Colors.BORDER_FOCUS
            dropdown:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
            dropdown:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
        end
    end)

    dropdown:SetScript("OnLeave", function()
        if obj.IsFlatMode then
            obj:UpdateFlatVisuals()
        end
    end)

    dropdown:SetScript("OnMouseUp", function()
        if obj.Enabled == false then
            return
        end
        if not MouseIsOver(this) then
            return
        end
        if obj.IsFlatMode then
            if activeFlatDropdown == obj and flatMenu and flatMenu:IsShown() then
                hideFlatPopup()
            else
                obj:OpenFlatPopup()
            end
        else
            PTUtil.CallWithThis(_G[this:GetName().."Button"], _G[this:GetName().."Button"]:GetScript("OnClick"))
        end
    end)

    dropdown:SetScript("OnSizeChanged", function()
        if obj.IsFlatMode then
            return
        end
        local width = this:GetWidth()
        _G[this:GetName().."Middle"]:SetWidth(width - 15)
        dropdownSetWidth(this, width)
        _G[this:GetName().."Text"]:SetWidth(width - 25)
    end)

    return obj
end

local partProps = {
    Default = {
        Left = {
            Width = 25, Height = 64,
            Coords = {0, 0.1953125, 0, 1},
            Point = {"TOPLEFT", "$parent", "TOPLEFT", -18, 18}
        },
        Middle = {
            Width = 115, Height = 64,
            Coords = {0.1953125, 0.8046875, 0, 1},
            Point = {"LEFT", "$parentLeft", "RIGHT"}
        },
        Right = {
            Width = 25, Height = 64,
            Coords = {0.8046875, 1, 0, 1},
            Point = {"LEFT", "$parentMiddle", "RIGHT"}
        },
        Text = {
            Point = {"RIGHT", "$parentRight", -43, 2}
        },
        Button = {
            Point = {"TOPRIGHT", "$parentRight", -16, -18}
        }
    },
    Shadowless = {
        Left = {
            Width = 6, Height = 24,
            Coords = {18 / 128, (18 + 6) / 128, 19 / 64, (19 + 24) / 64},
            Point = {"TOPLEFT", 0, -1}
        },
        Middle = {
            Width = 115, Height = 24,
            Coords = {0.1953125, 0.8046875, 19 / 64, (19 + 24) / 64},
            Point = {"LEFT", "$parentLeft", "RIGHT", 0, 0}
        },
        Right = {
            Width = 9, Height = 24,
            Coords = {102 / 128, (102 + 9) / 128, 19 / 64, (19 + 24) / 64},
            Point = {"LEFT", "$parentMiddle", "RIGHT", 0, 0}
        },
        Text = {
            Point = {"RIGHT", "$parentRight", -26, 1}
        },
        Button = {
            Point = {"TOPRIGHT", "$parentRight", 1, 1}
        }
    }
}

function PTGuiDropdown:SetShowShadow(showShadow)
    if self.IsFlatMode or self.IsFlatContextMode then
        return self
    end
    local frameName = self:GetHandle():GetName()
    for partName, props in pairs(showShadow and partProps.Default or partProps.Shadowless) do
        local part = _G[frameName..partName]
        if props.Coords then
            part:SetTexCoord(unpack(props.Coords))
        end
        if props.Width then
            part:SetWidth(props.Width)
            part:SetHeight(props.Height)
        end
        part:ClearAllPoints()
        part:SetPoint(unpack(props.Point))
    end
    self:SetWidth(self:GetWidth())
    UIDropDownMenu_SetAnchor(showShadow and 18 or 0, showShadow and 17 or 0, self:GetHandle(), "TOPLEFT",
        _G[frameName.."Left"], "BOTTOMLEFT")
    return self
end

local blizzardParts = {"Left", "Middle", "Right", "Button", "Text"}
local defaultTextures = {
    ButtonNormalTexture = "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up",
    ButtonDisabledTexture = "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled",
    ButtonPushedTexture = "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down",
    ButtonHighlightTexture = "Interface\\Buttons\\UI-Common-MouseHilight"
}

function PTGuiDropdown:ApplyFlatMode(enable, isContext)
    local dropdown = self:GetHandle()
    local frameName = dropdown:GetName()
    self.IsFlatMode = (enable and not isContext) and true or false
    self.IsFlatContextMode = (enable and isContext) and true or false

    if self.IsFlatMode then
        for _, partName in ipairs(blizzardParts) do
            local part = _G[frameName..partName]
            if part then
                part:Hide()
            end
        end
        local C = PTGuiTheme.Colors
        PTGuiTheme.ApplyFlatBackdrop(dropdown, C.BG_CONTROL, C.BORDER_DEFAULT)
        dropdown:EnableMouse(true)
        dropdown:SetHeight(24)
        self.FlatText:Show()
        self.FlatArrow:Show()
        self.FlatText:SetText(PTLocale.TranslateText(self.LogicalText or "") or "")
        self:UpdateFlatVisuals()
    elseif self.IsFlatContextMode then
        for _, partName in ipairs(blizzardParts) do
            local part = _G[frameName..partName]
            if part then
                part:Hide()
            end
        end
        dropdown:EnableMouse(false)
        dropdown:SetBackdrop(nil)
        self.FlatText:Hide()
        self.FlatArrow:Hide()
    else
        if activeFlatDropdown == self then
            hideFlatPopup()
        end
        dropdown:SetBackdrop(nil)
        self.FlatText:Hide()
        self.FlatArrow:Hide()
    end
end

function PTGuiDropdown:SetParent(obj)
    local isFlatForm = (obj ~= nil and obj ~= UIParent)

    if isFlatForm then
        self:GetHandle().displayMode = nil
        self:ApplyFlatMode(true, false)
        self.super.SetParent(self, obj)
        return self
    end

    self:GetHandle().displayMode = "MENU"
    self:ApplyFlatMode(true, true)
    self.super.SetParent(self, obj)
    return self
end

function PTGuiDropdown:OnAcquire()
    self.super.OnAcquire(self)
    self.Enabled = true
end

function PTGuiDropdown:UpdateFlatVisuals()
    if not self.IsFlatMode then
        return
    end
    local dropdown = self:GetHandle()
    local C = PTGuiTheme.Colors
    if self.Enabled == false then
        dropdown:SetBackdropColor(C.BG_DISABLED[1], C.BG_DISABLED[2], C.BG_DISABLED[3], C.BG_DISABLED[4] or 0.75)
        dropdown:SetBackdropBorderColor(C.BORDER_SUBTLE[1], C.BORDER_SUBTLE[2], C.BORDER_SUBTLE[3], C.BORDER_SUBTLE[4] or 0.9)
        self.FlatText:SetTextColor(C.TEXT_DISABLED[1], C.TEXT_DISABLED[2], C.TEXT_DISABLED[3])
        self.FlatArrow:SetTextColor(C.TEXT_DISABLED[1], C.TEXT_DISABLED[2], C.TEXT_DISABLED[3])
    else
        dropdown:SetBackdropColor(C.BG_CONTROL[1], C.BG_CONTROL[2], C.BG_CONTROL[3], C.BG_CONTROL[4] or 1)
        dropdown:SetBackdropBorderColor(C.BORDER_DEFAULT[1], C.BORDER_DEFAULT[2], C.BORDER_DEFAULT[3], C.BORDER_DEFAULT[4] or 0.9)
        self.FlatText:SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
        self.FlatArrow:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    end
end

function PTGuiDropdown:SetEnabled(enabled)
    self.Enabled = enabled and true or false
    if not self.Enabled and activeFlatDropdown == self then
        hideFlatPopup()
    end
    self:UpdateFlatVisuals()
    return self
end

function PTGuiDropdown:Enable()
    return self:SetEnabled(true)
end

function PTGuiDropdown:Disable()
    return self:SetEnabled(false)
end

function PTGuiDropdown:IsEnabled()
    return self.Enabled ~= false and 1 or nil
end

function PTGuiDropdown:OnDispose()
    if activeFlatDropdown == self then
        hideFlatPopup()
    end
    self.Enabled = true
    self:SetToggleState(false)
    self:ApplyFlatMode(false, false)
    self:SetShowShadow(true)
    self.super.OnDispose(self)

    self.Options = nil
    if self.DynamicOptions then
        compost:Reclaim(self.DynamicOptions, 1)
        self.DynamicOptions = nil
        self.DynamicOptionsArgs = nil
    end
    self.TextUpdater = nil
    self:SetText("")
end

function PTGuiDropdown:Initialize(level)
    if not self.Options then
        return
    end
    level = level or 1
    local options = self.Options
    if type(options) == "function" then
        if self.DynamicOptions then
            compost:Reclaim(self.DynamicOptions, 1)
        end
        self.DynamicOptions = compost:GetTable()
        dynamicOptions = self.DynamicOptions
        options(addDynamicOption, level, self.DynamicOptionsArgs)
        options = dynamicOptions
        self:BakeOptions(options)
    end
    local value = UIDROPDOWNMENU_MENU_VALUE
    options = level == 1 and options or value.children
    for _, option in ipairs(options) do
        if option.initFunc then
            option:initFunc(self)
        end
        local rawText = option.text
        local rawTooltipTitle = option.tooltipTitle
        local rawTooltipText = option.tooltipText
        if type(rawText) == "string" then
            option.text = PTLocale.TranslateText(rawText)
        end
        if type(rawTooltipTitle) == "string" then
            option.tooltipTitle = PTLocale.TranslateText(rawTooltipTitle)
        end
        if type(rawTooltipText) == "string" then
            option.tooltipText = PTLocale.TranslateText(rawTooltipText)
        end
        UIDropDownMenu_AddButton(option, level)
        option.text = rawText
        option.tooltipTitle = rawTooltipTitle
        option.tooltipText = rawTooltipText
    end
end

function PTGuiDropdown:SetDynamicOptions(initFunc, args)
    self.Options = initFunc
    self.DynamicOptionsArgs = args
    return self
end

function PTGuiDropdown:SetSimpleOptions(options, createFunc, dropdownText)
    local optTable = {}
    for _, option in ipairs(options) do
        table.insert(optTable, createFunc(option))
    end
    self:SetOptions(optTable)
    if dropdownText then
        self:SetText(dropdownText)
    end
    return self
end

function PTGuiDropdown:SetOptions(options)
    self.Options = options
    self:BakeOptions(options)
    return self
end

function PTGuiDropdown:BakeOptions(options, parent)
    for _, opt in ipairs(options) do
        opt.parent = parent
        opt.siblings = options
        opt.value = opt
        opt.arg1 = opt
        opt.arg2 = self
        opt.gui = self
        if opt.dropdownText or opt.closeOnClick then
            local func = opt.func
            opt.func = function(self, gui)
                if self.dropdownText then
                    gui:SetText(self.dropdownText)
                end
                if func then
                    func(self, gui)
                end
                if self.closeOnClick then
                    gui:SetToggleState(false)
                end
            end
        end
        if opt.children then
            opt.hasArrow = true
            self:BakeOptions(opt.children, opt)
        end
    end
end

function PTGuiDropdown:SetTextBy(field, value, textField)
    for _, option in ipairs(self.Options) do
        if option[field] == value then
            self:SetText(option[textField or "text"])
            return self
        end
    end
    return self
end

function PTGuiDropdown:SetTextUpdater(updater, noImmediateUpdate)
    self.TextUpdater = updater
    if not noImmediateUpdate then
        self:TextUpdater()
    end
    return self
end

function PTGuiDropdown:UpdateText()
    if self.TextUpdater then
        self:TextUpdater()
    end
    return self
end

function PTGuiDropdown:SetText(text)
    self.LogicalText = text
    local display = PTLocale.TranslateText(text)
    UIDropDownMenu_SetText(display, self:GetHandle())
    if self.FlatText then
        self.FlatText:SetText(display ~= nil and tostring(display) or "")
    end
    return self
end

function PTGuiDropdown:GetText()
    if self.LogicalText ~= nil then
        return self.LogicalText
    end
    return UIDropDownMenu_GetText(self:GetHandle())
end

local dropdownList1 = _G["DropDownList1"]
function PTGuiDropdown:SetTimer(time)
    dropdownList1.showTimer = time
end

function PTGuiDropdown:StopCounting()
    dropdownList1.isCounting = nil
end

local keepOpenFrame = CreateFrame("Frame", "PTGuiDropdownKeepOpen")
local keepOpenDropdown
local checkNext
local keepOpenScript = function()
    if GetTime() > checkNext then
        if not keepOpenDropdown:IsToggledOn() then
            keepOpenFrame:SetScript("OnUpdate", nil)
            return
        end
        checkNext = GetTime() + 1
        dropdownList1.showTimer = 10
        dropdownList1.isCounting = nil
    end
end

function PTGuiDropdown:SetKeepOpen(keepOpen)
    if not self:IsToggledOn() then
        return self
    end
    if self.IsFlatMode or self.IsFlatContextMode then
        return self
    end
    if keepOpen then
        checkNext = 0
        keepOpenDropdown = self
        keepOpenFrame:SetScript("OnUpdate", keepOpenScript)
    else
        keepOpenFrame:SetScript("OnUpdate", nil)
    end
    return self
end

function PTGuiDropdown:IsToggledOn()
    if self.IsFlatMode or self.IsFlatContextMode then
        return (flatMenu ~= nil and flatMenu:IsShown() ~= nil) and (activeFlatDropdown == self)
    end
    return (dropdownList1:IsVisible() ~= nil) and (UIDROPDOWNMENU_OPEN_MENU == self:GetName())
end

function PTGuiDropdown:SetToggleState(shown, anchor, xOffset, yOffset)
    if self.IsFlatMode or self.IsFlatContextMode then
        if shown then
            self:OpenFlatPopup(anchor, xOffset, yOffset)
        elseif activeFlatDropdown == self then
            hideFlatPopup()
        end
        return self
    end
    if self:IsToggledOn() ~= shown then
        ToggleDropDownMenu(1, nil, self:GetHandle(), anchor and anchor:GetName() or nil, xOffset, yOffset)
    end
    return self
end

PTGuiLib.RegisterComponent(PTGuiDropdown)
