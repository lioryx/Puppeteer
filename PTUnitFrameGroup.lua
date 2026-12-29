PTUnitFrameGroup = {}
PTUtil.SetEnvironment(PTUnitFrameGroup)
PTUnitFrameGroup.__index = PTUnitFrameGroup
local _G = getfenv(0)
local PT = Puppeteer
local util = PTUtil

local function getDisplayName(name)
    return PTLocale.TK("FrameGroup."..name, name)
end

local defaultGroupTheme = {
    Backdrop = {
        ContainerBg             = {0.045, 0.052, 0.068},
        ContainerBorder         = {0.20, 0.23, 0.29, 0.95},
        ContainerBorderUnlocked = {0.72, 0.52, 0.24, 0.95}
    },
    Header = {
        Height          = 18,
        Padding         = 3,
        AccentWidth     = 2,
        LockedBg        = {0.075, 0.085, 0.105, 0.96},
        LockedDivider   = {0.19, 0.22, 0.28, 0.90},
        LockedAccent    = {0.42, 0.50, 0.62, 0.95},
        LockedText      = {0.86, 0.89, 0.94},
        UnlockedBg      = {0.115, 0.095, 0.065, 0.96},
        UnlockedDivider = {0.78, 0.55, 0.22, 0.92},
        UnlockedAccent  = {1.0, 0.65, 0.18, 1.0},
        UnlockedText    = {1.0, 0.74, 0.30}
    }
}

local function getTheme()
    return (_G.PTGuiTheme and _G.PTGuiTheme.UnitFrame) or defaultGroupTheme
end

PTUnitFrameGroup.name = "???"

PTUnitFrameGroup.profile = nil

PTUnitFrameGroup.container = nil
PTUnitFrameGroup.borderFrame = nil
PTUnitFrameGroup.header = nil
PTUnitFrameGroup.label = nil
PTUnitFrameGroup.uis = nil
PTUnitFrameGroup.units = nil

PTUnitFrameGroup.petGroup = false
PTUnitFrameGroup.environment = "all" -- party, raid, or all
PTUnitFrameGroup.sortByRole = true

PTUnitFrameGroup.moveContainer = CreateFrame("Frame", "PTUnitFrameGroupBulkMoveContainer", UIParent)
PTUnitFrameGroup.moveContainer:EnableMouse(true)
PTUnitFrameGroup.moveContainer:SetMovable(true)

ContextMenu = PTGuiLib.Get("dropdown", UIParent)
ContextMenu:SetDynamicOptions(function(addOption, level, args)
    addOption("text", "Lock Position",
        "func", function(self, gui)
            PuppeteerSettings.SetFrameLocked(gui.FrameGroup.name, not self.checked)
        end,
        "initFunc", function(self, gui)
            self.checked = PuppeteerSettings.IsFrameLocked(gui.FrameGroup.name)
        end)

    addOption("text", "Test Mode",
        "func", function(self, gui)
            Puppeteer.ToggleTestMode()
        end,
        "initFunc", function(self, gui)
            self.checked = Puppeteer.IsTestMode()
        end)

    addOption("notCheckable", true,
        "disabled", true)

    addOption("text", "Open Settings",
        "func", function(self, gui)
            PTSettingsGui.TabFrame:Show()
        end)
end)

function PTUnitFrameGroup:New(name, environment, units, petGroup, profile, sortByRole)
    local unitIndexMap = {}
    for i, unit in ipairs(units) do
        unitIndexMap[unit] = i
    end
    local obj = setmetatable({name = name, environment = environment, uis = {}, units = units, unitIndexMap = unitIndexMap,
        petGroup = petGroup, profile = profile, sortByRole = sortByRole}, self)
    obj:Initialize()
    return obj
end

function PTUnitFrameGroup:GetTestModeConfig()
    return Puppeteer.TestModeGroupConfig and Puppeteer.TestModeGroupConfig[self.name]
end

