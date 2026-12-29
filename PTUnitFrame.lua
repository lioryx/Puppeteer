PTUnitFrame = {}
PTUtil.SetEnvironment(PTUnitFrame)
PTUnitFrame.__index = PTUnitFrame
local _G = getfenv(0)
local PT = Puppeteer
local util = PTUtil
local colorize = util.Colorize
local compost = AceLibrary("Compost-2.0")
local T = PTLocale.T
local TK = PTLocale.TK

local defaultTheme = {
    ClassBarColors = {
        ["WARRIOR"] = {0.76, 0.58, 0.41},
        ["PALADIN"] = {0.92, 0.52, 0.70},
        ["HUNTER"]  = {0.58, 0.78, 0.42},
        ["ROGUE"]   = {0.91, 0.82, 0.34},
        ["PRIEST"]  = {0.76, 0.81, 0.88},
        ["SHAMAN"]  = {0.18, 0.54, 0.92},
        ["MAGE"]    = {0.34, 0.76, 0.92},
        ["WARLOCK"] = {0.57, 0.48, 0.84},
        ["DRUID"]   = {0.95, 0.50, 0.16}
    },
    PetBarColor = {0.26, 0.72, 0.48},
    HostileBarColor = {0.78, 0.25, 0.27},
    GreenBarColor = {0.24, 0.72, 0.44},
    GreenToRedColors = {
        {0.82, 0.22, 0.24},
        {0.88, 0.46, 0.20},
        {0.88, 0.76, 0.26},
        {0.48, 0.78, 0.36},
        {0.24, 0.72, 0.44}
    },
    IncomingHealColor = {0.30, 0.92, 0.52},
    Backdrop = {
        CellBorder   = {0.025, 0.03, 0.04, 0.96},
        HealthBgBase = {0.08, 0.09, 0.115, 0.94},
        HealthBgLow  = {0.32, 0.085, 0.10, 0.94},
        HealthBgDead = {0.075, 0.08, 0.095, 0.92},
        PowerBg      = {0.05, 0.055, 0.07, 0.95},
        PowerDivider = {0.02, 0.025, 0.035, 0.95},
        TopSheen     = {1.0, 1.0, 1.0, 0.09},
        HoverOverlay = {1.0, 1.0, 1.0, 0.12}
    },
    Text = {
        NameWhite               = {0.96, 0.97, 0.99},
        NameEnemy               = {0.99, 0.93, 0.93},
        NameMuted               = {0.66, 0.70, 0.76},
        HealthNormal            = {0.92, 0.94, 0.98},
        HealthMissing           = {1.0, 0.70, 0.70},
        StatusDead              = {0.95, 0.38, 0.40},
        StatusOffline           = {0.58, 0.63, 0.71},
        StatusGhost             = {0.62, 0.80, 0.96},
        StatusSpirit            = {0.72, 0.88, 1.0},
        StatusResurrecting      = {0.38, 0.94, 0.56},
        StatusResurrectingMulti = {0.76, 0.98, 0.80}
    },
    Outline = {
        Target      = {0.96, 0.98, 1.0, 0.96},
        Aggro       = {0.98, 0.24, 0.24, 1.0},
        AggroTarget = {1.0, 0.60, 0.30, 1.0}
    }
}

local function getTheme()
    return (_G.PTGuiTheme and _G.PTGuiTheme.UnitFrame) or defaultTheme
end

PTUnitFrame.owningGroup = nil

PTUnitFrame.unit = nil
PTUnitFrame.isCustomUnit = false
PTUnitFrame.guidUnit = nil -- Used for custom units

PTUnitFrame.rootContainer = nil -- Contains the main container and the overlay
PTUnitFrame.overlayContainer = nil -- Contains elements that should not be affected by opacity
PTUnitFrame.container = nil -- Most elements are contained in this
PTUnitFrame.nameText = nil
PTUnitFrame.healthBar = nil
PTUnitFrame.incomingHealthBar = nil
PTUnitFrame.incomingDirectHealthBar = nil
PTUnitFrame.healthText = nil
PTUnitFrame.missingHealthText = nil
PTUnitFrame.incomingHealText = nil
PTUnitFrame.powerBar = nil
PTUnitFrame.powerText = nil
PTUnitFrame.roleIcon = nil
PTUnitFrame.button = nil
PTUnitFrame.auraPanel = nil
PTUnitFrame.scrollingDamageFrame = nil -- Unimplemented
PTUnitFrame.scrollingHealFrame = nil -- Unimplemented
PTUnitFrame.auraIconPool = {} -- array: {"frame", "icon", "stackText"}
PTUnitFrame.auraButtonPool = {}
PTUnitFrame.auraButtons = {}
PTUnitFrame.auraIcons = {} -- array: {"frame", "icon", "stackText", "button"}

PTUnitFrame.targetOutline = nil

PTUnitFrame.targeted = false

PTUnitFrame.flashTexture = nil -- {"frame", "texture"}
PTUnitFrame.flashTime = 0
PTUnitFrame.lastHealthPercent = 0

PTUnitFrame.incomingHealing = 0
PTUnitFrame.incomingDirectHealing = 0

PTUnitFrame.hovered = false
PTUnitFrame.pressed = false

PTUnitFrame.distanceText = nil
PTUnitFrame.lineOfSightIcon = nil -- map: {"frame", "icon"}

PTUnitFrame.inRange = true
PTUnitFrame.distance = 0
PTUnitFrame.inSight = true

PTUnitFrame.fakeStats = {} -- Used for displaying a fake party/raid

function PTUnitFrame:New(unit, isCustomUnit)
    local obj = setmetatable({unit = unit, isCustomUnit = isCustomUnit, auraIconPool = {}, auraButtonPool = {}, 
        auraButtons = {}, auraIcons = {}, fakeStats = PTUnitFrame.GenerateFakeStats()}, self)
    return obj
end

local fakeNames = {"Leeroyjenkins", "Realsigred", "Appledog", "Exdraclespy", "Dieghostt", "Olascoli", "Yaijin", 
    "Geroya", "Artemyz", "Nomeon", "Orinnberry", "Hoppetosse", "Deathell", "Jackbob", "Luscita", "Healpiggies", 
    "Pamara", "Merauder", "Onetwofree", "Biggly", "Drexx", "Grassguzzler", "Thebackup", "Steaktank", "Fshoo", 
    "Bovinebill", "Rawtee", "Aylin", "Sneeziesnorf", "Dreak", "Jordin", "Evilkillers", "Xathas", "Linkado", 
    "Smiteknight", "Rollnmbqs", "Viniss", "Rinnegon", "Elfdefense", "Foxtau", "Tombdeath", "Myhawk", "Numnumcat", 
    "Laudead", "Esatto", "Boffin", "Tikomo", "Huddletree", "Butterboy", "Bolgrand", "Ginius", "Exulthiuss", 
    "Xplol", "Wheeliebear", "Pimenton", "Meditating", "Qyroth", "Lazhar", "Rookon", "Eiris", "Padren", 
    "Erazergus", "Scarlatina", "Holdrim", "Soulbane", "Debilitated", "Doorooid", "Palefire", "Tellarna", 
    "Breathofwing", "Chillaf", "Hulena", "Hyperiann", "Bluebeam", "Daevana", "Adriena", "Aeywynn", "Bluaa", 
    "Chadd", "Leutry", "Mouzer", "Qiner"}
function PTUnitFrame.GenerateFakeStats(group, index)
    local config = group and group.GetTestModeConfig and group:GetTestModeConfig()
    local isEnemy = config and config.enemy == true
    local isPet = config and config.pet == true

    local name = fakeNames[math.random(table.getn(fakeNames))]

    local class = util.GetRandomClass()

    local currentHealth
    local maxHealth = math.random(100, 5000)
    if math.random(10) > 3 then
        currentHealth = math.random(1, maxHealth)
    elseif not isEnemy and math.random(8) == 1 then
        currentHealth = 0
    else
        currentHealth = maxHealth
    end

    local maxPower = math.random(100, 5000)
    if util.ClassPowerTypes[class] ~= "mana" then
        maxPower = 100
    end
    local currentPower = math.random(1, maxPower)

    local debuffType
    local trackedDebuffCount = table.getn(PuppeteerSettings.TrackedDebuffTypes)
    if not isEnemy and trackedDebuffCount > 0 then
        if math.random(1, 10) == 1 then
            debuffType = PuppeteerSettings.TrackedDebuffTypes[math.random(trackedDebuffCount)]
        end
    end

    local raidMark
    if config and config.raidMarks then
        raidMark = math.mod((index or 1) - 1, 8) + 1
    elseif math.random(10) == 1 then
        raidMark = math.random(8)
    end

    local role
    if config and config.assignRoles and group then
        local idx = index or 1
        if group.name == "Party" then
            if idx == 1 then
                role = "Tank"
            elseif idx == 2 then
                role = "Healer"
            else
                role = "Damage"
            end
        elseif group.name == "Raid" then
            local pos = math.mod(idx - 1, 5) + 1
            local sub = math.floor((idx - 1) / 5) + 1
            if pos == 1 and sub <= 2 then
                role = "Tank"
            elseif pos == 2 then
                role = "Healer"
            else
                role = "Damage"
            end
        end
    end

    local online = (isEnemy or isPet) or not (math.random(12) == 1)

    local fakeStats = {
        name = name,
        class = class, 
        currentHealth = currentHealth, 
        maxHealth = maxHealth,
        currentPower = currentPower,
        maxPower = maxPower,
        debuffType = debuffType,
        raidMark = raidMark,
        online = online,
        groupName = group and group.name,
        enemy = isEnemy,
        pet = isPet,
        role = role}
    return fakeStats
end

function PTUnitFrame:GetUnit()
    return self.unit
end

function PTUnitFrame:GetResolvedUnit()
    return not self.isCustomUnit and self.unit or self.guidUnit
end

function PTUnitFrame:GetRootContainer()
    return self.rootContainer
end

function PTUnitFrame:GetContainer()
    return self.container
end

function PTUnitFrame:Show(deferUpdate)
    local identity = PTClientAPI.GetGUID(self:GetResolvedUnit())
    local fake = self:IsFake()
    local refresh = not self:IsShown() or self.shownIdentity ~= identity or self.renderedAsFake ~= fake
    self.shownIdentity = identity
    self.container:Show()
    self.rootContainer:Show()
    if refresh then self.needsFullUpdate = true; self.nativeAuraView = nil end
    if self.needsFullUpdate and not deferUpdate then self:UpdateAll() end
end

function PTUnitFrame:Hide(force)
    if self.hovered and util.IsSuperWowPresent() then SetMouseoverUnit(nil) end
    self.hovered = nil
    if self.hoverOverlay then self.hoverOverlay:Hide() end
    if self.button and self.button.SetAttribute then self.button:SetAttribute("unit", nil) end
    if force or not self:IsTestSlot() then
        self.container:Hide()
        self.rootContainer:Hide()
    elseif self.renderedAsFake == false then
        self.shownIdentity = nil
        self.needsFullUpdate = true
        self:UpdateAll()
    end
