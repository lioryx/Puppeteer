from pathlib import Path
import re
import unittest
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

MODIFIED_LUA_FILES = [
    "Puppeteer.lua",
    "PTUnitFrameGroup.lua",
    "PTUnitFrame.lua",
    "core/Command.lua",
    "core/EventHandler.lua",
    "core/UnitTracker.lua",
    "gui/Settings.lua",
    "gui/MinimapButton.lua",
    "locale/zhCN.lua",
]


def strip_lua_strings_and_comments(src: str) -> str:
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        if ch == "-" and i + 1 < n and src[i + 1] == "-":
            if i + 3 < n and src[i + 2] == "[" and src[i + 3] == "[":
                end = src.find("]]", i + 4)
                i = n if end == -1 else end + 2
            else:
                nl = src.find("\n", i + 2)
                i = n if nl == -1 else nl + 1
                out.append("\n")
        elif ch in ("'", '"'):
            quote = ch
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                elif src[i] == quote:
                    i += 1
                    break
                else:
                    i += 1
            out.append('""')
        else:
            out.append(ch)
            i += 1
    return "".join(out)


class TestModeTests(unittest.TestCase):
    def make_env(self, has_guid=True):
        l = LuaRuntime(unpack_returned_tuples=True)
        l.execute(
            f"""
        table.getn = table.getn or function(t) return #t end
        table.setn = table.setn or function() end
        math.mod = math.mod or math.fmod
        unpack = unpack or table.unpack

        HAS_GUID = {'true' if has_guid else 'false'}
        now = 100
        function GetTime() return now end
        function GetLocale() return "zhCN" end
        function GetScreenWidth() return 1365 end
        function GetScreenHeight() return 768 end
        function GetAddOnMetadata() return "1.1.3" end
        function IsAddOnLoaded() return false end
        function PlaySound() end
        function SetRaidTargetIconTexture() end
        function MouseIsOver() return false end

        REAL_UNITS = {{ player = {{ name = "SelfPlayer", class = "PRIEST", hp = 1800, maxHp = 2000, mana = 2500, maxMana = 3000, player = true, connected = true }} }}
        RAID_MEMBERS = {{}}
        PARTY_COUNT = 0
        RAID_MARKS = {{}}
        CHAT_LOG = {{}}
        DEFAULT_CHAT_FRAME = {{ AddMessage = function(self, msg) table.insert(CHAT_LOG, msg) end }}
        SlashCmdList = {{}}

        function GetNumPartyMembers() return PARTY_COUNT end
        function GetNumRaidMembers() return table.getn(RAID_MEMBERS) end
        function GetRaidRosterInfo(i)
            local m = RAID_MEMBERS[i]
            if not m then return nil end
            return m.name, 0, m.subgroup
        end
        function GetRaidTargetIndex(u) return RAID_MARKS[u] end

        function UnitExists(u)
            if not u then return nil end
            if REAL_UNITS[u] then return 1, REAL_UNITS[u].guid or ("guid_"..u) end
            return nil
        end
        function UnitName(u) return REAL_UNITS[u] and REAL_UNITS[u].name or nil end
        function UnitClass(u)
            local c = REAL_UNITS[u] and REAL_UNITS[u].class
            return c, c
        end
        function UnitHealth(u) return REAL_UNITS[u] and REAL_UNITS[u].hp or 0 end
        function UnitHealthMax(u) return REAL_UNITS[u] and REAL_UNITS[u].maxHp or 1 end
        function UnitMana(u) return REAL_UNITS[u] and REAL_UNITS[u].mana or 0 end
        function UnitManaMax(u) return REAL_UNITS[u] and REAL_UNITS[u].maxMana or 1 end
        function UnitIsPlayer(u) return REAL_UNITS[u] and REAL_UNITS[u].player or false end
        function UnitIsConnected(u) return REAL_UNITS[u] and REAL_UNITS[u].connected or false end
        function UnitIsGhost(u) return REAL_UNITS[u] and REAL_UNITS[u].ghost or false end
        function UnitCanAttack(a, b) return REAL_UNITS[b] and REAL_UNITS[b].enemy or false end
        function UnitIsEnemy(a, b) return REAL_UNITS[b] and REAL_UNITS[b].hostile or false end
        function UnitIsUnit(a, b) return a ~= nil and a == b end
        function UnitIsPVP(u) return REAL_UNITS[u] and REAL_UNITS[u].pvp or false end
        function UnitFactionGroup() return "Alliance" end
        function UnitIsCharmed() return false end
        function UnitIsVisible() return true end
        function UnitIsDead(u) return REAL_UNITS[u] and REAL_UNITS[u].dead or false end
        function UnitPowerType() return 0 end

        local function makeWidget(isFontString)
            local w = {{ shown = true, width = 100, height = 40, alpha = 1, value = 0, text = "", scripts = {{}}, points = {{}} }}
            function w:Show() self.shown = true end
            function w:Hide() self.shown = false end
            function w:IsShown() return self.shown end
            function w:IsVisible() return self.shown end
            function w:SetWidth(v) self.width = v end
            function w:GetWidth() return self.width end
            function w:SetHeight(v) self.height = v end
            function w:GetHeight() return self.height end
            function w:SetSize(x, y) self.width = x; self.height = y end
            function w:SetAlpha(a) self.alpha = a end
            function w:GetAlpha() return self.alpha end
            function w:SetValue(v) self.value = v end
            function w:SetMinMaxValues() end
            function w:SetStatusBarTexture() end
            function w:SetStatusBarColor(r, g, b) self.color = {{r, g, b}} end
            function w:SetText(t) self.text = t end
            function w:GetText() return self.text end
            function w:SetTextColor() end
            if isFontString then
                function w:SetFont() end
                function w:SetJustifyH() end
                function w:SetJustifyV() end
                function w:SetShadowOffset() end
            end
            function w:SetTexture() end
            function w:SetTexCoord() end
            function w:SetVertexColor() end
            function w:SetBackdrop() end
            function w:SetBackdropColor() end
            function w:SetBackdropBorderColor(r, g, b, a) self.borderColor = {{r, g, b, a}} end
            function w:SetPoint(...) self.points = {{...}} end
            function w:ClearAllPoints() self.points = {{}} end
            function w:SetAllPoints() end
            function w:SetParent(p) self.parent = p end
            function w:GetParent() return self.parent end
            function w:SetFrameLevel(l) self.level = l end
            function w:GetFrameLevel() return self.level or 1 end
            function w:SetFrameStrata() end
            function w:SetToplevel() end
            function w:EnableMouse() end
            function w:SetMovable() end
            function w:SetUserPlaced() end
            function w:SetClampedToScreen() end
            function w:RegisterForClicks() end
            function w:RegisterForDrag() end
            function w:SetNormalTexture() end
            function w:SetHighlightTexture() end
            function w:SetPushedTexture() end
            function w:SetScript(k, fn) self.scripts[k] = fn end
            function w:GetScript(k) return self.scripts[k] end
            function w:CreateTexture() return makeWidget(false) end
            function w:CreateFontString() return makeWidget(true) end
            function w:GetFontString() return makeWidget(true) end
            function w:GetLeft() return 0 end
            function w:GetTop() return 768 end
            function w:GetPoint() return "TOPLEFT", UIParent, "TOPLEFT", 100, -100 end
            return w
        end

        UIParent = makeWidget()
        function CreateFrame(kind, name, parent, template)
            local f = makeWidget()
            f.kind = kind
            f.name = name
            f.parent = parent
            if name then _G[name] = f end
            return f
        end

        local compostStub = {{
            GetTable = function() return {{}} end,
            Reclaim = function() end,
            Erase = function(_, t) for k in pairs(t) do t[k] = nil end end
        }}
        function AceLibrary(name)
            if name == "Compost-2.0" then return compostStub end
            if name == "AceAddon-2.0" then return {{ new = function() return {{ RegisterEvent = function() end }} end }} end
            if name == "Banzai-1.0" then return {{ GetUnitAggroByUnitId = function() return false end }} end
            if name == "HealComm-1.0" then return {{ getHeal = function() return 0 end, UnitisResurrecting = function() return false end }} end
            return {{}}
        end

        PTClientAPI = {{
            Enabled = false,
            Capabilities = {{}},
            GetGUID = function(u)
                if not HAS_GUID or not u then return nil end
                local exists, guid = UnitExists(u)
                return exists and guid or nil
            end,
            QueryUnit = function(u) return u end
        }}

        PTLocale = {{
            T = function(s) return s end,
            TK = function(k, fb) return fb or k end,
            TranslateText = function(s) return s end
        }}

        PTGuiLib = {{
            Get = function()
                local d = makeWidget()
                function d:SetDynamicOptions(fn) self.dynFn = fn; return self end
                function d:SetGradientColors() return self end
                function d:SetSize() return self end
                return d
            end
        }}

        local classes = {{"WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID"}}
        local partyUnits = {{"player", "party1", "party2", "party3", "party4"}}
        local petUnits = {{"pet", "partypet1", "partypet2", "partypet3", "partypet4"}}
        local targetUnits = {{"target"}}
        local raidUnits, raidPetUnits, focusUnits, raidMarkUnits, enemyUnits = {{}}, {{}}, {{}}, {{}}, {{}}
        for i = 1, 40 do
            raidUnits[i] = "raid"..i
            raidPetUnits[i] = "raidpet"..i
            focusUnits[i] = "focus"..i
            raidMarkUnits[i] = "raidmark"..i
            enemyUnits[i] = "enemy"..i
        end
        local allRealUnits = {{}}
        for _, arr in ipairs({{partyUnits, petUnits, raidUnits, raidPetUnits, targetUnits}}) do
            for _, u in ipairs(arr) do table.insert(allRealUnits, u) end
        end
        local customUnits = {{}}
        local customUnitsSet = {{}}
        if HAS_GUID then
            for _, arr in ipairs({{focusUnits, raidMarkUnits, enemyUnits}}) do
                for _, u in ipairs(arr) do table.insert(customUnits, u); customUnitsSet[u] = 1 end
            end
        end
        local allUnits = {{}}
        local allUnitsSet = {{}}
        for _, u in ipairs(allRealUnits) do table.insert(allUnits, u); allUnitsSet[u] = 1 end
        for _, u in ipairs(customUnits) do table.insert(allUnits, u); allUnitsSet[u] = 1 end

        if HAS_GUID then
            PTUnitProxy = {{
                CustomUnitTypes = {{"focus", "raidmark", "enemy"}},
                CustomUnitsMap = {{ focus = focusUnits, raidmark = raidMarkUnits, enemy = enemyUnits }},
                CustomUnitGUIDMap = {{}},
                GUIDCustomUnitMap = {{}},
                AllCustomUnits = customUnits,
                AllCustomUnitsSet = customUnitsSet,
                ResolveCustomUnit = function(g) return g end,
                SetCustomUnitGuid = function(u, g) PTUnitProxy.CustomUnitGUIDMap[u] = g end,
                SetGuidUnitType = function(g, unitType)
                    for _, u in ipairs(PTUnitProxy.CustomUnitsMap[unitType]) do
                        if PTUnitProxy.CustomUnitGUIDMap[u] == g then return u end
                    end
                    for _, u in ipairs(PTUnitProxy.CustomUnitsMap[unitType]) do
                        if not PTUnitProxy.CustomUnitGUIDMap[u] then
                            PTUnitProxy.CustomUnitGUIDMap[u] = g
                            return u
                        end
                    end
                end,
                UpdateUnitTypeFrames = function(unitType)
                    local groups = {{}}
                    for _, unit in ipairs(PTUnitProxy.CustomUnitsMap[unitType]) do
                        local guid = PTUnitProxy.CustomUnitGUIDMap[unit]
                        for ui in Puppeteer.UnitFrames(unit) do
                            if guid then
                                ui.guidUnit = guid
                                ui:Show(true)
                                if ui.needsFullUpdate then ui:UpdateAll() end
                            else
                                ui:Hide()
                                ui.guidUnit = nil
                            end
                            groups[ui.owningGroup] = 1
                        end
                    end
                    for group in pairs(groups) do group:EvaluateShown() end
                end
            }}
            PTGuidRoster = {{
                GuidUnitMap = {{}},
                ResetRoster = function() end,
                PopulateRoster = function() end,
                GetTrackedGuids = function() return {{}} end
            }}
        end

        PTUtil = {{
            SetEnvironment = function(t, idx)
                setmetatable(t, {{ __index = idx or _G }})
                setfenv(2, t)
            end,
            Colorize = function(s) return tostring(s) end,
            GetKeyModifier = function() return "None" end,
            GetClass = function(u) local _, c = UnitClass(u); return c end,
            GetRandomClass = function() return classes[math.random(table.getn(classes))] end,
            GetClassColor = function() return 1, 1, 1 end,
            GetPowerColor = function() return {{0, 0, 1}} end,
            PowerColors = {{ mana = {{0, 0, 1}}, rage = {{1, 0, 0}}, energy = {{1, 1, 0}} }},
            ClassPowerTypes = {{ WARRIOR = "rage", ROGUE = "energy", PALADIN = "mana", HUNTER = "mana", PRIEST = "mana", SHAMAN = "mana", MAGE = "mana", WARLOCK = "mana", DRUID = "mana" }},
            GetPowerType = function() return "mana" end,
            GetAssetsPath = function() return "" end,
            GetUpButtons = function() return {{"LeftButtonUp"}} end,
            GetDownButtons = function() return {{"LeftButtonDown"}} end,
            HasGUIDUnits = function() return HAS_GUID end,
            HasAuraTimers = function() return false end,
            IsSuperWowPresent = function() return false end,
            CanClientGetPreciseDistance = function() return false end,
            IsReallyInInstance = function() return false end,
            InterpolateColorsNoTable = function() return 0, 0.8, 0 end,
            ToSet = function(arr) local s = {{}}; for _, v in ipairs(arr) do s[v] = 1 end; return s end,
            CloneTable = function(t) local c = {{}}; for k, v in pairs(t) do c[k] = v end; return c end,
            IndexOf = function(arr, val) for i, v in ipairs(arr) do if v == val then return i end end; return 0 end,
            PartyUnits = partyUnits,
            PetUnits = petUnits,
            TargetUnits = targetUnits,
            RaidUnits = raidUnits,
            RaidPetUnits = raidPetUnits,
            RaidMarkUnits = raidMarkUnits,
            AllRealUnits = allRealUnits,
            AllUnits = allUnits,
            AllUnitsSet = allUnitsSet,
            CustomUnits = customUnits,
            CustomUnitsSet = customUnitsSet
        }}

        PTOptions = {{
            TestUI = false,
            Hidden = false,
            HideWhileSolo = false,
            AlwaysShowTargetFrame = false,
            ShowTargets = {{ Friendly = true, Hostile = false }},
            DisablePartyFrames = {{ InParty = false, InRaid = false }},
            FrameDrag = {{ MoveAll = false, AltMoveKey = "Shift" }},
            SpellsTooltip = {{ AttachTo = "Button" }},
            UseHealPredictions = false,
            SetMouseover = false,
            CastWhen = "Mouse Up",
            FrameOptions = {{}}
        }}

        local function makeProp(w, h)
            return {{
                FontSize = 10, Outline = false, AlignmentH = "CENTER", AlignmentV = "CENTER",
                Width = w or 12, Height = h or 12, Thickness = 2,
                GetAlpha = function() return 1 end,
                GetMaxWidth = function() return 80 end,
                GetWidth = function() return w or 12 end,
                GetHeight = function() return h or 12 end,
                GetOffsetX = function() return 0 end,
                GetOffsetY = function() return 0 end,
                GetAnchorComponent = function(_, ui) return ui.healthBar end
            }}
        end
        local function makeProfile(maxAxis)
            return {{
                Width = 100, HealthBarHeight = 36, PowerBarHeight = 9, PaddingTop = 0, PaddingBottom = 0,
                HorizontalSpacing = 1, VerticalSpacing = 1, BackgroundOpacity = 25,
                BorderStyle = "Flat", Orientation = "Vertical", SortUnitsBy = "ID",
                SplitRaidIntoGroups = true, MaxUnitsInAxis = maxAxis or 5, MinUnitsX = 0, MinUnitsY = 0,
                HealthDisplay = "Health", MissingHealthDisplay = "Hidden", IncomingHealDisplay = "Hidden",
                PowerDisplay = "Power", HealthBarColor = "Class", EnemyHealthBarColor = "Green",
                HealthBarStyle = "Solid", PowerBarStyle = "Solid", ShowDebuffColorsOn = "Health Bar",
                OutOfRangeOpacity = 50, NotAlertedOpacity = 100, AlertPercent = 100, FlashThreshold = 25, FlashOpacity = 70,
                ShowDistanceThreshold = {{ Friendly = 30, Hostile = 30 }},
                OutOfRangeThreshold = {{ Friendly = 41, Hostile = 31 }},
                TrackedAurasSpacing = 1, TrackedAurasAlignment = "BOTTOM",
                NameText = {{ Color = "Class", FontSize = 11, AlignmentH = "CENTER", AlignmentV = "TOP", GetAlpha = function() return 1 end, GetMaxWidth = function() return 80 end, GetOffsetX = function() return 0 end, GetOffsetY = function() return 0 end, GetAnchorComponent = function(_, ui) return ui.healthBar end }},
                RangeText = makeProp(40, 10), LineOfSightIcon = makeProp(16, 16), RoleIcon = makeProp(14, 14),
                RaidMarkIcon = makeProp(12, 12), PVPIcon = makeProp(14, 14), PowerText = makeProp(40, 10),
                IncomingHealText = makeProp(40, 10), TargetOutline = makeProp(100, 45), Flash = makeProp(100, 36),
                AuraTracker = {{ Height = 0, Width = 80, GetAlpha = function() return 1 end, GetWidth = function() return 80 end, GetHeight = function() return 0 end, GetOffsetX = function() return 0 end, GetOffsetY = function() return 0 end, AlignmentH = "LEFT", AlignmentV = "BOTTOM", GetAnchorComponent = function(_, ui) return ui.healthBar end }},
                HealthTexts = {{ Normal = makeProp(60, 12), Missing = makeProp(40, 12), WithMissing = makeProp(60, 12) }},
                GetHeight = function(self) return self.HealthBarHeight + self.PowerBarHeight end
            }}
        end

        PROFILES = {{
            Party = makeProfile(5), Pets = makeProfile(5), Raid = makeProfile(5), ["Raid Pets"] = makeProfile(5),
            Target = makeProfile(5), ["Raid Mark"] = makeProfile(5), Focus = makeProfile(5), Enemy = makeProfile(10)
        }}

        PuppeteerSettings = {{
            TrackedDebuffTypes = {{"Magic", "Poison"}},
            TrackedDebuffTypesSet = {{ Magic = 1, Poison = 1 }},
            TrackedBuffs = {{}},
            TrackedDebuffs = {{}},
            DebuffTypeColors = {{ Magic = {{0.35, 0.35, 1}}, Poison = {{0.6, 0.7, 0}} }},
            GetSelectedProfile = function(name) return PROFILES[name] or makeProfile(5) end,
            IsFrameHidden = function(name) return PTOptions.FrameOptions[name] and PTOptions.FrameOptions[name].Hidden end,
            IsFrameLocked = function(name) return PTOptions.FrameOptions[name] and PTOptions.FrameOptions[name].Locked end,
            IsTitleHidden = function(name) return PTOptions.FrameOptions[name] and PTOptions.FrameOptions[name].TitleHidden end,
            GetFramePosition = function() return "TOPLEFT", 100, -100 end
        }}

        PTUnit = {{
            BuffsMap = {{}}, DebuffsMap = {{}}, AfflictedDebuffTypes = {{}}, TrackedDebuffTypes = {{}},
            Get = function(_, u)
                -- Simulate non-GUID cache returning 9999 yd when unit doesn't exist
                local exists = UnitExists(u)
                return {{
                    BuffsMap = {{}}, DebuffsMap = {{}}, AfflictedDebuffTypes = {{}}, TrackedDebuffTypes = {{}},
                    GetDistance = function() return exists and 0 or 9999 end,
                    IsInSight = function() return exists ~= nil end,
                    IsBeingResurrected = function() return false end,
                    HasBuffIDOrName = function() return false end
                }}
            end,
            UpdateGuidCaches = function() end,
            UpdateAllUnits = function() end
        }}
        -- Fix PTUnit.Get(unit) signature (called with dot, not colon)
        local origGet = PTUnit.Get
        PTUnit.Get = function(u) return origGet(PTUnit, u) end

        UI_SYNC_CALLS = {{ settings = 0, minimap = 0 }}
        PTSettingsGui = {{ UpdateTestModeUI = function() UI_SYNC_CALLS.settings = UI_SYNC_CALLS.settings + 1 end }}
        PTMinimapButton = {{ UpdateTestModeState = function() UI_SYNC_CALLS.minimap = UI_SYNC_CALLS.minimap + 1 end }}
        """
        )

        # Load real addon modules in load order
        l.execute((ROOT / "libs/Spells.lua").read_text(encoding="utf-8"))
        l.execute((ROOT / "Puppeteer.lua").read_text(encoding="utf-8"))
        l.execute((ROOT / "core/Command.lua").read_text(encoding="utf-8"))
        l.execute((ROOT / "PTUnitFrame.lua").read_text(encoding="utf-8"))
        l.execute((ROOT / "PTUnitFrameGroup.lua").read_text(encoding="utf-8"))

        # Stub Puppeteer helper functions from other core modules
        l.execute(
            """
        Puppeteer.GuidRoster = PTGuidRoster
        Puppeteer.RunTrackingScan = function() end
        Puppeteer.GetUnitAssignedRole = function() return nil end
        Puppeteer.SetPartyFramesEnabled = function() end
        Puppeteer.UnitFrames = function(unit)
            local list = Puppeteer.PTUnitFrames[unit] or {}
            local i = 0
            local n = table.getn(list)
            return function()
                i = i + 1
                if i <= n then return list[i] end
            end
        end

        local getProf = PuppeteerSettings.GetSelectedProfile
        Puppeteer.CreateUnitFrameGroup("Party", "party", PTUtil.PartyUnits, false, getProf("Party"), true)
        Puppeteer.CreateUnitFrameGroup("Pets", "party", PTUtil.PetUnits, true, getProf("Pets"), false)
        Puppeteer.CreateUnitFrameGroup("Raid", "raid", PTUtil.RaidUnits, false, getProf("Raid"), true)
        Puppeteer.CreateUnitFrameGroup("Raid Pets", "raid", PTUtil.RaidPetUnits, true, getProf("Raid Pets"), false)
        Puppeteer.CreateUnitFrameGroup("Target", "all", PTUtil.TargetUnits, false, getProf("Target"), false)
        if PTUtil.HasGUIDUnits() then
            Puppeteer.CreateUnitFrameGroup(Puppeteer.RaidMarkGroupName, "all", PTUtil.RaidMarkUnits, false, getProf(Puppeteer.RaidMarkGroupName), false)
            Puppeteer.CreateUnitFrameGroup("Focus", "all", PTUnitProxy.CustomUnitsMap["focus"], false, getProf("Focus"), false)
            Puppeteer.CreateUnitFrameGroup("Enemy", "all", PTUnitProxy.CustomUnitsMap["enemy"], false, getProf("Enemy"), false)
        else
            local rm = Puppeteer.CreateUnitFrameGroup(Puppeteer.RaidMarkGroupName, "all", PTUtil.AllRealUnits, false, getProf(Puppeteer.RaidMarkGroupName), false)
            for _, ui in pairs(rm.uis) do ui:Hide() end
            rm:EvaluateShown()
        end

        local baseCond = Puppeteer.UnitFrameGroups["Target"].ShowCondition
        Puppeteer.UnitFrameGroups["Target"].ShowCondition = function(self)
            local friendly = not UnitCanAttack("player", "target")
            return (PTOptions.AlwaysShowTargetFrame or (UnitExists("target") and
                (friendly and PTOptions.ShowTargets.Friendly) or (not friendly and PTOptions.ShowTargets.Hostile)))
                and baseCond(self)
        end

        function countShown(groupName)
            local g = Puppeteer.UnitFrameGroups[groupName]
            local c = 0
            for _, ui in pairs(g.uis) do
                if ui:IsShown() then c = c + 1 end
            end
            return c
        end
        """
        )
        return l

    def test_all_modified_files_compile_and_are_lua50_clean(self):
        l = LuaRuntime(unpack_returned_tuples=True)
        for rel in MODIFIED_LUA_FILES:
            src = (ROOT / rel).read_text(encoding="utf-8")
            ok, err = l.eval("function(s, n) local fn, e = loadstring(s, n); return fn ~= nil, e end")(src, rel)
            self.assertTrue(ok, f"Syntax error in {rel}: {err}")

            cleaned = strip_lua_strings_and_comments(src)
            self.assertIsNone(
                re.search(r"(?<![\w])#(?=[A-Za-z_\(\{])", cleaned),
                f"Forbidden Lua 5.1 length operator '#' in {rel}",
            )
            self.assertIsNone(
                re.search(r"\bstring\.match\b", cleaned),
                f"Forbidden Lua 5.1 string.match in {rel}",
            )
            self.assertIsNone(
                re.search(r"(?<![\w\.])select\s*\(", cleaned),
                f"Forbidden Lua 5.1 select() in {rel}",
            )
            self.assertIsNone(
                re.search(r"%", cleaned),
                f"Forbidden Lua 5.1 modulo '%' in {rel}",
            )

    def test_solo_guid_mode_shows_all_groups_and_fills_expected_counts(self):
        l = self.make_env(has_guid=True)
        l.execute(
            """
        PTOptions.HideWhileSolo = true
        PTOptions.Hidden = true
        PTOptions.FrameOptions["Pets"] = { Hidden = true }
        Puppeteer.CheckGroup()
        for name, group in pairs(Puppeteer.UnitFrameGroups) do
            assert(not group:GetContainer():IsShown(), "Expected hidden before test mode: "..name)
        end

        Puppeteer.SetTestMode(true)
        local expected = {
            ["Party"] = 5,
            ["Pets"] = 5,
            ["Raid"] = 40,
            ["Raid Pets"] = 10,
            ["Target"] = 1,
            ["Raid Mark"] = 8,
            ["Focus"] = 5,
            ["Enemy"] = 10
        }
        for name, count in pairs(expected) do
            local group = Puppeteer.UnitFrameGroups[name]
            assert(group:GetContainer():IsShown(), "Group should be shown in Test Mode: "..name)
            local actual = countShown(name)
            assert(actual == count, name.." expected "..count.." shown units, got "..actual)
        end

        -- Verify Raid Mark icons 1..8
        local rmGroup = Puppeteer.UnitFrameGroups["Raid Mark"]
        for i = 1, 8 do
            local ui = rmGroup.uis["raidmark"..i]
            assert(ui.fakeStats.raidMark == i, "Raid Mark slot "..i.." should have icon "..i)
            assert(ui.raidMarkIcon.frame:IsShown(), "Raid Mark icon should be shown on slot "..i)
        end

        -- Verify Enemy styling & no friendly debuff color
        local enemyGroup = Puppeteer.UnitFrameGroups["Enemy"]
        for i = 1, 10 do
            local ui = enemyGroup.uis["enemy"..i]
            assert(ui:IsEnemy() == true, "Enemy slot should be enemy")
            assert(ui:IsPlayer() == false, "Enemy slot should not be player")
            assert(ui:GetCurrentHealth() >= 1, "Enemy slot should be alive")
            assert(ui:GetDebuffColor() == nil, "Enemy slot should not have dispellable debuff color")
        end

        -- Verify Raid split into 8x5 groups and Party roles assigned
        local raidSorted = Puppeteer.UnitFrameGroups["Raid"]:GetSortedUIs()
        assert(table.getn(raidSorted) == 8, "Raid should have 8 subgroups")
        for g = 1, 8 do
            assert(table.getn(raidSorted[g]) == 5, "Raid subgroup "..g.." should have 5 units")
        end
        assert(Puppeteer.UnitFrameGroups["Party"].uis["party1"]:GetRole() == "Healer")
        assert(UI_SYNC_CALLS.settings == 1 and UI_SYNC_CALLS.minimap == 1)
        """
        )

    def test_disable_test_mode_restores_real_visibility(self):
        l = self.make_env(has_guid=True)
        l.execute(
            """
        Puppeteer.SetTestMode(true)
        assert(Puppeteer.UnitFrameGroups["Raid"]:GetContainer():IsShown())
        assert(Puppeteer.UnitFrameGroups["Focus"]:GetContainer():IsShown())
        assert(Puppeteer.UnitFrameGroups["Enemy"]:GetContainer():IsShown())
        assert(Puppeteer.UnitFrameGroups["Target"]:GetContainer():IsShown())

        Puppeteer.SetTestMode(false)
        assert(Puppeteer.UnitFrameGroups["Party"]:GetContainer():IsShown())
        assert(countShown("Party") == 1, "Only real player should remain in Party")
        for _, name in ipairs({"Pets", "Raid", "Raid Pets", "Target", "Raid Mark", "Focus", "Enemy"}) do
            assert(not Puppeteer.UnitFrameGroups[name]:GetContainer():IsShown(), name.." should hide after Test Mode off")
            if name ~= "Target" then
                assert(countShown(name) == 0, name.." should have 0 shown frames after Test Mode off")
            end
        end
        """
        )

    def test_non_guid_mode_raid_mark_and_range_opacity(self):
        l = self.make_env(has_guid=False)
        l.execute(
            """
        Puppeteer.SetTestMode(true)
        assert(Puppeteer.UnitFrameGroups["Party"]:GetContainer():IsShown())
        assert(Puppeteer.UnitFrameGroups["Raid"]:GetContainer():IsShown())
        assert(Puppeteer.UnitFrameGroups["Raid Mark"]:GetContainer():IsShown())
        assert(countShown("Raid Mark") == 8, "Non-GUID Raid Mark must cap at 8, not 91; got "..countShown("Raid Mark"))

        -- player in Party is real, player in Raid Mark (without mark) is fake
        local partyPlayer = Puppeteer.UnitFrameGroups["Party"].uis["player"]
        local rmPlayer = Puppeteer.UnitFrameGroups["Raid Mark"].uis["player"]
        assert(not partyPlayer:IsFake(), "Party player must remain real")
        assert(rmPlayer:IsFake(), "Unmarked player in non-GUID Raid Mark must render fake")
        assert(rmPlayer.fakeStats.raidMark == 1)

        -- Fake frames in non-GUID mode must NOT be faded out by 9999 yd distance
        local fakeParty = Puppeteer.UnitFrameGroups["Party"].uis["party1"]
        assert(fakeParty.inRange == true and fakeParty.distance == 0, "Fake frame must be in range")
        assert(fakeParty.inSight == true, "Fake frame must be in sight")

        Puppeteer.SetTestMode(false)
        assert(not Puppeteer.UnitFrameGroups["Raid Mark"]:GetContainer():IsShown())
        assert(not Puppeteer.UnitFrameGroups["Raid"]:GetContainer():IsShown())
        """
        )

    def test_target_and_party_transitions_during_test_mode(self):
        l = self.make_env(has_guid=True)
        l.execute(
            """
        Puppeteer.SetTestMode(true)
        local targetUI = Puppeteer.UnitFrameGroups["Target"].uis["target"]
        assert(targetUI:IsFake() and targetUI.renderedAsFake == true)

        -- Acquire real hostile target (even when ShowTargets.Hostile == false)
        REAL_UNITS["target"] = { name = "Onyxia", class = "WARRIOR", hp = 9000, maxHp = 10000, mana = 0, maxMana = 1, enemy = true, connected = true }
        Puppeteer.CheckTarget()
        assert(not targetUI:IsFake() and targetUI.renderedAsFake == false)
        assert(targetUI.nameText:GetText() == "Onyxia")

        -- Clear target -> seamlessly returns to fake target and stays shown
        REAL_UNITS["target"] = nil
        Puppeteer.CheckTarget()
        assert(targetUI:IsFake() and targetUI.renderedAsFake == true)
        assert(Puppeteer.UnitFrameGroups["Target"]:GetContainer():IsShown())

        -- Party member joins then leaves during Test Mode
        REAL_UNITS["party1"] = { name = "RealHealer", class = "PRIEST", hp = 1500, maxHp = 2000, mana = 1000, maxMana = 2000, player = true, connected = true }
        Puppeteer.CheckGroup()
        local p1 = Puppeteer.UnitFrameGroups["Party"].uis["party1"]
        assert(not p1:IsFake() and p1.renderedAsFake == false)
        REAL_UNITS["party1"] = nil
        Puppeteer.CheckGroup()
        assert(p1:IsShown() and p1:IsFake() and p1.renderedAsFake == true)
        """
        )

    def test_min_units_grid_expands_test_count_and_slash_commands(self):
        l = self.make_env(has_guid=True)
        l.execute(
            """
        PROFILES["Focus"].MinUnitsX = 2
        PROFILES["Focus"].MinUnitsY = 5
        SlashCmdList["PUPPETEER"]("test")
        assert(Puppeteer.IsTestMode() == true)
        assert(countShown("Focus") == 10, "MinUnitsX=2,MinUnitsY=5 should fill 10 Focus frames, got "..countShown("Focus"))

        SlashCmdList["PUPPETEER"]("testmode")
        assert(Puppeteer.IsTestMode() == false)

        SlashCmdList["PUPPETEER"]("testui")
        assert(Puppeteer.IsTestMode() == true)
        """
        )

    def test_zhcn_translations_load_for_test_mode(self):
        l = LuaRuntime(unpack_returned_tuples=True)
        l.execute(
            """
        function GetLocale() return "zhCN" end
        LOADED_ZH = nil
        PTLocale = { SetTranslations = function(t) LOADED_ZH = t end }
        """
        )
        l.execute((ROOT / "locale/zhCN.lua").read_text(encoding="utf-8"))
        l.execute(
            """
        assert(LOADED_ZH["Test Mode"] == "测试模式")
        assert(LOADED_ZH["Test Mode: ON"] == "测试模式：开")
        assert(LOADED_ZH["Test Mode: OFF"] == "测试模式：关")
        assert(LOADED_ZH["Test Mode is now "] ~= nil)
        assert(LOADED_ZH["Right-click: Toggle Test Mode"] ~= nil)
        assert(LOADED_ZH["Show all unit frame groups filled with test members to adjust layout and positions"] ~= nil)
        """
        )

    def test_raid_mark_hides_dead_enemies_in_guid_mode(self):
        l = self.make_env(has_guid=True)
        l.execute(
            """
        -- Living marked enemy target + dead marked friendly party1
        REAL_UNITS["target"] = { guid = "0xENEMY1", name = "Boss", class = "WARRIOR", hp = 5000, maxHp = 10000, enemy = true, hostile = true, connected = true }
        REAL_UNITS["0xENEMY1"] = REAL_UNITS["target"]
        RAID_MARKS["target"] = 8
        RAID_MARKS["0xENEMY1"] = 8

        REAL_UNITS["party1"] = { guid = "0xALLY1", name = "DeadTank", class = "WARRIOR", hp = 0, maxHp = 5000, player = true, dead = true, connected = true }
        REAL_UNITS["0xALLY1"] = REAL_UNITS["party1"]
        RAID_MARKS["party1"] = 1
        RAID_MARKS["0xALLY1"] = 1
        PTGuidRoster.GuidUnitMap["0xALLY1"] = {"party1"}

        Puppeteer.UpdateRaidMarkUnits()
        assert(countShown("Raid Mark") == 2, "Living marked enemy and dead marked ally should both show, got "..countShown("Raid Mark"))

        -- Enemy dies (even if UnitCanAttack becomes false on corpse while UnitIsEnemy remains true)
        REAL_UNITS["target"].hp = 0
        REAL_UNITS["target"].dead = true
        REAL_UNITS["target"].enemy = false
        Puppeteer.SyncRaidMarkUnit("target")
        assert(countShown("Raid Mark") == 1, "Dead marked enemy should be hidden immediately, leaving only dead ally; got "..countShown("Raid Mark"))

        -- Second untargeted marked enemy dies -> PruneRaidMarkUnits hides it
        REAL_UNITS["0xENEMY2"] = { guid = "0xENEMY2", name = "Add", class = "WARRIOR", hp = 1000, maxHp = 1000, enemy = true, connected = true }
        RAID_MARKS["0xENEMY2"] = 7
        PTGuidRoster.GuidUnitMap["0xENEMY2"] = {"raidmark2"}
        Puppeteer.UpdateRaidMarkUnits()
        assert(countShown("Raid Mark") == 2, "Second living marked enemy should show, got "..countShown("Raid Mark"))

        REAL_UNITS["0xENEMY2"].hp = 0
        Puppeteer.PruneRaidMarkUnits()
        assert(countShown("Raid Mark") == 1, "Dead untargeted marked enemy should be pruned, got "..countShown("Raid Mark"))
        """
        )

    def test_raid_mark_hides_dead_enemies_in_non_guid_mode(self):
        l = self.make_env(has_guid=False)
        l.execute(
            """
        REAL_UNITS["target"] = { name = "Boss", class = "WARRIOR", hp = 5000, maxHp = 10000, enemy = true, hostile = true, connected = true }
        RAID_MARKS["target"] = 8
        REAL_UNITS["party1"] = { name = "DeadTank", class = "WARRIOR", hp = 0, maxHp = 5000, player = true, dead = true, connected = true }
        RAID_MARKS["party1"] = 1

        Puppeteer.UpdateRaidMarkUnits()
        local rmGroup = Puppeteer.UnitFrameGroups["Raid Mark"]
        assert(rmGroup.uis["target"]:IsShown(), "Living marked enemy should show in non-GUID Raid Mark")
        assert(rmGroup.uis["party1"]:IsShown(), "Dead marked ally should stay shown in non-GUID Raid Mark")
        assert(countShown("Raid Mark") == 2)

        REAL_UNITS["target"].hp = 0
        REAL_UNITS["target"].dead = true
        Puppeteer.SyncRaidMarkUnit("target")
        assert(not rmGroup.uis["target"]:IsShown(), "Dead marked enemy should hide in non-GUID Raid Mark")
        assert(rmGroup.uis["party1"]:IsShown(), "Dead marked ally should remain shown")
        assert(countShown("Raid Mark") == 1)

        -- In Test Mode, dead marked enemy must be treated as fake in non-GUID Raid Mark
        Puppeteer.SetTestMode(true)
        assert(rmGroup.uis["target"]:IsFake(), "Dead marked enemy in non-GUID Raid Mark must be fake during Test Mode")
        assert(not rmGroup.uis["party1"]:IsFake(), "Dead marked ally in non-GUID Raid Mark must remain real during Test Mode")
        """
        )


if __name__ == "__main__":
    unittest.main()