function PTUnitFrameGroup:GetTestUnitCount()
    local maxUnits = table.getn(self.units)
    if maxUnits == 0 then
        return 0
    end
    local config = self:GetTestModeConfig()
    local profile = self:GetProfile()
    local count = config and config.count or math.max(profile and profile.MaxUnitsInAxis or 5, 5)
    if profile then
        local minX = profile.MinUnitsX or 0
        local minY = profile.MinUnitsY or 0
        if minX > 0 or minY > 0 then
            count = math.max(count, math.max(minX, 1) * math.max(minY, 1))
        end
    end
    return math.min(count, maxUnits)
end

function PTUnitFrameGroup:IsTestSlot(unit)
    if not Puppeteer.IsTestMode() then
        return false
    end
    local idx = self.unitIndexMap and self.unitIndexMap[unit]
    return idx ~= nil and idx <= self:GetTestUnitCount()
end

function PTUnitFrameGroup:SyncTestMode(regenerate)
    if not Puppeteer.IsTestMode() then
        return
    end
    local testCount = self:GetTestUnitCount()
    for i, unit in ipairs(self.units) do
        local ui = self.uis[unit]
        if ui then
            if i <= testCount then
                if regenerate or not ui.fakeStats or ui.fakeStats.groupName ~= self.name then
                    ui.fakeStats = PTUnitFrame.GenerateFakeStats(self, i)
                    if ui:IsFake() then
                        ui.needsFullUpdate = true
                    end
                end
                ui:Show(true)
            elseif ui:IsFake() then
                ui:Hide(true)
            end
        end
    end
end

function PTUnitFrameGroup:EvaluateShown()
    if Puppeteer.IsTestMode() then
        self:Show()
        self:UpdateUIPositions()
        return
    end
    if self:CanShowInEnvironment(Puppeteer.CurrentlyInRaid and "raid" or "party") and self:ShowCondition() then
        self:Show()
        self:UpdateUIPositions()
    else
        self:Hide()
    end
end

function PTUnitFrameGroup:ShowCondition()
    if PTOptions.Hidden or PuppeteerSettings.IsFrameHidden(self.name) then
        return false
    end

    if PTOptions.HideWhileSolo and (GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0) then
        return false
    end

    for _, ui in pairs(self.uis) do
        if ui:IsShown() then
            return true
        end
    end
    return false
 end

function PTUnitFrameGroup:AddUI(ui, noUpdate)
    self.uis[ui:GetUnit()] = ui
    ui:SetOwningGroup(self)
    if not noUpdate then
        self:UpdateUIPositions()
    end
end

function PTUnitFrameGroup:GetContainer()
    return self.container
end

function PTUnitFrameGroup:ResetFrameLevel()
    self.container:SetFrameLevel(0)
    self.borderFrame:SetFrameLevel(1)
end

function PTUnitFrameGroup:GetEnvironment()
    return self.environment
end

function PTUnitFrameGroup:CanShowInEnvironment(environment)
    return self.environment == "all" or self.environment == environment
end

function PTUnitFrameGroup:Show()
    local wasShown = self.container:IsShown()
    self.container:Show()
    if not wasShown then
        for _, ui in pairs(self.uis) do
            ui.nativeAuraView = nil
            if ui:IsShown() then ui:UpdateAll() end
        end
    end
end

function PTUnitFrameGroup:Hide()
    self.container:Hide()
    for _, ui in pairs(self.uis) do
        if ui.button and ui.button.SetAttribute then ui.button:SetAttribute("unit", nil) end
        if ui.hovered and PTUtil.IsSuperWowPresent() then SetMouseoverUnit(nil) end
        ui.hovered = nil
    end
end

-- Used while moving frames to avoid the lag while moving over other toplevel frames
function PTUnitFrameGroup:RemoveToplevel()
    self.container:SetToplevel(false)
    self.container:SetFrameStrata("HIGH")
end