end

function PTUnitFrame:IsShown()
    return self.rootContainer:IsShown()
end

function PTUnitFrame:SetOwningGroup(group)
    self.owningGroup = group
    self:Initialize()
    self:GetRootContainer():SetParent(group:GetContainer())
end

function PTUnitFrame:RegisterClicks()
    local buttons = PTOptions.CastWhen == "Mouse Up" and util.GetUpButtons() or util.GetDownButtons()
    self.button:RegisterForClicks(unpack(buttons))
    for _, button in ipairs(self.auraButtons) do
        button:RegisterForClicks(unpack(buttons))
    end
end

function PTUnitFrame:UpdateAll()
    self.needsFullUpdate = nil
    self.nativeAuraView = nil
    self.renderedAsFake = self:IsFake()
    if self.button and self.button.SetAttribute and PTClientAPI.Enabled and PTClientAPI.Capabilities.GUID then
        self.button:SetAttribute("unit", self.hovered and PTOptions.SetMouseover and PTClientAPI.QueryUnit(self:GetResolvedUnit()) or nil)
    end
    self:UpdateAuras()
    self:UpdateHealth()
    self:UpdatePower()
    self:UpdateRange()
    self:UpdateSight()
    self:EvaluateTarget()
    self:UpdateOutline()
    self:UpdateRaidMark()
    self:UpdatePVP()
end

function PTUnitFrame:GetShowDistanceThreshold()
    local threshold = self:GetProfile().ShowDistanceThreshold
    return self:IsEnemy() and threshold.Hostile or threshold.Friendly
end

function PTUnitFrame:GetOutOfRangeThreshold()
    local threshold = self:GetProfile().OutOfRangeThreshold
    return self:IsEnemy() and threshold.Hostile or threshold.Friendly
end

function PTUnitFrame:UpdateRange()
    local wasInRange = self.inRange
    if self:IsFake() then
        self.distance = 0
        self.inRange = true
        if wasInRange ~= self.inRange then
            self:UpdateOpacity()
        end
        self:UpdateRangeText()
        return
    end
    self.distance = self:GetCache():GetDistance()
    self.inRange = math.ceil(self.distance) < self:GetOutOfRangeThreshold()
    if wasInRange ~= self.inRange then
        self:UpdateOpacity()
    end

    self:UpdateRangeText()
end

function PTUnitFrame:UpdateSight()
    if self:IsFake() then
        self.inSight = true
        self.lineOfSightIcon.frame:Hide()
        return
    end
    self.inSight = self:GetCache():IsInSight()
    local frame = self.lineOfSightIcon.frame
    if frame:IsShown() ~= self.inSight then
        local dist = math.ceil(self.distance)
        if not self.inSight and (dist < 80 or UnitIsUnit(self.unit, "target")) then
            frame:Show()
        else
            frame:Hide()
        end
    end
end

local preciseDistance = util.CanClientGetPreciseDistance()
function PTUnitFrame:UpdateRangeText()
    local dist = math.ceil(self.distance)
    local distanceText = self.distanceText
    local text = ""
    if dist >= (preciseDistance and self:GetShowDistanceThreshold() or 28) and dist < 9999 then
        local r, g, b
        if dist > 80 then
            r, g, b = 0.75, 0.75, 0.75
        elseif dist >= self:GetOutOfRangeThreshold() then
            r, g, b = 1, 0.3, 0.3
        else
            r, g, b = 1, 0.6, 0
        end

        local yd = TK("Distance.Yd", "yd")
        if preciseDistance then
            text = text..colorize(dist.." "..yd, r, g, b)
        else
            if dist < 28 then
                text = text..colorize("<"..dist.." "..yd, r, g, b)
            else
                text = text..colorize("28+ "..yd, r, g, b)
            end
        end
    end
    distanceText:SetText(text)
end

function PTUnitFrame:UpdateOpacity()
    local profile = self:GetProfile()
    
    local alpha = 1
    if not self.inRange then
        alpha = alpha * (profile.OutOfRangeOpacity / 100)
    end
    if profile.AlertPercent < math.ceil((self:GetCurrentHealth() / self:GetMaxHealth()) * 100) and 
            table.getn(self:GetAfflictedDebuffTypes()) == 0 then
        alpha = alpha * (profile.NotAlertedOpacity / 100)
    end
    self.container:SetAlpha(alpha)
end

-- Evaluate if the unit of this frame is the target and update the target outline if the state has changed
function PTUnitFrame:EvaluateTarget()
    if self.unit == "target" then -- "target" frames should not show a border since it's obvious they're the target
        return
    end
    local wasTargeted = self.targeted
    self.targeted = UnitIsUnit(self.unit, "target")
    if self.targeted ~= wasTargeted then
        self:UpdateOutline()
    end
end

function PTUnitFrame:UpdateOutline()
    local aggro = self:HasAggro()
    local targeted = self.targeted
    local outline = getTheme().Outline

    local c
    if aggro and targeted then
        c = outline.AggroTarget
    elseif aggro then
        c = outline.Aggro
    elseif targeted then
        c = outline.Target
    end

    if c then
        self:SetOutlineColor(c[1], c[2], c[3], c[4])
    else
        self:SetOutlineColor(nil)
    end
end

function PTUnitFrame:SetOutlineColor(r, g, b, a)
    if r then
        self.targetOutline:Show()
        self.targetOutline:SetBackdropBorderColor(r, g, b, a or 0.96)
    else
        self.targetOutline:Hide()
    end
end

function PTUnitFrame:UpdateRaidMark()
    local unit = self:GetResolvedUnit()
    local fake = self:IsFake()
    if not unit and not fake then
        self.raidMarkIcon.frame:Hide()
        self:AdjustNamePosition()
        return
    end

    if not fake and unit == "target" and not UnitExists("target") then
        self.raidMarkIcon.frame:Hide()
        self:AdjustNamePosition()
        return
    end

    local markIndex
    if fake then
        markIndex = self.fakeStats.raidMark
    else
        markIndex = GetRaidTargetIndex(unit)
    end
    if not markIndex then
        self.raidMarkIcon.frame:Hide()
        self:AdjustNamePosition()
        return
    end
    SetRaidTargetIconTexture(self.raidMarkIcon.icon, markIndex)
    self.raidMarkIcon.frame:Show()
    self:AdjustNamePosition()
end

function PTUnitFrame:UpdatePVP()
    if not self:IsFake() and UnitIsPVP(self.unit) and (not util.IsReallyInInstance() or not UnitIsVisible(self.unit)) then
        local faction = UnitFactionGroup(self.unit)
        if faction == "Alliance" then
            self.pvpIcon.icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-Alliance")
        elseif faction == "Horde" then
            self.pvpIcon.icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
        else
            self.pvpIcon.icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-FFA")
        end
        self.pvpIcon.frame:Show()
    else
        self.pvpIcon.frame:Hide()
    end
end

function PTUnitFrame:Flash()
    local FLASH_TIME = 0.15
    local START_OPACITY = self:GetProfile().FlashOpacity / 100

    self.flashTime = FLASH_TIME
    local frame = self.flashTexture.frame
    frame:Show()
    frame:SetAlpha(START_OPACITY)

    frame.flashTime = FLASH_TIME
    frame.startOpacity = START_OPACITY

    if not frame:GetScript("OnUpdate") then
        frame:SetScript("OnUpdate", PTUnitFrame.Flash_OnUpdate)
    end
end

function PTUnitFrame.Flash_OnUpdate()
    local frame = this
    local self = frame.unitFrame
    local FLASH_TIME = frame.flashTime
    local START_OPACITY = frame.startOpacity
    self.flashTime = self.flashTime - arg1
    frame:SetAlpha(START_OPACITY - (((FLASH_TIME - self.flashTime) / FLASH_TIME) * START_OPACITY))

    if self.flashTime <= 0 then
        frame:Hide()
        frame:SetScript("OnUpdate", nil)
    end
end

-- If direct healing is nil, it will be assumed that all the incoming healing is direct healing
function PTUnitFrame:SetIncomingHealing(incomingHealing, incomingDirectHealing)
    self.incomingHealing = incomingHealing
    self.incomingDirectHealing = incomingDirectHealing or incomingHealing
    self:UpdateHealth()
end

function PTUnitFrame:UpdateIncomingHealing()
    if self:IsFake() then
        self:SetIncomingHealing(0)
        return
    end
    if PTHealPredict then
        local _, guid = UnitExists(self:GetUnit())
        self:SetIncomingHealing(PTHealPredict.GetIncomingHealing(guid))
    else
        local name = UnitName(self:GetUnit())
        self:SetIncomingHealing(Puppeteer.HealComm:getHeal(name))
    end
end

function PTUnitFrame:GetCurrentHealth()
    if self:IsFake() then
        if not self.fakeStats.online then
            return 0
        end
        return self.fakeStats.currentHealth
    end
    return UnitHealth(self.unit)
end

function PTUnitFrame:GetMaxHealth()
    if self:IsFake() then
        return self.fakeStats.maxHealth
    end
    return UnitHealthMax(self.unit)
end

function PTUnitFrame:GetCurrentPower()
    if self:IsFake() then
        return self.fakeStats.currentPower
    end
    return UnitMana(self.unit)
end

function PTUnitFrame:GetMaxPower()
    if self:IsFake() then
        return self.fakeStats.maxPower
    end
    return UnitManaMax(self.unit)
end

function PTUnitFrame:ShouldShowMissingHealth()
    local profile = self:GetProfile()
    local currentHealth = self:GetCurrentHealth()
    if currentHealth == 0 then
        return false
    end
    local missingHealth = self:GetMaxHealth() - currentHealth
    return (missingHealth > 0 or profile.AlwaysShowMissingHealth) and profile.MissingHealthDisplay ~= "Hidden" 
                and (profile.ShowEnemyMissingHealth or not self:IsEnemy()) 
                and (self:IsFake() or (not UnitIsGhost(self.unit) and UnitIsConnected(self.unit)))
end

-- Used for custom colors in profiles.
-- Valid Colors:
-- "White" - Uses crisp off-white theme color
-- "Class" - Uses the unit's class color
-- "Default" - Does not color the text
-- Array RGB - Colors the text as the RGB values
function PTUnitFrame:ColorizeText(inputText, color)
    if color == "White" then
        return colorize(inputText, getTheme().Text.NameWhite)
    elseif color == "Class" then
        local r, g, b = util.GetClassColor(self:GetClass())
        return colorize(inputText, r, g, b)
    elseif type(color) == "table" then
        return colorize(inputText, color)
    end
    return inputText
end

