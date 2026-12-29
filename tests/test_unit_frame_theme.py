from pathlib import Path
import re
import struct
import unittest
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

MODIFIED_LUA_FILES = [
    "libs/gui/Theme.lua",
    "libs/Util.lua",
    "PuppeteerSettings.lua",
    "Puppeteer.lua",
    "PTUnitFrame.lua",
    "PTUnitFrameGroup.lua",
    "ProfileManager.lua",
    "gui/Settings.lua",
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


def make_full_uf_env() -> LuaRuntime:
    l = LuaRuntime(unpack_returned_tuples=True)
    l.execute(
        """
        table.getn = table.getn or function(t) return #t end
        table.setn = function() end
        math.mod = math.mod or math.fmod
        unpack = unpack or table.unpack

        MAX_RAID_MEMBERS = 40
        RANK = "Rank"
        function GetTime() return 100 end
        function GetLocale() return "enUS" end
        function GetScreenWidth() return 1365 end
        function GetScreenHeight() return 768 end
        function GetAddOnMetadata() return "1.1.3" end
        function IsAddOnLoaded() return false end
        function PlaySound() end
        function SetRaidTargetIconTexture() end
        function MouseIsOver() return false end
        function GetNumPartyMembers() return 0 end
        function GetNumRaidMembers() return 0 end
        function GetRaidTargetIndex(u) return RAID_MARKS[u] end

        REAL_UNITS = {
            player = { name = "Thrall", class = "SHAMAN", hp = 1800, maxHp = 2000, mana = 2500, maxMana = 3000, player = true, connected = true },
            party1 = { name = "DeadShaman", class = "SHAMAN", hp = 0, maxHp = 2000, mana = 0, maxMana = 3000, player = true, connected = true },
            party2 = { name = "OfflineLock", class = "WARLOCK", hp = 2000, maxHp = 2000, mana = 3000, maxMana = 3000, player = true, connected = false },
            party3 = { name = "FeigningHunt", class = "HUNTER", hp = 0, maxHp = 2000, mana = 1000, maxMana = 2000, player = true, connected = true, feign = true },
            pet = { name = "Wolfie", class = "WARRIOR", hp = 800, maxHp = 1000, mana = 100, maxMana = 100, player = false, connected = true },
            target = { name = "Ragnaros", class = "WARRIOR", hp = 9000, maxHp = 10000, mana = 0, maxMana = 1, player = false, enemy = true, connected = true },
            enemy1 = { name = "CoreHound", class = "WARRIOR", hp = 5000, maxHp = 5000, mana = 0, maxMana = 1, player = false, enemy = true, connected = true },
        }
        RAID_MARKS = {}
        UNIT_ROLES = {}
        UNIT_AGGRO = {}

        function UnitExists(u)
            if u and REAL_UNITS[u] then return 1, "guid_"..u end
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
        function UnitIsEnemy(a, b) return REAL_UNITS[b] and REAL_UNITS[b].enemy or false end
        function UnitIsUnit(a, b) return a ~= nil and a == b end
        function UnitIsPVP() return false end
        function UnitFactionGroup() return "Alliance" end
        function UnitIsCharmed() return false end
        function UnitIsVisible() return true end
        function UnitIsDead(u) return REAL_UNITS[u] and REAL_UNITS[u].hp == 0 or false end
        function UnitPowerType() return 0 end

        local function makeWidget(isFontString)
            local w = { shown = true, width = 100, height = 40, alpha = 1, value = 0, text = "", scripts = {}, points = {} }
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
            function w:SetStatusBarTexture(t) self.statusBarTexture = t end
            function w:SetStatusBarColor(r, g, b) self.barColor = {r, g, b} end
            function w:SetText(t) self.text = t end
            function w:GetText() return self.text end
            function w:SetTextColor(r, g, b) self.textColor = {r, g, b} end
            if isFontString then
                function w:SetFont(f, sz, flags) self.font = {f, sz, flags} end
                function w:SetJustifyH(j) self.justifyH = j end
                function w:SetJustifyV(j) self.justifyV = j end
                function w:SetShadowOffset(x, y) self.shadowOffset = {x, y} end
            end
            function w:SetTexture(r, g, b, a) self.textureArgs = {r, g, b, a} end
            function w:SetTexCoord() end
            function w:SetVertexColor(r, g, b, a) self.vertexColor = {r, g, b, a} end
            function w:SetBackdrop(bd) self.backdrop = bd end
            function w:SetBackdropColor(r, g, b, a) self.backdropColor = {r, g, b, a} end
            function w:SetBackdropBorderColor(r, g, b, a) self.borderColor = {r, g, b, a} end
            function w:SetPoint(...) self.points = {...} end
            function w:ClearAllPoints() self.points = {} end
            function w:SetAllPoints() end
            function w:SetParent(p) self.parent = p end
            function w:GetParent() return self.parent end
            function w:SetFrameLevel(lv) self.level = lv end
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
            function w:SetOwner() end
            function w:AddFontStrings() end
            function w:ClearLines() end
            function w:AddLine() end
            function w:AddDoubleLine() end
            function w:RegisterEvent() end
            return w
        end

        UIParent = makeWidget()
        WorldFrame = UIParent
        Minimap = { GetChildren = function() return end }
        GameFontNormal = { GetFont = function() return "Fonts\\FRIZQT__.TTF" end }
        function CreateFrame(kind, name, parent, template)
            local f = makeWidget()
            f.kind = kind
            f.name = name
            f.parent = parent
            if name then _G[name] = f end
            return f
        end

        local compostStub = {
            GetTable = function() return {} end,
            Reclaim = function() end,
            Erase = function(_, t) for k in pairs(t) do t[k] = nil end return t end
        }
        function AceLibrary(name)
            if name == "Compost-2.0" then return compostStub end
            if name == "AceAddon-2.0" then return { new = function() return { RegisterEvent = function() end } end } end
            if name == "Banzai-1.0" then return { GetUnitAggroByUnitId = function(_, u) return UNIT_AGGRO[u] == true end } end
            if name == "HealComm-1.0" then return { getHeal = function() return 0 end } end
            return {}
        end

        PTClientAPI = {
            Enabled = false,
            Capabilities = {},
            GetGUID = function(u) return u and REAL_UNITS[u] and ("guid_"..u) or nil end,
            QueryUnit = function(u) return u end
        }

        PTLocale = {
            T = function(s) return s end,
            TK = function(k, fb) return fb or k end,
            TranslateKey = function(k, fb) return fb or k end,
            TranslateText = function(s) return s end
        }

        PTGuiLib = {
            Get = function()
                local d = makeWidget()
                function d:SetDynamicOptions(fn) self.dynFn = fn; return self end
                function d:SetGradientColors() return self end
                function d:SetSize() return self end
                return d
            end
        }

        PTOptions = {
            TestUI = false,
            Hidden = false,
            HideWhileSolo = false,
            AlwaysShowTargetFrame = false,
            ShowTargets = { Friendly = true, Hostile = true },
            FrameDrag = { MoveAll = false, AltMoveKey = "Shift" },
            SpellsTooltip = { AttachTo = "Button" },
            SetMouseover = false,
            CastWhen = "Mouse Up",
            FrameOptions = {},
            StyleOverrides = {}
        }

        PTUnit = {
            Get = function(u)
                local info = REAL_UNITS[u]
                return {
                    BuffsMap = {}, DebuffsMap = {}, AfflictedDebuffTypes = {}, TrackedDebuffTypes = {},
                    GetDistance = function() return 0 end,
                    IsInSight = function() return true end,
                    IsBeingResurrected = function() return false end,
                    HasBuffIDOrName = function(_, id)
                        if info and info.feign and id == PTSpells.IDs.FEIGN_DEATH then
                            return true
                        end
                        return false
                    end
                }
            end
        }
        """
    )

    # Load real modules in exact TOC order
    for rel in (
        "libs/Spells.lua",
        "libs/Util.lua",
        "libs/gui/Theme.lua",
        "Puppeteer.lua",
        "PuppeteerSettings.lua",
        "PTUnitFrame.lua",
        "PTUnitFrameGroup.lua",
        "Profile.lua",
        "ProfileManager.lua",
    ):
        l.execute((ROOT / rel).read_text(encoding="utf-8"))

    l.execute(
        """
        Puppeteer.GetUnitAssignedRole = function(u) return UNIT_ROLES[u] end
        PTProfileManager.InitializeDefaultProfiles()
        """
    )
    return l


class UnitFrameThemeTests(unittest.TestCase):
    def test_all_modified_lua_files_compile_and_are_lua50_clean(self):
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

    def test_tga_assets_are_valid_uncompressed_and_match_spec(self):
        modern_path = ROOT / "assets/textures/bars/Modern.tga"
        self.assertTrue(modern_path.exists(), "Modern.tga missing")
        raw = modern_path.read_bytes()
        self.assertEqual(len(raw), 18 + 64 * 64 * 3)
        img_type = raw[2]
        w, h, bpp, desc = struct.unpack("<HHBB", raw[12:18])
        self.assertEqual((img_type, w, h, bpp), (2, 64, 64, 24))
        top_origin = (desc & 0x20) != 0

        def row_rgb(y):
            disk_y = y if top_origin else (63 - y)
            off = 18 + disk_y * 64 * 3
            return [
                (raw[off + x * 3 + 2], raw[off + x * 3 + 1], raw[off + x * 3])
                for x in range(64)
            ]

        # Check uniformity across X and satin luminance curve top-to-bottom
        row_lums = []
        for y in range(64):
            cols = row_rgb(y)
            self.assertEqual(len(set(cols)), 1, f"Row {y} of Modern.tga must be uniform across X")
            r, g, b = cols[0]
            self.assertEqual((r, g, b), (r, r, r), f"Row {y} must be neutral white-base grayscale")
            row_lums.append(r)

        self.assertEqual(row_lums[0], 255)
        self.assertGreaterEqual(row_lums[1], 248)
        self.assertLessEqual(row_lums[63], 202)
        self.assertGreaterEqual(row_lums[63], 198)
        for y in range(1, 64):
            self.assertLessEqual(row_lums[y], row_lums[y - 1], f"Modern.tga should decrease smoothly at row {y}")

        # Verify role icons: 64x64 32-bit uncompressed RGBA with transparent corners and opaque artwork
        for icon_name in ("Tank.tga", "Healer.tga", "Damage.tga"):
            p = ROOT / "assets/textures/roles" / icon_name
            self.assertTrue(p.exists(), f"{icon_name} missing")
            b = p.read_bytes()
            self.assertEqual(len(b), 18 + 64 * 64 * 4)
            t = b[2]
            iw, ih, ibpp = struct.unpack("<HHB", b[12:17])
            self.assertEqual((t, iw, ih, ibpp), (2, 64, 64, 32))
            # Top-left and bottom-right corners should be transparent
            self.assertEqual(b[18 + 3], 0, f"{icon_name} corner (0,0) must be transparent")
            self.assertEqual(b[18 + (63 * 64 + 63) * 4 + 3], 0, f"{icon_name} corner (63,63) must be transparent")
            # Center pixel should be opaque
            center_a = b[18 + (32 * 64 + 32) * 4 + 3]
            self.assertGreater(center_a, 200, f"{icon_name} center pixel must be opaque")

        # Existing untouched assets still present
        self.assertTrue((ROOT / "assets/textures/arrow.tga").exists())
        self.assertTrue((ROOT / "assets/textures/bars/Puppeteer.tga").exists())

    def test_theme_tokens_and_profile_defaults(self):
        l = make_full_uf_env()
        l.execute(
            """
            local UF = PTGuiTheme.UnitFrame
            assert(UF ~= nil, "PTGuiTheme.UnitFrame must exist")
            assert(Puppeteer.BarStyles["Modern"] ~= nil, "Modern bar style must be registered")

            -- PowerColors & DebuffTypeColors synced with Theme
            for k, c in pairs(UF.PowerColors) do
                local u = PTUtil.PowerColors[k]
                assert(u[1] == c[1] and u[2] == c[2] and u[3] == c[3], "PowerColor mismatch for "..k)
            end
            for k, c in pairs(UF.DebuffColors) do
                local d = PuppeteerSettings.DebuffTypeColors[k]
                assert(d[1] == c[1] and d[2] == c[2] and d[3] == c[3], "DebuffColor mismatch for "..k)
            end

            -- Default profile
            local def = PTProfileManager.GetProfile("Default")
            assert(def.Width == 114 and def.HealthBarHeight == 36 and def.PowerBarHeight == 5)
            assert(def.HorizontalSpacing == 2 and def.VerticalSpacing == 2 and def.BackgroundOpacity == 78)
            assert(def.BorderStyle == "Flat" and def.HealthBarStyle == "Modern" and def.PowerBarStyle == "Modern")
            assert(def.HealthBarColor == "Class" and def.EnemyHealthBarColor == "Hostile" and def.PowerDisplay == "Hidden")
            assert(def.NameText.Color == "White" and def.NameText.Outline == true and def.NameText.AlignmentH == "LEFT" and def.NameText.AlignmentV == "TOP")
            assert(def.HealthTexts.Normal.Outline == true and def.HealthTexts.Normal.AlignmentH == "LEFT" and def.HealthTexts.Normal.AlignmentV == "BOTTOM")
            assert(def.HealthTexts.Missing.Outline == true and def.HealthTexts.Missing.AlignmentH == "RIGHT" and def.HealthTexts.Missing.AlignmentV == "BOTTOM")
            assert(def.TargetOutline.Width2 == 2 and def.TargetOutline.Height2 == 2 and def.TargetOutline.Thickness == 2)

            -- Small profile
            local sm = PTProfileManager.GetProfile("Small")
            assert(sm.Width == 80 and sm.HealthBarHeight == 32 and sm.PowerBarHeight == 4)
            assert(sm.PowerDisplay == "Hidden" and sm.NameText.MaxWidth == 72 and sm.RoleIcon.Width == 11 and sm.RaidMarkIcon.Width == 11)

            -- Long profile
            local lg = PTProfileManager.GetProfile("Long")
            assert(lg.Width == 176 and lg.HealthBarHeight == 30 and lg.PowerBarHeight == 6 and lg.PaddingBottom == 0)
            assert(lg.NameText.AlignmentH == "LEFT" and lg.NameText.AlignmentV == "CENTER" and lg.NameText.MaxWidth == 108)
            assert(lg.HealthTexts.Normal.AlignmentH == "RIGHT" and lg.HealthTexts.Normal.AlignmentV == "CENTER")
            assert(lg.HealthTexts.WithMissing.AlignmentH == "RIGHT" and lg.HealthTexts.WithMissing.AlignmentV == "TOP")
            assert(lg.HealthTexts.Missing.AlignmentH == "RIGHT" and lg.HealthTexts.Missing.AlignmentV == "BOTTOM")

            -- Enemy profile
            local en = PTProfileManager.GetProfile("Enemy")
            assert(en.Width == 136 and en.HealthBarHeight == 24 and en.PowerBarHeight == 0)
            assert(en.EnemyHealthBarColor == "Hostile" and en.MissingHealthDisplay == "Hidden" and en.PowerDisplay == "Hidden")
            assert(en.NameText.AlignmentH == "LEFT" and en.NameText.AlignmentV == "CENTER" and en.HealthTexts.Normal.AlignmentH == "RIGHT")

            -- Backwards-compatible StyleOverrides
            PTOptions.StyleOverrides["Default"] = { HealthBarStyle = "Solid", NameText = { Color = "Class" } }
            PTProfileManager.ApplyOverrides("Default")
            local overridden = PTProfileManager.GetProfile("Default")
            assert(overridden.HealthBarStyle == "Solid" and overridden.NameText.Color == "Class" and overridden.Width == 114)
            """
        )

    def test_adjust_name_position_zero_overlap_across_profiles(self):
        l = make_full_uf_env()
        l.execute(
            """
            local function checkFrame(profileName, unit, role, mark)
                UNIT_ROLES[unit] = role
                RAID_MARKS[unit] = mark
                local prof = PTProfileManager.GetDefaultProfile(profileName)
                local grp = PTUnitFrameGroup:New("Test_"..profileName, "all", {unit}, false, prof, false)
                local ui = PTUnitFrame:New(unit, false)
                grp:AddUI(ui)
                ui:UpdateRole()
                ui:UpdateRaidMark()

                local barW = prof.Width
                local nameX = ui.nameText.points[4]
                local nameW = ui.nameText:GetWidth()
                local nameLeft = nameX
                local nameRight = nameX + nameW

                assert(nameW >= 12, profileName..": name width must be >= 12")
                assert(nameLeft >= 0 and nameRight <= barW, profileName..": name out of bounds ["..nameLeft..","..nameRight.."]")

                if role then
                    local rx = ui.roleIcon.frame.points[4]
                    local rw = ui.roleIcon.frame:GetWidth()
                    if prof.RoleIcon.AlignmentH == "LEFT" then
                        assert(nameLeft >= rx + rw + 3,
                            profileName..": NameText overlaps RoleIcon ("..nameLeft.." < "..(rx + rw + 3)..")")
                    end
                end
                if mark then
                    local mx = ui.raidMarkIcon.frame.points[4]
                    local mw = ui.raidMarkIcon.frame:GetWidth()
                    if prof.RaidMarkIcon.AlignmentH == "RIGHT" then
                        local markLeft = barW + mx - mw
                        assert(nameRight <= markLeft - 3,
                            profileName..": NameText overlaps RIGHT RaidMarkIcon ("..nameRight.." > "..(markLeft - 3)..")")
                    elseif prof.RaidMarkIcon.AlignmentH == "LEFT" then
                        assert(nameLeft >= mx + mw + 3,
                            profileName..": NameText overlaps LEFT RaidMarkIcon ("..nameLeft.." < "..(mx + mw + 3)..")")
                        if role and prof.RoleIcon.AlignmentH == "LEFT" then
                            local rx = ui.roleIcon.frame.points[4]
                            local rw = ui.roleIcon.frame:GetWidth()
                            assert(mx >= rx + rw + 2,
                                profileName..": LEFT RaidMarkIcon overlaps RoleIcon ("..mx.." < "..(rx + rw + 2)..")")
                        end
                    end
                end
            end

            for _, profileName in ipairs({"Default", "Small", "Long", "Enemy"}) do
                local unit = (profileName == "Enemy") and "enemy1" or "player"
                checkFrame(profileName, unit, nil, nil)
                checkFrame(profileName, unit, "Tank", nil)
                checkFrame(profileName, unit, nil, 8)
                checkFrame(profileName, unit, "Healer", 8)
            end
            """
        )

    def test_readable_colors_for_dead_offline_enemy_pet_and_outlines(self):
        l = make_full_uf_env()
        l.execute(
            """
            local UF = PTGuiTheme.UnitFrame
            local function hexOf(c)
                return string.format("|cFF%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
            end

            local prof = PTProfileManager.GetDefaultProfile("Default")
            local grp = PTUnitFrameGroup:New("Party", "party", {"player", "party1", "party2", "party3", "pet", "target"}, false, prof, false)

            local function makeUI(u)
                local ui = PTUnitFrame:New(u, false)
                grp:AddUI(ui)
                ui:UpdateAll()
                return ui
            end

            -- Alive Shaman player: HealthNormal default font color, NameWhite name, ClassBarColors bar, TopSheen present
            local alive = makeUI("player")
            assert(alive.topSheen ~= nil, "topSheen texture must exist")
            assert(alive.healthText.textColor[1] == UF.Text.HealthNormal[1], "healthText must use HealthNormal, not yellow")
            assert(alive.powerText.textColor[1] == UF.Text.HealthNormal[1], "powerText must use HealthNormal, not yellow")
            assert(string.find(alive.nameText:GetText(), hexOf(UF.Text.NameWhite), 1, true) == 1)
            local sh = UF.ClassBarColors["SHAMAN"]
            assert(alive.healthBar.barColor[1] == sh[1] and alive.healthBar.barColor[2] == sh[2] and alive.healthBar.barColor[3] == sh[3])
            assert(alive.incomingHealthBar.alpha == 0.36 and alive.incomingDirectHealthBar.alpha == 0.42)

            -- Dead Shaman: NameMuted (high contrast on dark dead bar), StatusDead, HealthBgDead, dimmed roleIcon
            local dead = makeUI("party1")
            assert(string.find(dead.nameText:GetText(), hexOf(UF.Text.NameMuted), 1, true) == 1, "Dead name must use NameMuted")
            assert(string.find(dead.healthText:GetText(), hexOf(UF.Text.StatusDead), 1, true) == 1, "Dead status must use StatusDead")
            assert(dead.healthBar.background.textureArgs[1] == UF.Backdrop.HealthBgDead[1])
            assert(dead.roleIcon.icon:GetAlpha() == 0.42, "Dead role icon should dim to 0.42")

            -- Offline Warlock: NameMuted, StatusOffline, dimmed roleIcon
            local off = makeUI("party2")
            assert(string.find(off.nameText:GetText(), hexOf(UF.Text.NameMuted), 1, true) == 1, "Offline name must use NameMuted")
            assert(string.find(off.healthText:GetText(), hexOf(UF.Text.StatusOffline), 1, true) == 1, "Offline status must use StatusOffline")
            assert(off.roleIcon.icon:GetAlpha() == 0.42, "Offline role icon should dim to 0.42")

            -- Feign Death Hunter: stays NameWhite (not muted), shows Feign, full roleIcon alpha
            local feign = makeUI("party3")
            assert(string.find(feign.nameText:GetText(), hexOf(UF.Text.NameWhite), 1, true) == 1, "Feign hunter should keep alive name color")
            assert(feign.healthText:GetText() == "Feign")
            assert(feign.roleIcon.icon:GetAlpha() == 1, "Feign hunter role icon should remain full alpha")

            -- Friendly Pet: NameWhite, PetBarColor
            local pet = makeUI("pet")
            assert(string.find(pet.nameText:GetText(), hexOf(UF.Text.NameWhite), 1, true) == 1)
            local pc = UF.PetBarColor
            assert(pet.healthBar.barColor[1] == pc[1] and pet.healthBar.barColor[2] == pc[2] and pet.healthBar.barColor[3] == pc[3])

            -- Enemy Target: NameEnemy (near-white, not red-on-red), HostileBarColor
            local enemy = makeUI("target")
            assert(string.find(enemy.nameText:GetText(), hexOf(UF.Text.NameEnemy), 1, true) == 1, "Enemy name must use NameEnemy")
            local hc = UF.HostileBarColor
            assert(enemy.healthBar.barColor[1] == hc[1] and enemy.healthBar.barColor[2] == hc[2] and enemy.healthBar.barColor[3] == hc[3])

            -- Outlines: Target, Aggro, AggroTarget
            alive.targeted = true
            alive:UpdateOutline()
            assert(alive.targetOutline.borderColor[1] == UF.Outline.Target[1] and alive.targetOutline.borderColor[4] == UF.Outline.Target[4])
            UNIT_AGGRO["player"] = true
            alive:UpdateOutline()
            assert(alive.targetOutline.borderColor[1] == UF.Outline.AggroTarget[1] and alive.targetOutline.borderColor[2] == UF.Outline.AggroTarget[2])
            alive.targeted = false
            alive:UpdateOutline()
            assert(alive.targetOutline.borderColor[1] == UF.Outline.Aggro[1] and alive.targetOutline.borderColor[2] == UF.Outline.Aggro[2])
            """
        )

    def test_unit_frame_group_machined_card_geometry_and_lock_state(self):
        l = make_full_uf_env()
        l.execute(
            """
            local UF = PTGuiTheme.UnitFrame
            local prof = PTProfileManager.GetDefaultProfile("Default")
            local grp = PTUnitFrameGroup:New("Party", "party", {"player"}, false, prof, false)
            local ui = PTUnitFrame:New("player", false)
            grp:AddUI(ui)

            local pad = UF.Header.Padding
            local hh = UF.Header.Height
            assert(hh == 18 and pad == 3)
            assert(grp.headerAccent ~= nil, "headerAccent must be created")
            assert(grp.header:GetHeight() == 18)
            assert(grp.container:GetWidth() == prof.Width + pad * 2)
            assert(grp.container:GetHeight() == hh + prof:GetHeight() + pad * 2)
            -- Flush 1px Flat border (zero overhang)
            assert(grp.borderFrame:GetWidth() == grp.container:GetWidth())
            assert(grp.borderFrame:GetHeight() == grp.container:GetHeight())
            -- Unit frame inset by pad
            assert(ui.rootContainer.points[4] == pad)
            assert(ui.rootContainer.points[5] == -(hh + pad))

            -- Unlocked border color vs locked border color
            assert(grp.borderFrame.borderColor[1] == UF.Backdrop.ContainerBorderUnlocked[1])
            PTOptions.FrameOptions["Party"] = { Locked = true }
            grp:UpdateHeaderColor()
            assert(grp.borderFrame.borderColor[1] == UF.Backdrop.ContainerBorder[1])
            assert(grp.headerAccent.vertexColor[1] == UF.Header.LockedAccent[1])
            assert(grp.label.textColor[1] == UF.Header.LockedText[1])
            """
        )


if __name__ == "__main__":
    unittest.main()