function PTUnitFrameGroup:ApplyToplevel()
    self.container:SetToplevel(true)
    self.container:SetFrameStrata("MEDIUM")
end

function PTUnitFrameGroup:UpdateHeaderColor()
    local locked = PuppeteerSettings.IsFrameLocked(self.name)
    local theme = getTheme()
    local H = theme.Header
    local B = theme.Backdrop
    local bg = locked and H.LockedBg or H.UnlockedBg
    local div = locked and H.LockedDivider or H.UnlockedDivider
    local acc = locked and H.LockedAccent or H.UnlockedAccent
    local tc = locked and H.LockedText or H.UnlockedText

    self.header:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.96)
    if self.headerAccent then
        self.headerAccent:SetVertexColor(acc[1], acc[2], acc[3], acc[4] or 1.0)
    end
    if self.headerDivider then
        self.headerDivider:SetVertexColor(div[1], div[2], div[3], div[4] or 0.90)
    end
    if self.label then
        self.label:SetTextColor(tc[1], tc[2], tc[3])
    end
    local profile = self:GetProfile()
    if self.borderFrame and profile and profile.BorderStyle == "Flat" then
        local bd = locked and B.ContainerBorder or B.ContainerBorderUnlocked
        self.borderFrame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 0.95)
    end
end

function PTUnitFrameGroup:Initialize()
    local theme = getTheme()
    local container = CreateFrame("Frame", "PTUnitFrameGroupContainer_"..self.name, UIParent)
    self.container = container
    container:EnableMouse(true)
    container:SetMovable(true)
    container:SetUserPlaced(false)
    self:ApplyToplevel()
    container:ClearAllPoints()
    local anchor, x, y = PuppeteerSettings.GetFramePosition(self.name)
    container:SetPoint(anchor or "TOPLEFT", UIParent, "TOPLEFT", x or 100, y or -100)
    container:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    local bg = theme.Backdrop.ContainerBg
    container:SetBackdropColor(bg[1], bg[2], bg[3], self:GetProfile().BackgroundOpacity / 100)

    container:SetScript("OnMouseDown", function()
        local button = arg1

        if button ~= "LeftButton" or container.isMoving then
            return
        end

        if PuppeteerSettings.IsFrameLocked(self.name) then
            return
        end

        container.isMoving = true

        if (util.GetKeyModifier() == PTOptions.FrameDrag.AltMoveKey) == PTOptions.FrameDrag.MoveAll then
            container:StartMoving()
            container:SetUserPlaced(false) -- StartMoving sets this and needs to be reverted
            self:RemoveToplevel()
            return
        end

        container.bulkMovement = true

        local moveContainer = PTUnitFrameGroup.moveContainer
        moveContainer:ClearAllPoints()
        moveContainer:SetPoint("TOPLEFT", 0, 0)
        -- If the container doesn't have a size, it doesn't move
        moveContainer:SetWidth(1)
        moveContainer:SetHeight(1)
        local movingGroups = {}
        for _, group in pairs(Puppeteer.UnitFrameGroups) do
            if not PuppeteerSettings.IsFrameLocked(group.name) and group:GetContainer():IsVisible() then
                group:RemoveToplevel()
                local gc = group:GetContainer()
                local xOffset = gc:GetLeft()
                local yOffset = gc:GetTop() - GetScreenHeight()
                gc:ClearAllPoints()
                gc:SetPoint("TOPLEFT", moveContainer, "TOPLEFT", xOffset, yOffset)
                table.insert(movingGroups, group)
            end
        end
        moveContainer.groups = movingGroups
        moveContainer:StartMoving()
    end)

    container:SetScript("OnMouseUp", function()
        local button = arg1

        if button == "RightButton" and MouseIsOver(self.header) and self.header:IsVisible() then
            ContextMenu.FrameGroup = self
            ContextMenu:SetToggleState(false)
            ContextMenu:SetToggleState(true, container, container:GetWidth(), container:GetHeight())
            PlaySound("igMainMenuOpen")
            return
        end

        if (button ~= "LeftButton" or not container.isMoving) then
            return
        end

        container.isMoving = false

        if not container.bulkMovement then
            container:StopMovingOrSizing()
            self:ApplyToplevel()
            util.ConvertAnchor(container, PuppeteerSettings.GetFramePosition(self.name))
            return
        end

        container.bulkMovement = false

        local moveContainer = PTUnitFrameGroup.moveContainer
        moveContainer:StopMovingOrSizing()
        for _, group in pairs(moveContainer.groups) do
            group:ApplyToplevel()
            local gc = group:GetContainer()
            util.ConvertAnchor(gc, PuppeteerSettings.GetFramePosition(group.name))
        end
        -- Prevent container from potentially blocking mouse by setting it back to 0 size
        moveContainer:SetWidth(0)
        moveContainer:SetHeight(0)
    end)

    container:SetScript("OnHide", function()
        if not container.isMoving then
            return
        end
        local prevArg = arg1
        arg1 = "LeftButton"
        container:GetScript("OnMouseUp")()
        arg1 = prevArg
    end)

    local header = CreateFrame("Frame", "$parentHeader", container)
    self.header = header
    header:SetPoint("TOPLEFT", container, 0, 0)
    header:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})

    local headerAccent = header:CreateTexture(nil, "ARTWORK")
    headerAccent:SetTexture("Interface\\Buttons\\WHITE8X8")
    headerAccent:SetWidth(theme.Header.AccentWidth or 2)
    headerAccent:SetPoint("TOPLEFT", header, "TOPLEFT", 1, -1)
    headerAccent:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 1, 1)
    self.headerAccent = headerAccent

    local headerDivider = header:CreateTexture(nil, "ARTWORK")
    headerDivider:SetTexture("Interface\\Buttons\\WHITE8X8")
    headerDivider:SetHeight(1)
    headerDivider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerDivider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    self.headerDivider = headerDivider

    local label = header:CreateFontString(header, "OVERLAY", "GameFontNormal")
    self.label = label
    if _G.PTGuiTheme and _G.PTGuiTheme.ApplyFont then
        _G.PTGuiTheme.ApplyFont(label, 10, theme.Header.LockedText, "OUTLINE")
    else
        label:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    end
    label:SetShadowOffset(0, 0)
    label:SetPoint("CENTER", header, "CENTER", 0, 0)
    label:SetText(getDisplayName(self.name))

    local borderFrame = CreateFrame("Frame", "$parentBorder", container)
    self.borderFrame = borderFrame
    borderFrame:SetPoint("CENTER", container, 0, 0)

    self:ApplyProfile()