function PTUnitFrame:UpdateHealth()
    local theme = getTheme()
    local textTheme = theme.Text
    local fake = self:IsFake()
    if not UnitExists(self.unit) and not fake then
        if self.isCustomUnit or self.unit == "target" then
            self.healthText:SetText(colorize(self.unit ~= "target" and TK("UnitStatus.Too Far", "Too Far") or "", textTheme.StatusOffline))
            self.missingHealthText:SetText("")
            self:SetHealthBarValue(0)
            self.powerBar:SetValue(0)
            self:UpdateOpacity()
            self:AdjustHealthPosition()
        end
        if self.unit == "target" then
            self.nameText:SetText("")
        end
        return
    end
    local profile = self:GetProfile()
    local unit = self.unit

    local fakeOnline = self.fakeStats.online
    
    local currentHealth = self:GetCurrentHealth()
    local maxHealth = self:GetMaxHealth()
    
    local unitName = self:GetName()

    self:UpdateOpacity() -- May be changed further down

    if not UnitIsConnected(unit) and (not fake or not fakeOnline) then
        self.nameText:SetText(colorize(unitName, textTheme.NameMuted))
        self.healthText:SetText(colorize(TK("UnitStatus.Offline", "Offline"), textTheme.StatusOffline))
        self.missingHealthText:SetText("")
        if self.roleIcon then
            self.roleIcon.icon:SetAlpha(0.42)
        end
        self:SetHealthBarValue(0)
        self.powerBar:SetValue(0)
        self:UpdateOpacity()
        self:AdjustHealthPosition()
        return
    end

    local enemy = self:IsEnemy()

    -- Set Name and its colors
    local nameText
    if self:IsPlayer() then
        local r, g, b
        if profile.ShowDebuffColorsOn == "Name" and not enemy then
            r, g, b = self:GetDebuffColor()
        end
        if r then
            nameText = colorize(unitName, r, g, b)
        else
            nameText = self:ColorizeText(unitName, profile.NameText.Color)
        end
    else -- Unit is not a player
        if enemy then
            nameText = colorize(unitName, textTheme.NameEnemy)
        else -- Unit is not an enemy
            local r, g, b
            if profile.ShowDebuffColorsOn == "Name" then
                r, g, b = self:GetDebuffColor()
            end
            if r then
                nameText = colorize(unitName, r, g, b)
            else
                nameText = colorize(unitName, textTheme.NameWhite)
            end
        end
    end
    self.nameText:SetText(nameText)

    local healthText = self.healthText
    local missingHealthText = self.missingHealthText

    -- Set Health Status
    if currentHealth <= 0 then -- Unit Dead
        local cache = self:GetCache()
        local text
        if cache:IsBeingResurrected() then
            if cache:GetResurrectionCasts() > 1 then
                text = colorize(TK("UnitStatus.DEAD", "DEAD"), textTheme.StatusResurrectingMulti)
            else
                text = colorize(TK("UnitStatus.DEAD", "DEAD"), textTheme.StatusResurrecting)
            end
        else
            text = colorize(TK("UnitStatus.DEAD", "DEAD"), textTheme.StatusDead)
        end

        -- Check for Feign Death so the healer doesn't get alarmed
        local feign = self:GetCache():HasBuffIDOrName(PTSpells.IDs.FEIGN_DEATH, PTSpells.GetName(PTSpells.IDs.FEIGN_DEATH))
        if feign then
            text = TK("UnitStatus.Feign", "Feign")
            if self.roleIcon then
                self.roleIcon.icon:SetAlpha(profile.RoleIcon:GetAlpha())
            end
        else
            self.nameText:SetText(colorize(unitName, textTheme.NameMuted))
            if self.roleIcon then
                self.roleIcon.icon:SetAlpha(0.42)
            end
        end

        healthText:SetText(text)
        missingHealthText:SetText("")
        self:SetHealthBarValue(0)
        self.powerBar:SetValue(0)
        if self.lastHealthPercent > 0 and not self:IsEnemy() then
            if not feign then
                self:Flash()
            end
            self.lastHealthPercent = 0
        end
    elseif not fake and UnitIsGhost(unit) then
        self.nameText:SetText(colorize(unitName, textTheme.NameMuted))
        if self.roleIcon then
            self.roleIcon.icon:SetAlpha(0.42)
        end
        healthText:SetText(colorize(TK("UnitStatus.Ghost", "Ghost"), textTheme.StatusGhost))
        missingHealthText:SetText("")
        self:SetHealthBarValue(0)
        self.powerBar:SetValue(0)
    else -- Unit Not Dead
        if self.roleIcon then
            self.roleIcon.icon:SetAlpha(profile.RoleIcon:GetAlpha())
        end
        local text = ""
        local missingText = ""
        if profile.HealthDisplay == "Health/Max Health" then
            text = currentHealth.."/"..maxHealth
        elseif profile.HealthDisplay == "Health" then
            text = currentHealth
        elseif profile.HealthDisplay == "% Health" then
            text = math.floor((currentHealth / maxHealth) * 100).."%"
        end
        
        if profile.ShowDebuffColorsOn == "Health" then
            local r, g, b = self:GetDebuffColor()
            if r then
                text = colorize(text, r, g, b)
            end
        end
        if self.hovered then
            text = colorize(text, 1, 1, 1)
        end

        local missingHealth = math.floor(maxHealth - currentHealth)

        if self:ShouldShowMissingHealth() then
            local missingHealthStr
            if profile.MissingHealthDisplay == "-Health" then
                missingHealthStr = "-"..missingHealth
            elseif profile.MissingHealthDisplay == "-% Health" then
                missingHealthStr = "-"..math.ceil((missingHealth / maxHealth) * 100).."%"
            end

            if profile.MissingHealthInline then
                if text ~= "" then
                    text = text..self:ColorizeText(" ("..missingHealthStr..")", profile.HealthTexts.Missing.Color)
                end
            else
                missingText = self:ColorizeText(missingHealthStr, profile.HealthTexts.Missing.Color)
            end
        end

        healthText:SetText(text)
        missingHealthText:SetText(missingText)

        self:SetHealthBarValue(currentHealth / maxHealth)

        local healthPercent = (currentHealth / maxHealth) * 100
        if healthPercent < self.lastHealthPercent - profile.FlashThreshold and not self:IsEnemy() then
            self:Flash()
        end
        self.lastHealthPercent = healthPercent

        if self:GetCache():HasBuffIDOrName(PTSpells.IDs.SPIRIT_OF_REDEMPTION, PTSpells.GetName(PTSpells.IDs.SPIRIT_OF_REDEMPTION)) then
            healthText:SetText(colorize(TK("UnitStatus.Spirit", "Spirit"), textTheme.StatusSpirit))
        end
    end

    self:UpdateOpacity()
    self:AdjustHealthPosition()
end

function PTUnitFrame:ResolveHealthBarColor(value)
    local theme = getTheme()
    local profile = self:GetProfile()
    local enemy = self:IsEnemy()
    local hbc = enemy and profile.EnemyHealthBarColor or profile.HealthBarColor
    if hbc == "Class" then
        if enemy then
            local c = theme.HostileBarColor
            return c[1], c[2], c[3]
        elseif not self:IsPlayer() then
            local c = theme.PetBarColor
            return c[1], c[2], c[3]
        else
            local class = self:GetClass()
            local c = class and theme.ClassBarColors[class]
            if c then
                return c[1], c[2], c[3]
            end
            return util.GetClassColor(class)
        end
    elseif hbc == "Hostile" then
        local c = theme.HostileBarColor
        return c[1], c[2], c[3]
    elseif hbc == "Green" then
        local c = theme.GreenBarColor
        return c[1], c[2], c[3]
    elseif hbc == "Green To Red" then
        return util.InterpolateColorsNoTable(theme.GreenToRedColors, value)
    end
    local c = theme.GreenBarColor
    return c[1], c[2], c[3]
end

function PTUnitFrame:ResolveHealthBackdropColor(value, r, g, b, feign)
    local bd = getTheme().Backdrop
    if value == 0 and not feign then
        local c = bd.HealthBgDead
        return c[1], c[2], c[3], c[4]
    elseif value < 0.3 and not self:IsEnemy() and not feign then
        local c = bd.HealthBgLow
        return c[1], c[2], c[3], c[4]
    end
    return 0.055 + (r or 0) * 0.14, 0.06 + (g or 0) * 0.14, 0.075 + (b or 0) * 0.14, 0.94
end

function PTUnitFrame:SetHealthBarValue(value)
    local theme = getTheme()
    local unit = self.unit
    local healthBar = self.healthBar
    local incomingHealthBar = self.incomingHealthBar
    local incomingDirectHealthBar = self.incomingDirectHealthBar
    local incomingHealText = self.incomingHealText
    local incomingHealing = self.incomingHealing
    local incomingDirectHealing = self.incomingDirectHealing
    local profile = self:GetProfile()
    local enemy = self:IsEnemy()

    healthBar:SetValue(value)

    local healthIncMaxRatio = 0
    local healthIncDirectMaxRatio = 0

    if incomingHealing > 0 then
        healthIncMaxRatio = value + (incomingHealing / self:GetMaxHealth())
        healthIncDirectMaxRatio = value + (incomingDirectHealing / self:GetMaxHealth())
        incomingHealthBar:SetValue(healthIncMaxRatio)
        incomingDirectHealthBar:SetValue(healthIncDirectMaxRatio)
        if profile.IncomingHealDisplay == "Overheal" then
            if healthIncMaxRatio > 1 then
                incomingHealText:SetText("+"..math.ceil(self:GetCurrentHealth() + incomingHealing - self:GetMaxHealth()))
                local rgb = incomingDirectHealing > 0 and profile.IncomingHealText.Color or 
                    profile.IncomingHealText.IndirectColor
                incomingHealText:SetTextColor(rgb[1], rgb[2], rgb[3])
            else
                incomingHealText:SetText("")
            end
        elseif profile.IncomingHealDisplay == "Heal" then
            incomingHealText:SetText("+"..math.ceil(incomingHealing))
            local rgb = incomingDirectHealing > 0 and profile.IncomingHealText.Color or 
                    profile.IncomingHealText.IndirectColor
            incomingHealText:SetTextColor(rgb[1], rgb[2], rgb[3])
        else
            incomingHealText:SetText("")
        end
    else -- No incoming healing
        incomingHealthBar:SetValue(0)
        incomingDirectHealthBar:SetValue(0)
        incomingHealText:SetText("")
    end
    incomingHealthBar:SetAlpha(0.36)
    incomingDirectHealthBar:SetAlpha(0.42)

    local r, g, b
    
    if profile.ShowDebuffColorsOn == "Health Bar" then
        r, g, b = self:GetDebuffColor()
    end

    if UnitIsCharmed(unit) and enemy then
        r, g, b = 0.25, 0.25, 0.25
    end
    
    if r == nil then -- If there's no debuff color, proceed to normal colors
        r, g, b = self:ResolveHealthBarColor(value)

        if healthIncMaxRatio > 1 then
            local brightenFactor = math.min(((healthIncMaxRatio - 1) / 4) + 1, 1.25)
            r = math.min(r * brightenFactor, 1)
            g = math.min(g * brightenFactor, 1)
            b = math.min(b * brightenFactor, 1)
        end
    end
    healthBar:SetStatusBarColor(r, g, b)
    local incColor = theme.IncomingHealColor
    incomingHealthBar:SetStatusBarColor(incColor[1], incColor[2], incColor[3])
    incomingDirectHealthBar:SetStatusBarColor(incColor[1], incColor[2], incColor[3])

    local feign = self:GetCache():HasBuffIDOrName(PTSpells.IDs.FEIGN_DEATH, PTSpells.GetName(PTSpells.IDs.FEIGN_DEATH))
    local bg = healthBar.background
    local br, bgc, bb, ba = self:ResolveHealthBackdropColor(value, r, g, b, feign)
    bg:SetTexture(br, bgc, bb, ba)
end

-- Returns the r, g, b of the current dispellable debuff color, or nil if none
function PTUnitFrame:GetDebuffColor()
    local enemy = self:IsEnemy()
    if not enemy then -- Do not display debuff colors for enemies
        for _, trackedDebuffType in ipairs(PuppeteerSettings.TrackedDebuffTypes) do
            if self:GetTrackedDebuffTypes()[trackedDebuffType] then
                local debuffTypeColor = PuppeteerSettings.DebuffTypeColors[trackedDebuffType]
                return debuffTypeColor[1], debuffTypeColor[2], debuffTypeColor[3]
            end
        end
    end

    local fake = self:IsFake()
    if not enemy and fake and self.fakeStats.debuffType then
        local debuffTypeColor = PuppeteerSettings.DebuffTypeColors[self.fakeStats.debuffType]
        return debuffTypeColor[1], debuffTypeColor[2], debuffTypeColor[3]
    end
end

function PTUnitFrame:UpdatePower()
    local profile = self:GetProfile()
    local unit = self.unit
    local powerBar = self.powerBar
    local fake = self:IsFake()
    local class = fake and self.fakeStats.class or util.GetClass(unit)
    local currentPower = self:GetCurrentPower()
    local maxPower = self:GetMaxPower()

    if not UnitExists(self.unit) and not fake then
        powerBar:SetValue(0)
        self.powerText:SetText("")
        return
    end
    
    local powerColor = fake and util.PowerColors[util.ClassPowerTypes[class or "WARRIOR"]] or util.GetPowerColor(unit)

    powerBar:SetValue(currentPower / maxPower)
    powerBar:SetStatusBarColor(powerColor[1], powerColor[2], powerColor[3])
    local text = ""
    if profile.PowerDisplay == "Power" then
        text = currentPower
    elseif profile.PowerDisplay == "Power/Max Power" then
        text = currentPower.."/"..maxPower
    elseif profile.PowerDisplay == "% Power" then
        if maxPower == 0 then
            maxPower = 1
        end
        text = math.floor((currentPower / maxPower) * 100).."%"
    end
    self.powerText:SetText(text)
end

AuraTooltip = CreateFrame("GameTooltip", "PTAuraTooltip", UIParent, "GameTooltipTemplate")
local function applyAuraTooltipStyle()
    if PTGuiTheme then
        local C = PTGuiTheme.Colors
        PTGuiTheme.ApplyFlatBackdrop(AuraTooltip, C.BG_MENU, C.BORDER_DEFAULT)
    end
end
AuraTooltip:SetClampedToScreen(true)
applyAuraTooltipStyle()
AuraTooltip:SetScript("OnShow", applyAuraTooltipStyle)

local AURA_DURATION_TEXT_FLASH_THRESHOLD = 5
local AURA_DURATION_TEXT_LOW_THRESHOLD = 30
-- A map of all seconds below the flash threshold to an array of colors to interpolate
local durationTextFlashColorsRange
if util.HasAuraTimers() then
    local flashColorsReset = {{1, 1, 0.75}, {1, 0.7, 0.55}, {1, 0.6, 0.6}}
    local flashColors = {{1, 1, 0.25}, {1, 0.6, 0.35}, {1, 0.4, 0.4}}

    local textFlashColors = {}
    for i = 0, AURA_DURATION_TEXT_FLASH_THRESHOLD + 1 do
        textFlashColors[i] = {}
        textFlashColors[i][1] = util.InterpolateColors(flashColors, 
            (AURA_DURATION_TEXT_FLASH_THRESHOLD - i) / AURA_DURATION_TEXT_FLASH_THRESHOLD)
        textFlashColors[i][2] = util.InterpolateColors(flashColorsReset, 
        (AURA_DURATION_TEXT_FLASH_THRESHOLD - i) / AURA_DURATION_TEXT_FLASH_THRESHOLD)
    end
    durationTextFlashColorsRange = {}
    for seconds, colors in pairs(textFlashColors) do
        durationTextFlashColorsRange[seconds] = {colors[2], colors[1]}
    end
end
function PTUnitFrame:AllocateAura()
    local frame = CreateFrame("Frame", nil, self.auraPanel)
    frame.unitFrame = self
    
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = CreateFrame("Frame", nil, frame)
    border:SetFrameLevel(frame:GetFrameLevel() + 1)
    border:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
    border:SetBackdropBorderColor(0.05, 0.05, 0.05, 0.9)
    border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
    border.SetVertexColor = function(self, r, g, b, a)
        self:SetBackdropBorderColor(r, g, b, a or 1)
    end
    local stackText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    stackText:SetTextColor(1, 1, 1)
    stackText:SetShadowOffset(0, 0)

    -- Duration display, only used when SuperWoW is present
    if util.HasAuraTimers() then
        local duration = PTClientAPI.CreateCooldown and PTClientAPI.CreateCooldown(frame)
        duration = duration or CreateFrame("Model", nil, frame, "CooldownFrameTemplate")
        duration.noCooldownCount = true
        duration:SetAlpha(0.8)
        local durationOverlayFrame = CreateFrame("Frame", nil, frame)
        durationOverlayFrame:SetFrameLevel(durationOverlayFrame:GetFrameLevel() + 1)
        local durationText = durationOverlayFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        durationText:SetPoint("BOTTOMLEFT", durationOverlayFrame, "BOTTOMLEFT", 0, 0)
        durationText.SetSeconds = function(self, seconds)
            self.seconds = seconds
            if seconds == nil then
                self:SetText("")
                return
            end
            self:SetText(seconds <= 60 and seconds or math.ceil(seconds / 60).."m")
            self:SetFont(PTGuiTheme and PTGuiTheme.GetFont() or "Fonts\\FRIZQT__.TTF", math.ceil(frame:GetHeight() * 
                (seconds < 540 and (seconds < 10 and 0.6 or 0.45) or 0.35)), "OUTLINE")
        end
        duration.UpdateText = function()
            local seconds = duration.seconds
            local secondsPrecise = duration.secondsPrecise
            durationText:SetSeconds(seconds)
            if seconds <= AURA_DURATION_TEXT_FLASH_THRESHOLD then
                durationText:SetTextColor(
                    util.InterpolateColorsNoTable(durationTextFlashColorsRange[seconds], 
                    secondsPrecise - seconds))
            elseif seconds <= AURA_DURATION_TEXT_LOW_THRESHOLD then
                durationText:SetTextColor(1, 1, 0.25)
            else
                durationText:SetTextColor(1, 1, 1)
            end
            duration:SetScript("OnUpdate", nil)
        end
        local SetSequenceTime = duration.SetSequenceTime
        local GetTime = GetTime
        local function updateModel()
            if duration.stopping == 0 then
                duration:SetAlpha(0.8)
                local time = GetTime()
                local progress = (time - duration.start) / duration.duration
                if progress < 1.0 then
                    SetSequenceTime(duration, 0, 1000 - (progress * 1000))
                    local secondsPrecise = duration.start - time + duration.duration
                    local seconds = math.floor(secondsPrecise)
                    if seconds <= (duration.displayAt or AURA_DURATION_TEXT_FLASH_THRESHOLD) then
                        if durationText.seconds ~= seconds or seconds <= AURA_DURATION_TEXT_FLASH_THRESHOLD then
                            -- You don't want to know why it's gotta be done like this..
                            -- (If you're insane and you do, it's because otherwise the text will disappear for one frame otherwise)
                            duration.seconds = seconds
                            duration.secondsPrecise = secondsPrecise
                            duration:SetScript("OnUpdate", duration.UpdateText)
                        end
                    elseif durationText.seconds ~= nil then
                        durationText:SetSeconds(nil)
                    end
                    return
                end
                durationText:SetSeconds(nil)
                SetSequenceTime(duration, 0, 0)
            end
        end
        if duration.nativeCooldown then
            PTClientAPI.TrackCooldown(duration, function(time)
                local remaining = (duration.nativeStart or 0) + (duration.nativeDuration or 0) - time
                local seconds = math.max(0, math.floor(remaining))
                if remaining > 0 and seconds <= (duration.displayAt or AURA_DURATION_TEXT_FLASH_THRESHOLD) then
                    if durationText.seconds ~= seconds or seconds <= AURA_DURATION_TEXT_FLASH_THRESHOLD then
                        duration.seconds, duration.secondsPrecise = seconds, remaining
                        duration.UpdateText()
                    end
                elseif durationText.seconds ~= nil then durationText:SetSeconds(nil) end
            end)
        else duration:SetScript("OnUpdateModel", updateModel) end
        return {["frame"] = frame, ["icon"] = icon, ["border"] = border, ["stackText"] = stackText, ["overlay"] = durationOverlayFrame, 
            ["durationText"] = durationText, ["duration"] = duration}
    end
    return {["frame"] = frame, ["icon"] = icon, ["border"] = border, ["stackText"] = stackText}
end

-- Get an icon from the available pool. Automatically inserts into the used pool.
function PTUnitFrame:GetUnusedAura()
    local aura
    if table.getn(self.auraIconPool) > 0 then
        aura = table.remove(self.auraIconPool, table.getn(self.auraIconPool))
    else
        aura = self:AllocateAura()
    end
    aura.frame:SetAlpha(aura.frame:GetParent():GetAlpha())
    aura.button = self:GetUnusedAuraButton()
    aura.button.AuraOwner = aura
    aura.button:Show()
    table.insert(self.auraIcons, aura)
    return aura
end

function PTUnitFrame:GetUnusedAuraButton()
    local button
    if table.getn(self.auraButtonPool) > 0 then
        button = table.remove(self.auraButtonPool, table.getn(self.auraButtonPool))
    else
        button = CreateFrame("Button", nil, self.button)
        button:RegisterForClicks(unpack(PTOptions.CastWhen == "Mouse Up" and util.GetUpButtons() or util.GetDownButtons()))
        button.unitFrame = self
        button:SetScript("OnClick", PTUnitFrame.AuraButton_OnClick)
        button:SetScript("OnMouseDown", PTUnitFrame.AuraButton_OnMouseDown)
        button:SetScript("OnMouseUp", PTUnitFrame.AuraButton_OnMouseUp)
        button:SetScript("OnEnter", PTUnitFrame.AuraButton_OnEnter)
        button:SetScript("OnLeave", PTUnitFrame.AuraButton_OnLeave)
        table.insert(self.auraButtons, button)
    end
    return button
end