end

function PTUnitFrameGroup:ApplyProfile()
    local profile = self:GetProfile()
    local theme = getTheme()
    local bg = theme.Backdrop.ContainerBg
    self.container:SetBackdropColor(bg[1], bg[2], bg[3], profile.BackgroundOpacity / 100)

    local borderFrame = self.borderFrame
    if profile.BorderStyle == "Flat" then
        borderFrame:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
    elseif profile.BorderStyle == "Tooltip" then
        borderFrame:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 17, 
            tile = true, tileSize = 17})
        borderFrame:SetBackdropBorderColor(1, 1, 1, 1)
    elseif profile.BorderStyle == "Dialog Box" then
        borderFrame:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24, 
            tile = true, tileSize = 24})
        borderFrame:SetBackdropBorderColor(1, 1, 1, 1)
    else
        borderFrame:SetBackdrop({})
    end
    self:UpdateHeaderColor()
end

function PTUnitFrameGroup:UpdateUIPositions()
    local profile = self:GetProfile()
    local theme = getTheme()
    local profileWidth = profile.Width
    local profileHeight = profile:GetHeight()
    local maxUnitsInAxis = profile.MaxUnitsInAxis
    local orientation = profile.Orientation
    local headerEnabled = not PuppeteerSettings.IsTitleHidden(self.name)
    local headerHeight = headerEnabled and (theme.Header.Height or 18) or 0
    local pad = (profile.BorderStyle == "Flat") and (theme.Header.Padding or 3) or 0

    local sortedUIs = self:GetSortedUIs()
    local splitSortedUIs = {}
    for _, group in ipairs(sortedUIs) do
        local currentTable = {}
        local unitsUntilShift = maxUnitsInAxis
        for _, ui in ipairs(group) do
            if unitsUntilShift == 0 then
                table.insert(splitSortedUIs, currentTable)
                currentTable = {}
                unitsUntilShift = maxUnitsInAxis
            end
            table.insert(currentTable, ui)
            unitsUntilShift = unitsUntilShift - 1
        end
        if table.getn(currentTable) > 0 then
            table.insert(splitSortedUIs, currentTable)
        end
    end

    -- IMPORTANT: "Column" does not necessarily mean vertical!
    local largestColumn = orientation == "Vertical" and profile.MinUnitsY or profile.MinUnitsX
    for _, column in ipairs(splitSortedUIs) do
        largestColumn = math.max(largestColumn, table.getn(column))
    end

    local xSpacing = profile.HorizontalSpacing
    local ySpacing = profile.VerticalSpacing
    for columnIndex, column in ipairs(splitSortedUIs) do
        for i, ui in ipairs(column) do -- Column is guaranteed to be less than max units
            local container = ui:GetRootContainer()
            local x = orientation == "Vertical" and ((profileWidth + xSpacing) * (columnIndex - 1)) or ((profileWidth + xSpacing) * (i - 1))
            local y = orientation == "Vertical" and ((profileHeight + ySpacing) * (i - 1)) or ((profileHeight + ySpacing) * (columnIndex - 1))
            container:SetPoint("TOPLEFT", self.container, "TOPLEFT", x + pad, -(y + headerHeight + pad))
        end
    end

    local largestRow = math.max(table.getn(splitSortedUIs), orientation == "Vertical" and profile.MinUnitsX or profile.MinUnitsY)

    local cols = orientation == "Vertical" and largestRow or largestColumn
    local rows = orientation == "Vertical" and largestColumn or largestRow
    local gridWidth = profileWidth * cols + (xSpacing * math.max(0, cols - 1))
    gridWidth = math.max(gridWidth, profileWidth) -- Prevent width from being 0
    local gridHeight = profileHeight * rows + (ySpacing * math.max(0, rows - 1))
    local width = gridWidth + (pad * 2)
    local height = headerHeight + gridHeight + (pad * 2)
    self.container:SetWidth(width)
    self.container:SetHeight(height)

    local header = self.header
    if headerEnabled then
        header:Show()
        header:SetWidth(width)
        header:SetHeight(headerHeight)
    else
        header:Hide()
    end

    local borderPadding = 0
    if profile.BorderStyle == "Flat" then
        borderPadding = 0
    elseif profile.BorderStyle == "Tooltip" then
        borderPadding = 10
    elseif profile.BorderStyle == "Dialog Box" then
        borderPadding = 18
    end
    self.borderFrame:SetWidth(width + borderPadding)
    self.borderFrame:SetHeight(height + borderPadding)

    local label = self.label
    label:SetPoint("CENTER", header, "CENTER", 0, 0)