function PTUnitFrame.AuraButton_OnClick()
    local ufButton = this.unitFrame.button
    if MouseIsOver(ufButton) then
        ufButton:GetScript("OnClick")()
    end
end

function PTUnitFrame.AuraButton_OnMouseDown()
    local ufButton = this.unitFrame.button
    if MouseIsOver(ufButton) then
        this:ClearAllPoints()
        this:SetAllPoints(ufButton)
        this.IsHeld = true
        ufButton:GetScript("OnMouseDown")()
    end
end

function PTUnitFrame.AuraButton_OnMouseUp()
    this:ClearAllPoints()
    this.IsHeld = nil
    if this.AuraOwner then
        this:SetAllPoints(this.AuraOwner.frame)
    else
        local this = this
        PTUtil.RunLater(function()
            this:Hide()
            
            table.insert(this.unitFrame.auraButtonPool, this)
        end)
    end
    this.unitFrame.button:GetScript("OnMouseUp")()
end

function PTUnitFrame.AuraButton_OnEnter()
    local ufButton = this.unitFrame.button
    if this.AuraOwner then
        this.unitFrame:ApplyAuraTooltip(this.AuraOwner.frame)
    end
    if MouseIsOver(ufButton) then
        ufButton:GetScript("OnEnter")()
    end
end

function PTUnitFrame.AuraButton_OnLeave()
    AuraTooltip:Hide()
    this.unitFrame.button:GetScript("OnLeave")()
end

function PTUnitFrame:ReleaseAuras(retain)
    if table.getn(self.auraIcons) == 0 then
        return
    end
    -- Release all icons back to the icon pool
    for _, aura in ipairs(self.auraIcons) do
        if retain and aura.frame.auraData and aura.frame.auraData.classic then
            self.retainedAuras = self.retainedAuras or {}
            self.retainedAuras[aura.frame.auraData] = aura
        else
        local frame = aura.frame
        frame:Hide()
        frame.auraData = nil
        frame:ClearAllPoints()

        local icon = aura.icon
        icon:ClearAllPoints()

        local stackText = aura.stackText
        stackText:ClearAllPoints()
        stackText:SetText("")

        local button = aura.button
        aura.button = nil
        button.AuraOwner = nil
        if not button.IsHeld then -- Don't release button if the user is currently holding it
            button:ClearAllPoints()
            button:Hide()
            table.insert(self.auraButtonPool, button)
        end

        if util.HasAuraTimers() then
            aura.durationText:SetSeconds(nil)
            CooldownFrame_SetTimer(aura.duration, 0, 0, 0)
        end

        table.insert(self.auraIconPool, aura)
        aura.renderState = nil
        end
    end
    self.auraIcons = compost:Erase(self.auraIcons)
end

function PTUnitFrame:GetAuraComponent(data)
    local component = self.retainedAuras and self.retainedAuras[data]
    if component then
        self.retainedAuras[data] = nil
        table.insert(self.auraIcons, component)
        return component
    end
    return self:GetUnusedAura()
end

function PTUnitFrame:ReleaseUnusedAuras()
    if not self.retainedAuras or not next(self.retainedAuras) then return end
    local displayed = self.auraIcons
    self.auraIcons = compost:GetTable()
    for data, component in pairs(self.retainedAuras) do
        table.insert(self.auraIcons, component)
        self.retainedAuras[data] = nil
    end
    self:ReleaseAuras()
    compost:Reclaim(self.auraIcons)
    self.auraIcons = displayed
end

do
    local trackedBuffs = PuppeteerSettings.TrackedBuffs
    function PTUnitFrame.BuffSorter(a, b)
        return trackedBuffs[a.name] < trackedBuffs[b.name]
    end
end

do
    local trackedDebuffs = PuppeteerSettings.TrackedDebuffs
    function PTUnitFrame.DebuffSorter(a, b)
        return trackedDebuffs[a.name] < trackedDebuffs[b.name]
    end
end
local enemyDebuffSorter = function(a, b)
    if a.time and not b.time then
        return true
    end
    if not a.time and b.time then
        return false
    end
    if not a.time and not b.time then
        return a.name > b.name
    end
    if UnitIsUnit(a.time.owner, "player") and not UnitIsUnit(b.time.owner, "player") then
        return true
    end
    if not UnitIsUnit(a.time.owner, "player") and UnitIsUnit(b.time.owner, "player") then
        return false
    end
    return (a.time.startTime + a.time.duration) < (b.time.startTime + b.time.duration)
end
function PTUnitFrame:UpdateAuras()
    Puppeteer.StartTiming("UFUpdateAuras")
    local profile = self:GetProfile()
    local unit = self.unit
    local enemy = self:IsEnemy()

    self:ReleaseAuras(self:GetCache().NativeAuras and profile.AuraTracker.Height >= 1)

    if profile.AuraTracker.Height < 1 then
        return
    end

    local cache = self:GetCache()

    if cache.HasImportantDebuff then
        if not self.highlightBorder then
            self.highlightBorder = PTGuiLib.Get("puppeteer_highlight_border")
            self.highlightBorder:AttachToUnitFrame(self)
        end
    else
        if self.highlightBorder then
            self.highlightBorder:Dispose()
            self.highlightBorder = nil
        end
    end
    
    local trackedBuffs = PuppeteerSettings.TrackedBuffs

    local buffs = compost:GetTable() -- Buffs that are tracked because of matching name
    for name, array in pairs(cache.BuffsMap) do
        if trackedBuffs[name] or enemy then
            util.AppendArrayElements(buffs, array)
        end
    end

    if not enemy then
        table.sort(buffs, self.BuffSorter)
    end
    

    local trackedDebuffs = PuppeteerSettings.TrackedDebuffs
    local trackedDebuffTypes = PuppeteerSettings.TrackedDebuffTypesSet

    local debuffs = compost:GetTable() -- Debuffs that are tracked because of matching name, later combined with typed debuffs
    local typedDebuffs = compost:GetTable() -- Debuffs that are tracked because it's a tracked type (like "Magic" or "Disease")
    for name, array in pairs(cache.DebuffsMap) do
        if trackedDebuffs[name] or enemy then
            util.AppendArrayElements(debuffs, array)
        else
            -- Check if debuff is a tracked type
            for _, debuff in ipairs(array) do
                if trackedDebuffTypes[debuff.type] then
                    table.insert(typedDebuffs, debuff)
                end
            end
        end
    end

    if not enemy then
        table.sort(debuffs, self.DebuffSorter)
        util.AppendArrayElements(debuffs, typedDebuffs)
    elseif util.HasAuraTimers() then
        table.sort(debuffs, enemyDebuffSorter)
    end

    local auraTrackerProps = profile.AuraTracker
    local width = auraTrackerProps.Width == "Anchor" and auraTrackerProps:GetAnchorComponent(self):GetWidth() or auraTrackerProps.Width
    local auraSize = auraTrackerProps.Height
    local origSize = auraSize
    local spacing = profile.TrackedAurasSpacing
    local origSpacing = spacing
    local auraCount = table.getn(buffs) + table.getn(debuffs)

    -- If there's not enough space, shrink until all auras fit
    while ((auraSize * auraCount) + (spacing * (auraCount - 1)) > width) and auraSize >= 1 do
        auraSize = auraSize - 1
        spacing = (auraSize / origSize) * origSpacing
    end

    local xOffset = 0
    local yOffset = profile.TrackedAurasAlignment == "TOP" and 0 or origSize - auraSize
    for _, buff in ipairs(buffs) do
        local aura = self:GetAuraComponent(buff)
        self:CreateAura(aura, buff, xOffset, -yOffset, "Buff", auraSize)
        xOffset = xOffset + auraSize + spacing
    end
    xOffset = 0
    for _, debuff in ipairs(debuffs) do
        local aura = self:GetAuraComponent(debuff)
        self:CreateAura(aura, debuff, xOffset, -yOffset, "Debuff", auraSize)
        xOffset = xOffset - auraSize - spacing
    end
    compost:Reclaim(buffs)
    compost:Reclaim(debuffs)
    compost:Reclaim(typedDebuffs)
    self:ReleaseUnusedAuras()
    Puppeteer.EndTiming("UFUpdateAuras")
end

function PTUnitFrame:ApplyAuraTooltip(auraFrame)
    local index = auraFrame.auraIndex
    local type = auraFrame.auraType
    local auraData = auraFrame.auraData

    local tooltip = AuraTooltip
    local cache = self:GetCache()
    tooltip:SetOwner(auraFrame, "ANCHOR_BOTTOMLEFT")
    local unit = self:GetResolvedUnit()
    if auraData then
        if type == "Buff" then
            tooltip:SetUnitBuff(unit, index)
        else
            tooltip:SetUnitDebuff(unit, index)
        end
        local auraTime = auraData.time
        if auraTime then
            local seconds = math.floor(auraTime.startTime - GetTime() + auraTime.duration)
            local time
            local format
            if seconds < 60 then
                time = seconds
                if time == 1 then
                    format = SPELL_TIME_REMAINING_SEC
                else
                    format = SPELL_TIME_REMAINING_SEC_P1
                end
            else
                time = math.ceil(seconds / 60)
                format = SPELL_TIME_REMAINING_MIN_P1
            end
            if auraTime.ownerName and seconds > -10 then
                tooltip:AddDoubleLine(string.format(format, time), T("Caster: ")..auraTime.ownerName)
                --if not auraTime.nampower then
                --    tooltip:AddLine("Not From Nampower")
                --end
            else
                tooltip:AddLine(string.format(format, time))
            end
        end
        applyAuraTooltipStyle()
        tooltip:Show()
    else
        Puppeteer.print(colorize("Hovered over phantom aura!", 1, 0.3, 0.3))
        Puppeteer.print("Unit: "..self:GetUnit())
        Puppeteer.print("Aura: "..index.." ("..type..")")
        local lastIndex = 0
        for i = 1, 33 do
            local aura = (type == "Buff" and cache.Buffs or cache.Debuffs)[i]
            if not aura then
                lastIndex = i - 1
                break
            end
        end
        Puppeteer.print("Final index: "..lastIndex)
    end
end

local debuffTypeBorderColors = {
    ["Magic"] = {0.24, 0.58, 0.96},
    ["Curse"] = {0.64, 0.34, 0.92},
    ["Disease"] = {0.74, 0.54, 0.24},
    ["Poison"] = {0.26, 0.76, 0.34},
    ["Other"] = {0.92, 0.26, 0.28}
}
local selfBorderedBuffs = PTSpells and PTSpells.ResolveSet({
    PTSpells.IDs.RENEW,
    PTSpells.IDs.GREATER_HEAL,
    PTSpells.IDs.REJUVENATION,
    PTSpells.IDs.REGROWTH,
    PTSpells.IDs.BLESSING_OF_SACRIFICE
}) or {}
function PTUnitFrame:CreateAura(component, aura, xOffset, yOffset, type, size)
    local stacks = aura.stacks
    local name = aura.name
    local frame = component.frame
    local state = component.renderState or {}
    local layoutChanged = state.size ~= size or state.x ~= xOffset or state.y ~= yOffset or state.kind ~= type
    if layoutChanged then
    frame:SetWidth(size)
    frame:SetHeight(size)
    frame:SetPoint(type == "Buff" and "TOPLEFT" or "TOPRIGHT", xOffset, yOffset)
    frame:Show()
    end
    frame.unitFrame = self
    frame.aura = component
    frame.auraData = aura
    frame.auraIndex = aura.index
    frame.auraType = type

    local icon = component.icon
    if layoutChanged then icon:SetAllPoints(frame) end
    if state.texture ~= aura.texture then icon:SetTexture(aura.texture) end

    local button = component.button
    if layoutChanged and not button.IsHeld then button:SetAllPoints(frame) end

    if layoutChanged and util.HasAuraTimers() then
        local overlay = component.overlay
        overlay:SetAllPoints()

        local duration = component.duration
        duration:SetAllPoints()
        duration:SetScale(duration.nativeCooldown and 1 or size * 0.0275)
    end
    
    if layoutChanged or state.stacks ~= stacks then
      if stacks > 1 then
        local stackText = component.stackText
        stackText:SetPoint("CENTER", frame, "CENTER", 0, 0)
        stackText:SetFont(PTGuiTheme and PTGuiTheme.GetFont() or "Fonts\\FRIZQT__.TTF", math.ceil(size * (stacks < 10 and 0.75 or 0.6)), "OUTLINE")
        stackText:SetText(stacks)
      else component.stackText:SetText("") end
    end

    local owner = aura.time and aura.time.owner
    local enemy = self:IsEnemy()
    if state.kind ~= type or state.name ~= name or state.debuffType ~= aura.type or state.owner ~= owner or state.enemy ~= enemy then
    if type == "Buff" then
        local border = component.border
        border:Show()
        if selfBorderedBuffs[aura.name] and owner and UnitIsUnit(owner, "player") then
            border:SetVertexColor(1, 0.75, 0.15, 1)
        else
            border:SetVertexColor(0.05, 0.05, 0.05, 0.9)
        end
    else
        local border = component.border
        border:Show()
        local color = debuffTypeBorderColors[aura.type] or debuffTypeBorderColors["Other"]
        if owner and UnitIsUnit(owner, "player") and self:IsEnemy() then
            border:SetVertexColor(1, 0.85, 0.15, 1)
        else
            border:SetVertexColor(color[1], color[2], color[3], 1)
        end
    end
    end

    local timingChanged = state.start ~= (aura.time and aura.time.startTime) or state.duration ~= (aura.time and aura.time.duration)
    if timingChanged then
    if aura.time then
        local startTime = aura.time.startTime
        local endTime = aura.time.endTime
        local duration = aura.time.duration
        if endTime - GetTime() > -4 then -- Don't display duration if the predicted time has lapsed
            local durationUI = component.duration
            component.overlay:Show()

            if durationUI.nativeCooldown then
                durationUI.nativeStart, durationUI.nativeDuration = startTime, duration
                durationUI:SetCooldown(startTime, duration)
            else CooldownFrame_SetTimer(durationUI, startTime, duration, 1) end

            if duration < 60 then
                durationUI.displayAt = PTOptions.ShowAuraTimesAt.Short
            elseif duration <= 60 * 2 then
                durationUI.displayAt = PTOptions.ShowAuraTimesAt.Medium
            else
                durationUI.displayAt = PTOptions.ShowAuraTimesAt.Long
            end

            -- To prevent having a frame where the duration is not updated
            component.durationText:SetSeconds(nil)
            if not durationUI.nativeCooldown then
                util.CallWithThis(durationUI, durationUI:GetScript("OnUpdateModel"))
            end
        end
    elseif component.duration then
        component.duration:Hide()
        component.durationText:SetSeconds(nil)
        component.overlay:Hide()
    end
    end
    state.size, state.x, state.y, state.kind = size, xOffset, yOffset, type
    state.texture, state.stacks, state.name = aura.texture, stacks, name
    state.debuffType, state.owner = aura.type, owner
    state.enemy = enemy
    state.start, state.duration = aura.time and aura.time.startTime, aura.time and aura.time.duration
    component.renderState = state
end

function PTUnitFrame:Initialize()
    local unit = self.unit

    local profile = self:GetProfile()

    -- Container Elements

    local rootContainer = CreateFrame("Frame", "PTUnitFrame_"..unit, UIParent)
    self.rootContainer = rootContainer
    rootContainer:SetPoint("CENTER", 0, 0)

    local container = CreateFrame("Frame", "$parentContainer", rootContainer)
    self.container = container
    container:SetAllPoints(rootContainer)

    local overlayContainer = CreateFrame("Frame", "$parentOverlayContainer", rootContainer)
    self.overlayContainer = overlayContainer
    overlayContainer:SetFrameLevel(container:GetFrameLevel() + 5)
    overlayContainer:SetAllPoints(rootContainer)

    -- Distance Text

    local distanceText = overlayContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self.distanceText = distanceText
    distanceText:SetAlpha(profile.RangeText:GetAlpha())

    local losFrame = CreateFrame("Frame", nil, container)
    losFrame:SetFrameLevel(container:GetFrameLevel() + 3)
    local losIcon = losFrame:CreateTexture(nil, "OVERLAY")
    self.lineOfSightIcon = {frame = losFrame, icon = losIcon}
    losIcon:SetTexture("Interface\\Icons\\Spell_nature_sleep")
    losIcon:SetAlpha(profile.LineOfSightIcon:GetAlpha())
    losFrame:Hide()

    -- Role Icon

    local roleFrame = CreateFrame("Frame", nil, container)
    roleFrame:SetFrameLevel(container:GetFrameLevel() + 3)
    local roleIcon = roleFrame:CreateTexture(nil, "OVERLAY")
    self.roleIcon = {frame = roleFrame, icon = roleIcon}
    roleIcon:SetAlpha(profile.RoleIcon:GetAlpha())
    roleFrame:Hide()

    -- Raid Mark Icon

    local raidMarkFrame = CreateFrame("Frame", nil, container)
    raidMarkFrame:SetFrameLevel(container:GetFrameLevel() + 3)
    local raidMarkIcon = raidMarkFrame:CreateTexture(nil, "OVERLAY")
    self.raidMarkIcon = {frame = raidMarkFrame, icon = raidMarkIcon}
    raidMarkIcon:SetAlpha(profile.RaidMarkIcon:GetAlpha())
    raidMarkIcon:SetTexture("Interface\\TARGETINGFRAME\\UI-RaidTargetingIcons")
    raidMarkFrame:Hide()

    -- PVP Icon

    local pvpFrame = CreateFrame("Frame", nil, container)
    pvpFrame:SetFrameLevel(container:GetFrameLevel() + 4)
    local pvpIcon = pvpFrame:CreateTexture(nil, "OVERLAY")
    self.pvpIcon = {frame = pvpFrame, icon = pvpIcon}
    pvpIcon:SetAlpha(profile.PVPIcon:GetAlpha())
    pvpIcon:SetTexture("Interface\\TargetingFrame\\UI-PVP-Alliance")
    pvpIcon:SetTexCoord(3 / 64, 39 / 64, 2 / 64, 38 / 64)
    pvpFrame:Hide()

    -- Health Bar Element

    local theme = getTheme()
    local bd = theme.Backdrop
    local textTheme = theme.Text

    local healthBar = CreateFrame("StatusBar", "$parentHealthBar", container)
    self.healthBar = healthBar
    healthBar:SetStatusBarTexture(PT.BarStyles[profile.HealthBarStyle] or PT.BarStyles["Solid"])
    healthBar:SetMinMaxValues(0, 1)

    local topSheen = healthBar:CreateTexture(nil, "OVERLAY")
    topSheen:SetTexture("Interface\\Buttons\\WHITE8X8")
    topSheen:SetVertexColor(bd.TopSheen[1], bd.TopSheen[2], bd.TopSheen[3], bd.TopSheen[4])
    topSheen:SetHeight(1)
    topSheen:SetPoint("TOPLEFT", healthBar, "TOPLEFT", 0, 0)
    topSheen:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT", 0, 0)
    self.topSheen = topSheen

    local incomingHealthBar = CreateFrame("StatusBar", "$parentIncomingHealthBar", container)
    self.incomingHealthBar = incomingHealthBar
    incomingHealthBar:SetStatusBarTexture(PT.BarStyles[profile.HealthBarStyle] or PT.BarStyles["Solid"])
    incomingHealthBar:SetMinMaxValues(0, 1)
    incomingHealthBar:SetFrameLevel(healthBar:GetFrameLevel() - 1)

    local incomingDirectHealthBar = CreateFrame("StatusBar", "$parentIncomingDirectHealthBar", container)
    self.incomingDirectHealthBar = incomingDirectHealthBar
    incomingDirectHealthBar:SetStatusBarTexture(PT.BarStyles[profile.HealthBarStyle] or PT.BarStyles["Solid"])
    incomingDirectHealthBar:SetMinMaxValues(0, 1)
    incomingDirectHealthBar:SetFrameLevel(healthBar:GetFrameLevel() - 1)

    -- Name Element

    local name = healthBar:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.nameText = name
    name:SetAlpha(profile.NameText:GetAlpha())

    local bg = container:CreateTexture(nil, "BACKGROUND")
    healthBar.background = bg
    bg:SetAllPoints(healthBar)
    bg:SetTexture(bd.HealthBgBase[1], bd.HealthBgBase[2], bd.HealthBgBase[3], bd.HealthBgBase[4])

    -- Incoming Text
    local incomingHealText = overlayContainer:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.incomingHealText = incomingHealText

    -- Missing Health Text

    local missingHealthText = healthBar:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.missingHealthText = missingHealthText
    missingHealthText:SetAlpha(profile.HealthTexts.Missing:GetAlpha())
    missingHealthText:SetTextColor(textTheme.HealthMissing[1], textTheme.HealthMissing[2], textTheme.HealthMissing[3])

    -- Power Bar Element

    local powerBar = CreateFrame("StatusBar", "$parentPowerStatusBar", container)
    self.powerBar = powerBar
    powerBar:SetStatusBarTexture(PT.BarStyles[profile.PowerBarStyle] or PT.BarStyles["Solid"])
    powerBar:SetMinMaxValues(0, 1)
    powerBar:SetValue(1)
    powerBar:SetStatusBarColor(0.22, 0.52, 0.92)
    powerBar:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8"})
    powerBar:SetBackdropColor(bd.PowerBg[1], bd.PowerBg[2], bd.PowerBg[3], bd.PowerBg[4])
    local powerBarDivider = powerBar:CreateTexture(nil, "OVERLAY")
    powerBarDivider:SetTexture("Interface\\Buttons\\WHITE8X8")
    powerBarDivider:SetVertexColor(bd.PowerDivider[1], bd.PowerDivider[2], bd.PowerDivider[3], bd.PowerDivider[4])
    powerBarDivider:SetHeight(1)
    powerBarDivider:SetPoint("TOPLEFT", powerBar, "TOPLEFT", 0, 0)
    powerBarDivider:SetPoint("TOPRIGHT", powerBar, "TOPRIGHT", 0, 0)
    self.powerBarDivider = powerBarDivider
    local powerText = powerBar:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.powerText = powerText
    powerText:SetAlpha(profile.PowerText:GetAlpha())
    powerText:SetTextColor(textTheme.HealthNormal[1], textTheme.HealthNormal[2], textTheme.HealthNormal[3])

    -- Button Element

    local button = CreateFrame("Button", "$parentButton", healthBar, "UIPanelButtonTemplate")
    self.button = button
    local unitBorder = CreateFrame("Frame", nil, button)
    unitBorder:SetAllPoints(button)
    unitBorder:SetFrameLevel(button:GetFrameLevel())
    unitBorder:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
    unitBorder:SetBackdropBorderColor(bd.CellBorder[1], bd.CellBorder[2], bd.CellBorder[3], bd.CellBorder[4])
    self.unitBorder = unitBorder
    local hoverOverlay = button:CreateTexture(nil, "OVERLAY")
    hoverOverlay:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    hoverOverlay:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    hoverOverlay:SetTexture("Interface\\Buttons\\WHITE8X8")
    hoverOverlay:SetVertexColor(bd.HoverOverlay[1], bd.HoverOverlay[2], bd.HoverOverlay[3], bd.HoverOverlay[4])
    hoverOverlay:Hide()
    self.hoverOverlay = hoverOverlay
    local healthText = button:GetFontString()
    self.healthText = healthText
    healthText:ClearAllPoints()


    healthText = healthBar:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    healthText:SetTextColor(textTheme.HealthNormal[1], textTheme.HealthNormal[2], textTheme.HealthNormal[3])
    self.healthText = healthText

    self:RegisterClicks()
    button:SetScript("OnClick", function()
        local buttonType = arg1
        PT.UnitFrame_OnClick(buttonType, unit, self)
    end)
    button:SetScript("OnMouseDown", function()
        local buttonType = arg1
        PT.CurrentlyHeldButton = buttonType
        PT.ReapplySpellsTooltip()
        self.pressed = true
        self:AdjustHealthPosition()
    end)
    button:SetScript("OnMouseUp", function()
        PT.CurrentlyHeldButton = nil
        PT.ReapplySpellsTooltip()
        self.pressed = false
        self:AdjustHealthPosition()
    end)
    button:SetScript("OnEnter", function()
        local attachTooltipTo
        if PTOptions.SpellsTooltip.AttachTo == "Frame" then
            attachTooltipTo = self.rootContainer
        elseif PTOptions.SpellsTooltip.AttachTo == "Group" then
            attachTooltipTo = self.owningGroup:GetContainer()
        elseif PTOptions.SpellsTooltip.AttachTo == "Screen" then
            attachTooltipTo = UIParent
        else
            attachTooltipTo = self.button
        end
        PT.ApplySpellsTooltip(attachTooltipTo, unit, self.button)
        self.hovered = true
        if self.hoverOverlay then self.hoverOverlay:Show() end
        if PTClientAPI.Enabled and PTClientAPI.Capabilities.GUID and self.button.SetAttribute and PTOptions.SetMouseover then
            self.button:SetAttribute("unit", PTClientAPI.QueryUnit(self:GetResolvedUnit()))
        end
        self:UpdateHealth()
        if PTOptions.SetMouseover and util.IsSuperWowPresent() then
            SetMouseoverUnit(self:GetResolvedUnit())
        end
        PT.Mouseover = self:GetUnit()
        PT.MouseoverFrame = self
        PT.ApplyOverrideBindings()
    end)
    button:SetScript("OnLeave", function()
        PT.HideSpellsTooltip()
        self.hovered = false
        if self.hoverOverlay then self.hoverOverlay:Hide() end
        if self.button.SetAttribute then self.button:SetAttribute("unit", nil) end
        self:UpdateHealth()
        if PTOptions.SetMouseover and util.IsSuperWowPresent() then
            SetMouseoverUnit(nil)
        end
        PT.Mouseover = nil
        PT.MouseoverFrame = nil
        if PT.CurrentlyHeldButton and not util.GetAllButtonsSet()[PT.CurrentlyHeldButton] then
            self.pressed = false
            self:AdjustHealthPosition()
            PT.CurrentlyHeldButton = nil
            PT.ReapplySpellsTooltip()
        end
        PT.RemoveOverrideBindings()
    end)
    button:EnableMouse(true)

    button:SetNormalTexture(nil)
    button:SetHighlightTexture(nil)
    button:SetPushedTexture(nil)

    -- Buff Panel Element

    local buffPanel = CreateFrame("Frame", "$parentBuffPanel", container)
    self.auraPanel = buffPanel
    buffPanel:SetFrameLevel(container:GetFrameLevel() + 2)

    local targetOutline = CreateFrame("Frame", "$parentTargetOutline", rootContainer)
    self.targetOutline = targetOutline
    targetOutline:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = profile.TargetOutline.Thickness})
    targetOutline:SetFrameLevel(container:GetFrameLevel() + 10)
    targetOutline:Hide()

    local flashFrame = CreateFrame("Frame", "$parentFlash", container)
    flashFrame:SetFrameLevel(container:GetFrameLevel() + 9)
    flashFrame.unitFrame = self
    local flashTexture = flashFrame:CreateTexture(nil, "OVERLAY")
    self.flashTexture = {frame = flashFrame, texture = flashTexture}
    flashTexture:SetTexture(1, 1, 1)
    flashFrame:Hide()

    self:SetHealthBarValue(0)
    self:SizeElements()