end

-- Returns an array with the index being the group number, and the value being an array of units
function PTUnitFrameGroup:GetSortedUIs()
    local profile = self:GetProfile()
    local uis = self.uis
    local groups = {}
    
    if self.environment == "raid" and profile.SplitRaidIntoGroups and not self.petGroup then
        for i = 1, 8 do
            groups[i] = {}
        end
        local raidUnits = PTUtil.RaidUnits
        local numRaidMembers = GetNumRaidMembers()
        for i = 1, numRaidMembers do
            local _, _, subgroup = GetRaidRosterInfo(i)
            local group = groups[subgroup or 1]
            if group and uis[raidUnits[i]] then
                table.insert(group, uis[raidUnits[i]])
            end
        end
        -- If testing, fill empty slots with fake players
        if Puppeteer.IsTestMode() then
            for groupNumber = 1, 8 do
                local group = groups[groupNumber]
                for frameNumber = 1, 5 do
                    if not group[frameNumber] then
                        numRaidMembers = numRaidMembers + 1
                        local ui = uis[raidUnits[numRaidMembers]]
                        if ui then
                            table.insert(group, ui)
                        end
                    end
                end
            end
        end
    else
        groups[1] = {}
        local group = groups[1]
        for _, ui in pairs(uis) do
            if ui:IsShown() then
                table.insert(group, ui)
            end
        end
    end

    local sortedGroups = {}
    if profile.SortUnitsBy == "ID" then
        for groupNumber, group in ipairs(groups) do
            if table.getn(group) > 0 then
                local groupSet = {} -- Convert group UI array to a set with the key as the Unit ID
                for _, ui in ipairs(group) do
                    groupSet[ui:GetUnit()] = ui
                end
                if self.environment == "raid" then
                    if not self.petGroup and profile.SplitRaidIntoGroups then -- Should already be sorted if we're not dealing with the pets
                        table.insert(sortedGroups, group)
                    else -- Pets and non-split raid need to be sorted manually
                        local sortedGroup = {}
                        for _, unit in ipairs(self.units) do -- Iterate through all unit IDs this UI group can handle, in order
                            if groupSet[unit] then
                                table.insert(sortedGroup, groupSet[unit])
                            end
                        end
                        table.insert(sortedGroups, sortedGroup)
                    end
                else
                    local sortedGroup = {}
                    for _, unit in ipairs(self.units) do -- Iterate through all unit IDs this UI group can handle, in order
                        if groupSet[unit] then
                            table.insert(sortedGroup, groupSet[unit])
                        end
                    end
                    table.insert(sortedGroups, sortedGroup)
                end
            end
        end
    elseif profile.SortUnitsBy == "Name" then
        for groupNumber, group in ipairs(groups) do
            if table.getn(group) > 0 then
                table.sort(group, function(a, b)
                    local aName = a:GetName() or a:GetUnit()
                    local bName = b:GetName() or b:GetUnit()
                    return aName < bName
                end)
                table.insert(sortedGroups, group)
            end
        end
    elseif profile.SortUnitsBy == "Class Name" then
        for groupNumber, group in ipairs(groups) do
            if table.getn(group) > 0 then
                table.sort(group, function(a, b)
                    local aName = a:GetClass() or ""
                    local bName = b:GetClass() or ""
                    return aName < bName
                end)
                table.insert(sortedGroups, group)
            end
        end
    end
    local sortByRole = self.sortByRole
    for _, group in ipairs(sortedGroups) do
        if sortByRole then
            local rolePriority = {
                ["Tank"] = 1,
                ["Healer"] = 2,
                ["Damage"] = 3
            }
            local groupCopy = util.CloneTable(group)
            local roleSorter = function(a, b)
                if not a or not b then
                    return false
                end
                local aRank = ((rolePriority[a:GetRole()] or 4) * 1000) + util.IndexOf(groupCopy, a) + 
                    (UnitIsUnit("player", a:GetUnit()) and 0 or 100) + (UnitIsUnit("pet", a:GetUnit()) and 0 or 99)
                local bRank = ((rolePriority[b:GetRole()] or 4) * 1000) + util.IndexOf(groupCopy, b) + 
                    (UnitIsUnit("player", b:GetUnit()) and 0 or 100) + (UnitIsUnit("pet", b:GetUnit()) and 0 or 99)
                return aRank < bRank
            end
            table.sort(group, roleSorter)
        end
        for _, ui in ipairs(group) do
            ui:UpdateRole()
        end
    end
    return sortedGroups
end

function PTUnitFrameGroup:GetProfile()
    return self.profile
end