end

function PTUnitFrame:ApplyBarTextures()
    local profile = self:GetProfile()
    local healthTex = PT.BarStyles[profile.HealthBarStyle] or PT.BarStyles["Solid"]
    local powerTex = PT.BarStyles[profile.PowerBarStyle] or PT.BarStyles["Solid"]
    if self.healthBar then
        self.healthBar:SetStatusBarTexture(healthTex)
    end
    if self.incomingHealthBar then
        self.incomingHealthBar:SetStatusBarTexture(healthTex)
    end
    if self.incomingDirectHealthBar then
        self.incomingDirectHealthBar:SetStatusBarTexture(healthTex)
    end
    if self.powerBar then
        self.powerBar:SetStatusBarTexture(powerTex)
    end
end

function PTUnitFrame:SizeElements()
    local profile = self:GetProfile()
    self:ApplyBarTextures()
    local width = profile.Width
    local healthBarHeight = profile.HealthBarHeight
    local powerBarHeight = profile.PowerBarHeight

    local rootContainer = self.rootContainer
    rootContainer:SetWidth(width)

    local overlayContainer = self.overlayContainer
    overlayContainer:SetWidth(width)

    local container = self.container
    container:SetWidth(width)

    local healthBar = self.healthBar
    healthBar:SetWidth(width)
    healthBar:SetHeight(healthBarHeight)
    healthBar:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -profile.PaddingTop)

    local incomingHealthBar = self.incomingHealthBar
    incomingHealthBar:SetWidth(width)
    incomingHealthBar:SetHeight(healthBarHeight)
    incomingHealthBar:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -profile.PaddingTop)

    local directIncomingHealthBar = self.incomingDirectHealthBar
    directIncomingHealthBar:SetWidth(width)
    directIncomingHealthBar:SetHeight(healthBarHeight)
    directIncomingHealthBar:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -profile.PaddingTop)

    local powerBar = self.powerBar
    powerBar:SetWidth(width)
    powerBar:SetHeight(powerBarHeight)
    powerBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 0, 0)
    if self.powerBarDivider then
        if powerBarHeight > 0 then
            self.powerBarDivider:Show()
        else
            self.powerBarDivider:Hide()
        end
    end

    local button = self.button
    button:SetWidth(healthBar:GetWidth())
    button:SetHeight(healthBar:GetHeight() + powerBar:GetHeight())
    button:SetPoint("TOP", 0, 0)

    local name = self.nameText
    self:UpdateComponent(name, profile.NameText)

    self:AdjustHealthPosition()

    local powerText = self.powerText
    self:UpdateComponent(powerText, profile.PowerText)

    local incomingHealText = self.incomingHealText
    self:UpdateComponent(incomingHealText, profile.IncomingHealText)

    local distanceText = self.distanceText
    self:UpdateComponent(distanceText, profile.RangeText)

    local losFrame = self.lineOfSightIcon.frame
    self:UpdateComponent(self.lineOfSightIcon.frame, profile.LineOfSightIcon)

    local losIcon = self.lineOfSightIcon.icon
    losIcon:SetAllPoints(losFrame)

    local roleFrame = self.roleIcon.frame
    self:UpdateComponent(roleFrame, profile.RoleIcon)

    local roleIcon = self.roleIcon.icon
    roleIcon:SetAllPoints(roleFrame)

    local raidMarkFrame = self.raidMarkIcon.frame
    self:UpdateComponent(raidMarkFrame, profile.RaidMarkIcon)

    local raidMarkIcon = self.raidMarkIcon.icon
    raidMarkIcon:SetAllPoints(raidMarkFrame)

    local pvpFrame = self.pvpIcon.frame
    self:UpdateComponent(pvpFrame, profile.PVPIcon)

    local pvpIcon = self.pvpIcon.icon
    pvpIcon:SetAllPoints(pvpFrame)

    local auraPanel = self.auraPanel
    self:UpdateComponent(auraPanel, profile.AuraTracker)

    self:UpdateComponent(self.targetOutline, profile.TargetOutline)

    self:UpdateComponent(self.flashTexture.frame, profile.Flash)
    self.flashTexture.texture:SetAllPoints(self.flashTexture.frame)

    rootContainer:SetHeight(self:GetHeight())
    overlayContainer:SetHeight(self:GetHeight())
    container:SetHeight(self:GetHeight())

    self:AdjustNamePosition()
end

function PTUnitFrame:AdjustHealthPosition()
    local profile = self:GetProfile()

    local healthTexts = profile.HealthTexts
    local healthTextProps = (self:ShouldShowMissingHealth() and not profile.MissingHealthInline) and 
        healthTexts.WithMissing or healthTexts.Normal
    local missingHealthTextProps = healthTexts.Missing

    local xOffset, yOffset
    if self.pressed then
        xOffset, yOffset = 1, -1
    end
    self:UpdateComponent(self.healthText, healthTextProps, xOffset, yOffset)
    self:UpdateComponent(self.missingHealthText, missingHealthTextProps, xOffset, yOffset)
end

local alignmentAnchorMap = {
    ["LEFT"] = {
        ["TOP"] = "TOPLEFT",
        ["CENTER"] = "LEFT",
        ["BOTTOM"] = "BOTTOMLEFT",
    },
    ["CENTER"] = {
        ["TOP"] = "TOP",
        ["CENTER"] = "CENTER",
        ["BOTTOM"] = "BOTTOM",
    },
    ["RIGHT"] = {
        ["TOP"] = "TOPRIGHT",
        ["CENTER"] = "RIGHT",
        ["BOTTOM"] = "BOTTOMRIGHT",
    }
}
function PTUnitFrame:AdjustNamePosition()
    if not self.nameText then
        return
    end
    local profile = self:GetProfile()
    local nameProps = profile.NameText
    if not nameProps then
        return
    end
    local nameAnchor = nameProps:GetAnchorComponent(self)
    if not nameAnchor then
        return
    end

    local roleShown = self.roleIcon and self.roleIcon.frame and self.roleIcon.frame:IsShown()
    local markShown = self.raidMarkIcon and self.raidMarkIcon.frame and self.raidMarkIcon.frame:IsShown()
    local roleProps = profile.RoleIcon
    local markProps = profile.RaidMarkIcon

    local markExtraX = 0
    if markShown and markProps then
        if roleShown and roleProps and
            roleProps:GetAnchorComponent(self) == markProps:GetAnchorComponent(self) and
            roleProps.AlignmentH == markProps.AlignmentH and
            roleProps.AlignmentV == markProps.AlignmentV then
            local roleW = roleProps:GetWidth(self) or 0
            if markProps.AlignmentH == "LEFT" then
                markExtraX = roleW + 2
            elseif markProps.AlignmentH == "RIGHT" then
                markExtraX = -(roleW + 2)
            end
        end
        self:UpdateComponent(self.raidMarkIcon.frame, markProps, markExtraX, 0)
    end

    local function overlapsNameVertically(iconProps)
        if not iconProps then
            return false
        end
        local iconAnchor = iconProps:GetAnchorComponent(self)
        if iconAnchor ~= nameAnchor then
            if (profile.PaddingTop or 0) ~= 0 then
                return false
            end
            if not ((iconAnchor == self.healthBar or iconAnchor == self.container) and
                    (nameAnchor == self.healthBar or nameAnchor == self.container)) then
                return false
            end
        end
        if iconProps.AlignmentV == nameProps.AlignmentV then
            return true
        end
        if nameProps.AlignmentV == "CENTER" and iconAnchor == self.healthBar then
            return true
        end
        return false
    end

    local ICON_TEXT_GAP = 3
    local anchorWidth = nameAnchor:GetWidth() or profile.Width or 100
    local leftEdge = 0
    local rightEdge = 0

    local function accountIcon(iconProps, extraX)
        if not overlapsNameVertically(iconProps) then
            return
        end
        local w = iconProps:GetWidth(self) or 0
        local offX = (iconProps:GetOffsetX() or 0) + (extraX or 0)
        if iconProps.AlignmentH == "LEFT" then
            local edge = offX + w + ICON_TEXT_GAP
            if edge > leftEdge then
                leftEdge = edge
            end
        elseif iconProps.AlignmentH == "RIGHT" then
            local edge = (-offX) + w + ICON_TEXT_GAP
            if edge > rightEdge then
                rightEdge = edge
            end
        end
    end

    if roleShown and roleProps then
        accountIcon(roleProps, 0)
    end
    if markShown and markProps then
        accountIcon(markProps, markExtraX)
    end

    local alignH = nameProps.AlignmentH or "LEFT"
    local alignV = nameProps.AlignmentV or "TOP"
    local alignment = alignmentAnchorMap[alignH][alignV]
    local baseOffX = nameProps:GetOffsetX() or 0
    local baseOffY = nameProps:GetOffsetY() or 0
    local basePadH = nameProps.PaddingH or 0
    local maxWidth = nameProps:GetMaxWidth() or anchorWidth

    local finalX = baseOffX
    local availableWidth = anchorWidth
    local effectiveMaxWidth = maxWidth
    if alignH == "LEFT" then
        local startX = math.max(baseOffX, leftEdge)
        local endPad = math.max(basePadH, rightEdge)
        finalX = startX
        availableWidth = anchorWidth - startX - endPad
        effectiveMaxWidth = maxWidth - math.max(0, startX - baseOffX)
    elseif alignH == "RIGHT" then
        local rightPad = math.max(-baseOffX, rightEdge)
        local leftPad = math.max(basePadH, leftEdge)
        finalX = -rightPad
        availableWidth = anchorWidth - leftPad - rightPad
        effectiveMaxWidth = maxWidth - math.max(0, rightPad - (-baseOffX))
    else
        local leftPad = math.max(basePadH, leftEdge)
        local rightPad = math.max(basePadH, rightEdge)
        finalX = baseOffX + ((leftPad - rightPad) / 2)
        availableWidth = anchorWidth - leftPad - rightPad
    end

    local width = math.max(12, math.min(effectiveMaxWidth, availableWidth))
    self.nameText:ClearAllPoints()
    self.nameText:SetWidth(width)
    self.nameText:SetPoint(alignment, nameAnchor, alignment, finalX, baseOffY)
end

function PTUnitFrame:UpdateComponent(component, props, xOffset, yOffset)
    xOffset = xOffset or 0
    yOffset = yOffset or 0

    local anchor = props:GetAnchorComponent(self)

    component:ClearAllPoints()
    if component.SetFont then -- Must be a FontString
        component:SetWidth(math.min(props:GetMaxWidth(), anchor:GetWidth()))
        component:SetHeight(props.FontSize * 1.25)
        component:SetFont(PTGuiTheme and PTGuiTheme.GetFont() or "Fonts\\FRIZQT__.TTF", props.FontSize, props.Outline and "OUTLINE" or nil)
        if props.Outline then
            component:SetShadowOffset(0, 0)
        else
            component:SetShadowOffset(1, -1)
        end
        component:SetJustifyH(props.AlignmentH)
        component:SetJustifyV(props.AlignmentV)
    else
        component:SetWidth(props:GetWidth(self))
        component:SetHeight(props:GetHeight(self))
    end
    local alignment = alignmentAnchorMap[props.AlignmentH][props.AlignmentV]
    component:SetPoint(alignment, anchor, alignment, props:GetOffsetX() + xOffset, props:GetOffsetY() + yOffset)
end

function PTUnitFrame:GetCache()
    return PTUnit.Get(self.unit)
end

function PTUnitFrame:GetAfflictedDebuffTypes()
    return self:GetCache().AfflictedDebuffTypes
end

function PTUnitFrame:GetTrackedDebuffTypes()
    return self:GetCache().TrackedDebuffTypes
end

function PTUnitFrame:GetWidth()
    return self:GetProfile().Width
end

function PTUnitFrame:GetHeight()
    return self:GetProfile():GetHeight()
end

function PTUnitFrame:GetName()
    if self:IsFake() then
        return self.fakeStats.name
    end
    return UnitName(self.unit)
end

function PTUnitFrame:GetClass()
    if self:IsFake() then
        return self.fakeStats.class
    end
    return util.GetClass(self.unit)
end

function PTUnitFrame:IsPlayer()
    if self:IsFake() then
        return not self.fakeStats.enemy and not self.fakeStats.pet
    end
    return UnitIsPlayer(self.unit)
end

function PTUnitFrame:IsEnemy()
    if self:IsFake() then
        return self.fakeStats.enemy == true
    end
    return UnitCanAttack("player", self.unit)
end

function PTUnitFrame:IsTestSlot()
    return self.owningGroup ~= nil and self.owningGroup:IsTestSlot(self.unit)
end

function PTUnitFrame:IsFake()
    if not Puppeteer.IsTestMode() then
        return false
    end
    if not UnitExists(self.unit) then
        return true
    end
    if self.owningGroup and self.owningGroup.name == Puppeteer.RaidMarkGroupName and not util.HasGUIDUnits() then
        return not Puppeteer.ShouldShowInRaidMark(self.unit)
    end
    return false
end

function PTUnitFrame:GetRole()
    if self:IsFake() then
        return self.fakeStats.role
    end
    return Puppeteer.GetUnitAssignedRole(self:GetUnit())
end

function PTUnitFrame:HasAggro()
    local unit = self:GetUnit()
    if self.isCustomUnit then
        if not self.guidUnit then
            return false
        end
        unit = PTUnitProxy.ResolveCustomUnit(self.guidUnit)
        if not unit then
            return false
        end
    end
    return Puppeteer.Banzai:GetUnitAggroByUnitId(unit)
end

local roleTexturesPath = PTUtil.GetAssetsPath().."textures\\roles\\"
local roleTextures = {
    ["Tank"] = roleTexturesPath.."Tank",
    ["Healer"] = roleTexturesPath.."Healer",
    ["Damage"] = roleTexturesPath.."Damage"
}
function PTUnitFrame:UpdateRole()
    local role = self:GetRole()
    self.roleIcon.icon:SetTexture(roleTextures[role])
    if role then
        self.roleIcon.frame:Show()
    else
        self.roleIcon.frame:Hide()
    end
    self:AdjustNamePosition()
end

function PTUnitFrame:GetProfile()
    return self.owningGroup:GetProfile()
end


-- Out of Range Arrow
local deadArrowDistance = 30
local arrow = PTGuiLib.Get("puppeteer_arrow")
arrow:SetGradientColors({{1, 0, 0}, {1, 1, 0}, {0, 1, 0}})
arrow:SetSize(28, 21)
arrow:Hide()
local function PTArrowUpdater_OnUpdate()
    local unit = Puppeteer.Mouseover
    if not UnitExists(unit) then
        arrow:Hide()
        return
    end
    local enemy = UnitCanAttack(unit, "player")
    local unitFrame = Puppeteer.MouseoverFrame
    local outOfRange = PTUnit.Get(unit):GetDistance() > 
        (enemy and -1 or (UnitIsDead(unit) and deadArrowDistance or (unitFrame:GetOutOfRangeThreshold() - 1)))
    if outOfRange and util.GetUnitPosition(unitFrame:GetResolvedUnit()) then
        local overlay = unitFrame.overlayContainer
        if arrow:GetParent() ~= overlay then
            arrow:SetParent(overlay)
            arrow:SetPoint("CENTER", unitFrame.button, "CENTER")
            arrow:SetFrameLevel(overlay:GetFrameLevel() + 50)
        end

        if enemy then
            local facingAngle = util.GetFacingAngle(unit)
            if not facingAngle then arrow:Hide(); return end
            if not (PTUnit.Get(unit):GetDistance() > unitFrame:GetOutOfRangeThreshold() - 1) and 
                    (facingAngle < (math.pi * 0.5) or facingAngle > (math.pi * 1.5)) then
                arrow:Hide()
                return
            end
        end
        arrow:Show()
        local cameraAngle = util.GetCameraFacingAngle(unit)
        if cameraAngle then arrow:SetDirection(cameraAngle) else arrow:Hide() end
    else
        arrow:Hide()
    end
end
local updater = CreateFrame("Frame", "PTArrowUpdater")

function Puppeteer.SetOutOfRangeArrowEnabled(enabled)
    updater:SetScript("OnUpdate", (enabled and util.EnabledModFeatures["Friendly Position"]) and PTArrowUpdater_OnUpdate or nil)
    arrow:Hide()
end
