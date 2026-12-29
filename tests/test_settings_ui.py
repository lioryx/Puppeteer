from pathlib import Path
import re
import unittest
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]

SETTINGS_LUA_FILES = [
    "libs/gui/Theme.lua",
    "libs/gui/Component.lua",
    "libs/gui/abstract/TabComponent.lua",
    "libs/gui/component/Checkbox.lua",
    "libs/gui/component/Dropdown.lua",
    "libs/gui/component/EditBox.lua",
    "libs/gui/component/EditBoxSlider.lua",
    "libs/gui/component/Slider.lua",
    "libs/gui/component/Button.lua",
    "libs/gui/component/ScrollFrame.lua",
    "libs/gui/component/Text.lua",
    "libs/gui/component/Title.lua",
    "libs/gui/component/Container.lua",
    "libs/gui/component/MultiLineEditBox.lua",
    "libs/gui/component/TabPanel.lua",
    "libs/gui/frame/TabFrame.lua",
    "libs/gui/frame/SimpleDialog.lua",
    "ProfileManager.lua",
    "PTUnitFrame.lua",
    "Puppeteer.lua",
    "core/Command.lua",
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


def make_settings_ui_env(locale: str = "zhCN", player_class: str = "PRIEST", has_classic_api: bool = True) -> LuaRuntime:
    l = LuaRuntime(unpack_returned_tuples=True)
    classic_api_setup = (
        """
        CLASSIC_API_VERSION = "1.0"
        ClassicAPI = {
            UnitGUID = function(u) return "0x0001_"..tostring(u) end,
            UnitDistanceSquared = function() return 100 end,
            UnitInLineOfSight = function() return true end,
            C_Timer = { After = function() end },
        }
        """
        if has_classic_api
        else ""
    )
    l.execute(
        f"""
        table.getn = table.getn or function(t) return #t end
        table.setn = function() end
        math.mod = math.mod or math.fmod
        unpack = unpack or table.unpack
        getglobal = function(name) return _G[name] end

        MAX_RAID_MEMBERS = 40
        MAX_PARTY_MEMBERS = 4
        RANK = "Rank"
        UISpecialFrames = {{}}
        SlashCmdList = {{}}
        CHAT_MESSAGES = {{}}
        DEFAULT_CHAT_FRAME = {{
            AddMessage = function(_, msg) table.insert(CHAT_MESSAGES, msg) end
        }}
        NORMAL_FONT_COLOR = {{ r = 1, g = 0.82, b = 0 }}

        function GetTime() return 100 end
        function GetLocale() return "{locale}" end
        function GetScreenWidth() return 1365 end
        function GetScreenHeight() return 768 end
        function GetAddOnMetadata() return "1.1.3" end
        function IsAddOnLoaded() return false end
        function PlaySound() end
        function PlaySoundFile() end
        function ReloadUI() _G.RELOAD_CALLED = true end
        function SetRaidTargetIconTexture() end
        function MouseIsOver() return true end
        function GetNumPartyMembers() return 1 end
        function GetNumRaidMembers() return 0 end
        function GetRaidTargetIndex() return nil end
        function UIDropDownMenu_SetText(text, frame) if frame then frame._uidText = text end end
        function UIDropDownMenu_GetText(frame) return frame and frame._uidText or "" end
        function UIDropDownMenu_SetAnchor() end
        function ToggleDropDownMenu() end
        function UnitExists(u)
            if u == "player" or u == "party1" or u == "target" then return 1, "0x0001_"..u end
            return nil
        end
        function UnitName(u) return u end
        function UnitClass(u) return "{player_class}", "{player_class}" end
        function UnitHealth() return 1500 end
        function UnitHealthMax() return 2000 end
        function UnitMana() return 2000 end
        function UnitManaMax() return 3000 end
        function UnitIsPlayer() return true end
        function UnitIsConnected() return true end
        function UnitIsGhost() return false end
        function UnitCanAttack() return false end
        function UnitIsEnemy() return false end
        function UnitIsUnit(a, b) return a ~= nil and a == b end
        function UnitIsPVP() return false end
        function UnitFactionGroup() return "Alliance" end
        function UnitIsCharmed() return false end
        function UnitIsVisible() return true end
        function UnitIsDead() return false end
        function UnitPowerType() return 0 end
        function GetSpellInfo(id)
            if id == 2006 then return "Resurrection", "Rank 1", "icon" end
            return "Spell"..tostring(id), "Rank 1", "icon"
        end
        function GetSpellRecField(id, field)
            if field == "name" then
                if id == 2006 then return "Resurrection" end
                return "Spell"..tostring(id)
            end
            return nil
        end
        function QueueSpellByName() end
        function GetNampowerVersion() return 3, 2, 0 end
        {classic_api_setup}

        ALL_CREATED_WIDGETS = {{}}
        ALL_FONT_STRINGS = {{}}

        local function makeWidget(kind, name, parent)
            local w = {{
                kind = kind or "Frame",
                name = name,
                parent = parent,
                shown = true,
                enabled = 1,
                width = 100,
                height = 24,
                alpha = 1,
                value = 0,
                minVal = 0,
                maxVal = 100,
                step = 1,
                text = "",
                scripts = {{}},
                points = {{}},
                children = {{}},
                textures = {{}},
                fontStrings = {{}},
                highlighted = false,
                focused = false,
            }}
            table.insert(ALL_CREATED_WIDGETS, w)
            if parent and parent.children then
                table.insert(parent.children, w)
            end
            function w:GetObjectType() return self.kind end
            function w:GetName() return self.name end
            function w:Show()
                local was = self.shown
                self.shown = true
                if not was and self.scripts.OnShow then
                    local prev = _G.this; _G.this = self
                    self.scripts.OnShow()
                    _G.this = prev
                end
            end
            function w:Hide()
                local was = self.shown
                self.shown = false
                if was and self.scripts.OnHide then
                    local prev = _G.this; _G.this = self
                    self.scripts.OnHide()
                    _G.this = prev
                end
            end
            function w:IsShown() return self.shown and 1 or nil end
            function w:IsVisible() return self.shown and 1 or nil end
            function w:SetWidth(v) self.width = v end
            function w:GetWidth() return self.width end
            function w:SetHeight(v) self.height = v end
            function w:GetHeight() return self.height end
            function w:SetSize(x, y) self.width = x; self.height = y end
            function w:SetAlpha(a) self.alpha = a end
            function w:GetAlpha() return self.alpha end
            function w:Enable() self.enabled = 1 end
            function w:Disable() self.enabled = 0 end
            function w:IsEnabled() return self.enabled end
            function w:SetMinMaxValues(lo, hi) self.minVal = lo; self.maxVal = hi end
            function w:GetMinMaxValues() return self.minVal, self.maxVal end
            function w:SetValue(v)
                self.value = v
                if self.scripts.OnValueChanged then
                    local prev, prevArg1 = _G.this, _G.arg1
                    _G.this = self; _G.arg1 = v
                    self.scripts.OnValueChanged()
                    _G.this = prev; _G.arg1 = prevArg1
                end
            end
            function w:GetValue() return self.value end
            function w:SetValueStep(s) self.step = s end
            function w:GetValueStep() return self.step end
            function w:SetOrientation(o) self.orientation = o end
            function w:GetOrientation() return self.orientation or "HORIZONTAL" end
            function w:SetThumbTexture(t) self.thumb = makeWidget("Texture", nil, self); self.thumb:SetTexture(t) end
            function w:GetThumbTexture() return self.thumb end
            function w:SetStatusBarTexture(t) self.statusBarTexture = t end
            function w:SetStatusBarColor(r, g, b) self.barColor = {{r, g, b}} end
            function w:SetText(t)
                self.text = t ~= nil and tostring(t) or ""
                if self.kind == "EditBox" and self.scripts.OnTextChanged then
                    local prev = _G.this; _G.this = self
                    self.scripts.OnTextChanged()
                    _G.this = prev
                end
            end
            function w:GetText() return self.text end
            function w:GetStringWidth() return string.len(self.text or "") * 6 end
            function w:SetTextColor(r, g, b) self.textColor = {{r, g, b}} end
            function w:GetTextColor()
                if self.textColor then return self.textColor[1], self.textColor[2], self.textColor[3] end
                return 1, 1, 1
            end
            if kind == "FontString" or kind == "EditBox" then
                function w:SetFont(f, sz, flags) self.font = {{f, sz, flags}} end
                function w:GetFont()
                    if self.font then return self.font[1], self.font[2], self.font[3] end
                    return "Fonts\\\\FRIZQT__.TTF", 12, ""
                end
            end
            function w:SetJustifyH(j) self.justifyH = j end
            function w:GetJustifyH() return self.justifyH or "LEFT" end
            function w:SetJustifyV(j) self.justifyV = j end
            function w:GetJustifyV() return self.justifyV or "MIDDLE" end
            function w:SetNonSpaceWrap(b) self.nonSpaceWrap = b end
            function w:CanNonSpaceWrap() return self.nonSpaceWrap end
            function w:SetShadowOffset(x, y) self.shadowOffset = {{x, y}} end
            function w:SetTextInsets() end
            function w:SetAutoFocus(b) self.autoFocus = b end
            function w:IsAutoFocus() return self.autoFocus end
            function w:SetMultiLine(b) self.multiLine = b end
            function w:IsMultiLine() return self.multiLine end
            function w:SetNumeric(b) self.numeric = b end
            function w:IsNumeric() return self.numeric end
            function w:SetFocus()
                self.focused = true
                if self.scripts.OnEditFocusGained then
                    local prev = _G.this; _G.this = self
                    self.scripts.OnEditFocusGained()
                    _G.this = prev
                end
            end
            function w:ClearFocus()
                self.focused = false
                if self.scripts.OnEditFocusLost then
                    local prev = _G.this; _G.this = self
                    self.scripts.OnEditFocusLost()
                    _G.this = prev
                end
            end
            function w:HighlightText() self.highlighted = true end
            function w:Insert(s) self.text = (self.text or "")..s end
            function w:SetTexture(r, g, b, a) self.textureArgs = {{r, g, b, a}} end
            function w:SetTexCoord() end
            function w:SetVertexColor(r, g, b, a) self.vertexColor = {{r, g, b, a}} end
            function w:SetBackdrop(bd) self.backdrop = bd end
            function w:SetBackdropColor(r, g, b, a) self.backdropColor = {{r, g, b, a}} end
            function w:SetBackdropBorderColor(r, g, b, a) self.borderColor = {{r, g, b, a}} end
            function w:SetPoint(...) table.insert(self.points, {{...}}) end
            function w:ClearAllPoints() self.points = {{}} end
            function w:SetAllPoints() end
            function w:SetHitRectInsets() end
            function w:SetParent(p)
                if self.parent and self.parent.children then
                    for i, c in ipairs(self.parent.children) do
                        if c == self then table.remove(self.parent.children, i); break end
                    end
                end
                self.parent = p
                if p and p.children then
                    table.insert(p.children, self)
                end
            end
            function w:GetParent() return self.parent end
            function w:GetChildren() return unpack(self.children) end
            function w:SetFrameLevel(lv) self.level = lv end
            function w:GetFrameLevel() return self.level or 1 end
            function w:SetFrameStrata() end
            function w:SetToplevel() end
            if kind ~= "FontString" and kind ~= "Texture" then
                function w:EnableMouse(b) self.mouseEnabled = b end
                function w:EnableMouseWheel(b) self.wheelEnabled = b end
                function w:HasScript(k) return true end
                function w:SetScript(k, fn) self.scripts[k] = fn end
                function w:GetScript(k) return self.scripts[k] end
            end
            function w:SetMovable() end
            function w:SetUserPlaced() end
            function w:SetClampedToScreen() end
            function w:RegisterForClicks() end
            function w:RegisterForDrag() end
            function w:SetNormalTexture() end
            function w:SetHighlightTexture() end
            function w:SetPushedTexture() end
            function w:GetNormalTexture()
                self._nt = self._nt or makeWidget("Texture", nil, self); return self._nt
            end
            function w:GetPushedTexture()
                self._pt = self._pt or makeWidget("Texture", nil, self); return self._pt
            end
            function w:GetDisabledTexture()
                self._dt = self._dt or makeWidget("Texture", nil, self); return self._dt
            end
            function w:GetHighlightTexture()
                self._ht = self._ht or makeWidget("Texture", nil, self); return self._ht
            end
            function w:SetScrollChild(c) self.scrollChild = c end
            function w:UpdateScrollChildRect() end
            function w:SetVerticalScroll(v) self.vScroll = v end
            function w:GetVerticalScroll() return self.vScroll or 0 end
            function w:GetVerticalScrollRange() return 200 end
            function w:Click()
                if self.scripts.OnClick then
                    local prev = _G.this; _G.this = self
                    self.scripts.OnClick()
                    _G.this = prev
                end
            end
            function w:CreateTexture(n)
                local t = makeWidget("Texture", n, self)
                table.insert(self.textures, t)
                return t
            end
            function w:CreateFontString(n)
                local fs = makeWidget("FontString", n, self)
                table.insert(self.fontStrings, fs)
                table.insert(ALL_FONT_STRINGS, fs)
                if n then _G[n] = fs end
                return fs
            end
            function w:GetFontString()
                self._fs = self._fs or self:CreateFontString()
                return self._fs
            end
            function w:GetLeft() return 100 end
            function w:GetRight() return 100 + (self.width or 100) end
            function w:GetTop() return 600 end
            function w:GetBottom() return 600 - (self.height or 24) end
            function w:GetPoint()
                local pt = self.points[1]
                if pt then return pt[1] or "TOPLEFT", UIParent, pt[3] or "TOPLEFT", pt[4] or 100, pt[5] or -100 end
                return "TOPLEFT", UIParent, "TOPLEFT", 100, -100
            end
            function w:SetOwner(owner)
                assert(owner == nil or owner.kind ~= "FontString", "WoW 1.12 GameTooltip:SetOwner cannot accept a FontString")
                self._owner = owner
            end
            function w:AddFontStrings() end
            function w:ClearLines() self._lines = {{}} end
            function w:AddLine(t) self._lines = self._lines or {{}}; table.insert(self._lines, t) end
            function w:AddDoubleLine() end
            function w:RegisterEvent() end
            return w
        end

        UIParent = makeWidget("Frame", "UIParent", nil)
        UIParent:SetSize(1365, 768)
        WorldFrame = UIParent
        DropDownList1 = makeWidget("Frame", "DropDownList1", UIParent)
        Minimap = makeWidget("Frame", "Minimap", UIParent)
        GameFontNormal = {{ GetFont = function() return "Fonts\\\\FRIZQT__.TTF" end }}

        function CreateFrame(kind, name, parent, template)
            if type(name) == "string" and parent and parent.name then
                name = string.gsub(name, "%$parent", parent.name)
            end
            local f = makeWidget(kind, name, parent)
            if name then _G[name] = f end
            if template == "UIDropDownMenuTemplate" and name then
                for _, part in ipairs({{"Left", "Middle", "Right", "Button", "Text"}}) do
                    local p = makeWidget("Frame", name..part, f)
                    _G[name..part] = p
                end
            end
            return f
        end

        local compostStub = {{
            GetTable = function() return {{}} end,
            Acquire = function(_, ...) return {{...}} end,
            AcquireHash = function(_, ...)
                local t = {{}}
                local args = {{...}}
                for i = 1, table.getn(args), 2 do
                    if args[i] ~= nil then t[args[i]] = args[i + 1] end
                end
                return t
            end,
            Reclaim = function() end,
            Erase = function(_, t) for k in pairs(t) do t[k] = nil end return t end
        }}
        function AceLibrary(name)
            if name == "Compost-2.0" then return compostStub end
            if name == "AceAddon-2.0" then return {{ new = function() return {{ RegisterEvent = function() end }} end }} end
            if name == "Banzai-1.0" then return {{ GetUnitAggroByUnitId = function() return false end }} end
            if name == "HealComm-1.0" then return {{ getHeal = function() return 0 end }} end
            return {{}}
        end

        PTUnit = {{
            Get = function()
                return {{
                    BuffsMap = {{}}, DebuffsMap = {{}}, AfflictedDebuffTypes = {{}}, TrackedDebuffTypes = {{}},
                    GetDistance = function() return 0 end,
                    IsInSight = function() return true end,
                    IsBeingResurrected = function() return false end,
                    HasBuffIDOrName = function() return false end
                }}
            end
        }}
        """
    )

    load_order = [
        "libs/ClientAPI.lua",
        "libs/Spells.lua",
        "libs/Util.lua",
        "locale/Locale.lua",
        "locale/zhCN.lua",
        "locale/UI.lua",
        "libs/gui/PTGuiLib.lua",
        "libs/gui/Theme.lua",
        "libs/gui/Component.lua",
        "libs/gui/abstract/TabComponent.lua",
        "libs/gui/component/Container.lua",
        "libs/gui/component/ScrollFrame.lua",
        "libs/gui/component/Button.lua",
        "libs/gui/component/Checkbox.lua",
        "libs/gui/component/Text.lua",
        "libs/gui/component/Title.lua",
        "libs/gui/component/Slider.lua",
        "libs/gui/component/Dropdown.lua",
        "libs/gui/component/EditBox.lua",
        "libs/gui/component/MultiLineEditBox.lua",
        "libs/gui/component/TabPanel.lua",
        "libs/gui/component/EditBoxSlider.lua",
        "libs/gui/frame/TabFrame.lua",
        "libs/gui/frame/SimpleDialog.lua",
        "gui/component/uf/Arrow.lua",
        "Puppeteer.lua",
        "core/Command.lua",
        "core/Bindings.lua",
        "PuppeteerSettings.lua",
        "PTUnitFrame.lua",
        "PTUnitFrameGroup.lua",
        "Profile.lua",
        "ProfileManager.lua",
        "gui/component/InputBlock.lua",
        "gui/component/LoadScriptEditor.lua",
        "gui/Settings.lua",
    ]
    for rel in load_order:
        l.execute((ROOT / rel).read_text(encoding="utf-8"))

    # Stub the Bindings-only widgets not under test so PTSettingsGui.Init() runs completely
    l.execute(
        """
        local stubBind = PTGuiComponent:Extend("puppeteer_spell_bind_interface")
        function stubBind:New()
            local o = setmetatable({}, self)
            o:SetHandle(CreateFrame("Frame", self:GenerateName()))
            return o
        end
        function stubBind:ClearSpellLines() end
        function stubBind:AddSpellLine() end
        function stubBind:SetBindings() end
        PTGuiLib.RegisterComponent(stubBind)

        PuppeteerSettings.SetDefaults()
        PTProfileManager.InitializeDefaultProfiles()
        PTBindings = {
            SelectedLoadout = "Default",
            Loadouts = {
                Default = {
                    UseFriendlyForHostile = false,
                    Bindings = { Friendly = { None = {} }, Hostile = { None = {} } }
                }
            }
        }
        Puppeteer.CheckTarget = function() end
        Puppeteer.CheckGroup = function() end
        Puppeteer.CheckPartyFramesEnabled = function() end
        Puppeteer.UpdateAllIncomingHealing = function() end
        Puppeteer.SetOutOfRangeArrowEnabled = function() end
        Puppeteer.SetLFTAutoRoleEnabled = function() end
        Puppeteer.InitRoleDropdown = function() end
        Puppeteer.SetEnemyTrackingEnabled = function() end
        Puppeteer.GetUnitAssignedRole = function() return nil end

        local partyProf = PTProfileManager.GetProfile("Default")
        local grp = PTUnitFrameGroup:New("Party", "party", {"player", "party1"}, false, partyProf, false)
        local ui = PTUnitFrame:New("player", false)
        table.insert(Puppeteer.AllUnitFrames, ui)
        Puppeteer.PTUnitFrames["player"] = {ui}
        grp:AddUI(ui, true)
        Puppeteer.UnitFrameGroups["Party"] = grp

        local raidProf = PTProfileManager.GetProfile("Small")
        local rgrp = PTUnitFrameGroup:New("Raid", "raid", {"raid1"}, false, raidProf, false)
        Puppeteer.UnitFrameGroups["Raid"] = rgrp

        PTSettingsGui.Init()
        """
    )
    return l


class SettingsUITests(unittest.TestCase):
    def test_all_settings_lua_files_compile_and_are_lua50_clean(self):
        l = LuaRuntime(unpack_returned_tuples=True)
        for rel in SETTINGS_LUA_FILES:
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

    def test_settings_gui_initializes_cleanly_in_enus_and_zhcn(self):
        for loc in ("enUS", "zhCN"):
            l = make_settings_ui_env(locale=loc)
            tab_count = l.eval("PTSettingsGui.TabFrame:GetTabCount()")
            self.assertEqual(tab_count, 4, f"Expected 4 top-level tabs in {loc}")
            opt_tabs = l.eval('PTSettingsGui.TabFrame:GetTabContainer("Options").TabPanel:GetTabCount()')
            self.assertEqual(opt_tabs, 5, f"Expected 5 Options sub-tabs in {loc}")
            override_count = l.eval("PTUtil.GetTableSize(PTSettingsGui.StyleOverrideComponents)")
            self.assertEqual(override_count, 28, f"Expected all 28 style overrides in {loc}")

    def test_options_dependencies_and_disabled_states(self):
        # Warrior: non-resurrection, non-mana class
        lw = make_settings_ui_env(locale="enUS", player_class="WARRIOR")
        lw.execute(
            """
            local casting = PTSettingsGui.TabFrame:GetTabContainer("Options").TabPanel:GetTabContainer("Casting")
            local foundAutoRes = false
            for _, w in ipairs(ALL_CREATED_WIDGETS) do
                if w.kind == "FontString" and w:GetText() == "Auto Resurrect" then
                    foundAutoRes = true
                    local r, g, b = w:GetTextColor()
                    assert(r == PTGuiTheme.Colors.TEXT_DISABLED[1], "Warrior Auto Resurrect label must be dimmed")
                end
            end
            assert(foundAutoRes, "Auto Resurrect label not found")
            """
        )

        # Priest: resurrection + mana user; test SpellsTooltip & AlwaysShowTarget dependencies
        lp = make_settings_ui_env(locale="enUS", player_class="PRIEST")
        lp.execute(
            """
            -- Find checkboxes by tooltip/text order in SpellsTooltip and Other
            local function findDropdownWithText(text)
                for _, w in ipairs(ALL_CREATED_WIDGETS) do
                    if w.GuiInstance and w.GuiInstance:Type() == "dropdown" and w.GuiInstance:GetText() == text then
                        return w.GuiInstance
                    end
                end
            end

            local attachDd = findDropdownWithText("Button")
            local powerAsDd = findDropdownWithText("Power %")
            assert(attachDd and powerAsDd, "Expected SpellsTooltip dropdowns")
            assert(attachDd:IsEnabled() == 1, "Attach To should start enabled for Priest")
            assert(powerAsDd:IsEnabled() == 1, "Show Power As should start enabled")

            -- Locate Enable Spells Tooltip checkbox (first checkbox in Tooltip Content card)
            local stContainer = PTSettingsGui.TabFrame:GetTabContainer("Options").TabPanel:GetTabContainer("Spells Tooltip")
            local leftCard = stContainer:GetHandle().children[1]
            local enableCB
            for _, child in ipairs(leftCard.children) do
                if child.GuiInstance and child.GuiInstance:Type() == "checkbox" then
                    enableCB = child
                    break
                end
            end
            assert(enableCB, "Enable Spells Tooltip checkbox not found")
            enableCB:Click() -- toggle OFF
            assert(PTOptions.SpellsTooltip.Enabled == false)
            assert(attachDd:IsEnabled() == nil, "Attach To must disable when SpellsTooltip is OFF")
            assert(powerAsDd:IsEnabled() == nil, "Show Power As must disable when SpellsTooltip is OFF")

            -- Clicking disabled dropdown must not open popup
            attachDd:OpenFlatPopup()
            assert(not attachDd:IsToggledOn(), "Disabled dropdown must not open popup")

            enableCB:Click() -- toggle back ON
            assert(attachDd:IsEnabled() == 1, "Attach To must re-enable when SpellsTooltip is ON")
            assert(powerAsDd:IsEnabled() == 1, "Show Power As must re-enable when SpellsTooltip is ON")

            -- Test Always Show Target disabling Friendly / Hostile checkboxes in Other tab
            local otherContainer = PTSettingsGui.TabFrame:GetTabContainer("Options").TabPanel:GetTabContainer("Other")
            local otherLeft = otherContainer:GetHandle().children[1]
            local otherCBs = {}
            for _, child in ipairs(otherLeft.children) do
                if child.GuiInstance and child.GuiInstance:Type() == "checkbox" then
                    table.insert(otherCBs, child)
                end
            end
            assert(table.getn(otherCBs) >= 3)
            assert(otherCBs[2].GuiInstance:IsEnabled() == 1, "Friendly target toggle starts enabled")
            assert(otherCBs[3].GuiInstance:IsEnabled() == 1, "Hostile target toggle starts enabled")
            otherCBs[1]:Click() -- Always Show Target ON
            assert(PTOptions.AlwaysShowTargetFrame == true)
            assert(otherCBs[2].GuiInstance:IsEnabled() == nil, "Friendly target toggle must disable when Always Show Target is ON")
            assert(otherCBs[3].GuiInstance:IsEnabled() == nil, "Hostile target toggle must disable when Always Show Target is ON")
            otherCBs[1]:Click() -- OFF again
            assert(otherCBs[2].GuiInstance:IsEnabled() == 1, "Friendly target toggle must re-enable")
            """
        )

    def test_customize_readonly_traversal_live_overrides_and_reset(self):
        l = make_settings_ui_env(locale="zhCN")
        l.execute(
            """
            -- 1. Reading nested overrides must NEVER mutate or pollute PTOptions.StyleOverrides
            local styleTable = PTOptions.StyleOverrides["Default"]
            assert(PTUtil.IsTableEmpty(styleTable), "Clean style override table must stay empty after Init/Populate")
            assert(PTSettingsGui.GetStyleOverride(styleTable, "NameText.Color") == nil)
            assert(PTSettingsGui.GetStyleOverride(styleTable, "ShowDistanceThreshold.Friendly") == nil)
            assert(PTUtil.IsTableEmpty(styleTable), "GetStyleOverride must be strictly read-only")
            assert(PTSettingsGui.CountStyleOverrides("Default") == 0)
            assert(PTSettingsGui.ResetStyleOverridesButton:IsEnabled() == 0, "Reset button disabled with 0 overrides")

            -- 2. Boolean override displays localized text (never raw 'true'/'false')
            local splitComp = PTSettingsGui.StyleOverrideComponents["SplitRaidIntoGroups"]
            local splitText = splitComp.dropdown:GetText()
            assert(string.find(splitText, "开启", 1, true) ~= nil, "Expected localized boolean default, got: "..tostring(splitText))
            assert(string.find(splitText, "true", 1, true) == nil, "Must not leak raw 'true'")

            -- 3. Unchecked slider shows muted default preview and hides slider
            local widthComp = PTSettingsGui.StyleOverrideComponents["Width"]
            assert(not widthComp.slider:IsShown(), "Unchecked width slider should be hidden")
            assert(widthComp.defaultPreview:IsShown(), "Unchecked width default preview must be shown")
            assert(string.find(widthComp.defaultPreview:GetText(), "114", 1, true) ~= nil,
                "Default preview should show 114, got: "..tostring(widthComp.defaultPreview:GetText()))

            -- 4. Checking width slider & changing value live-updates Party unit frame without /reload
            widthComp.checkbox:GetHandle():Click()
            assert(widthComp.slider:IsShown(), "Checked width slider should show")
            assert(not widthComp.defaultPreview:IsShown(), "Default preview should hide when slider active")
            assert(PTSettingsGui.CountStyleOverrides("Default") == 1)
            assert(PTSettingsGui.ResetStyleOverridesButton:IsEnabled() == 1)

            widthComp.slider:SetValue(160)
            assert(PTOptions.StyleOverrides["Default"].Width == 160)
            assert(PTProfileManager.GetProfile("Default").Width == 160, "Profile must update live")
            local partyGroup = Puppeteer.UnitFrameGroups["Party"]
            assert(partyGroup:GetProfile().Width == 160, "UnitFrameGroup profile must update live")
            local ui = partyGroup.uis["player"]
            assert(ui.healthBar:GetWidth() == 160, "UnitFrame healthBar width must update live")

            -- 5. Nested override set & clear must prune empty intermediate tables
            PTSettingsGui.SetStyleOverride(PTOptions.StyleOverrides["Default"], "NameText.Color", "Class")
            assert(PTOptions.StyleOverrides["Default"].NameText.Color == "Class")
            PTSettingsGui.SetStyleOverride(PTOptions.StyleOverrides["Default"], "NameText.Color", nil)
            assert(PTOptions.StyleOverrides["Default"].NameText == nil, "Empty intermediate table NameText must be pruned")

            -- 6. Bar texture override live-updates healthBar texture
            local texComp = PTSettingsGui.StyleOverrideComponents["HealthBarStyle"]
            local texOpts = texComp.dropdown:ResolveFlatOptions()
            local solidOpt
            for _, opt in ipairs(texOpts) do
                if opt.option == "Solid" then solidOpt = opt; break end
            end
            assert(solidOpt, "Solid option not found")
            solidOpt.func(solidOpt, texComp.dropdown)
            assert(ui.healthBar.statusBarTexture == Puppeteer.BarStyles["Solid"], "Health bar texture must update live")
            assert(PTSettingsGui.CountStyleOverrides("Default") == 2)

            -- 7. Reset overrides button opens confirmation dialog and live-restores Default width (114)
            PTSettingsGui.ResetStyleOverridesButton:GetHandle():Click()
            assert(table.getn(PTSettingsGui.OverlayStack) == 1, "Reset should open confirm dialog")
            local dialog = PTSettingsGui.OverlayStack[1]
            dialog.Buttons[1]:GetHandle():Click() -- confirm reset
            assert(table.getn(PTSettingsGui.OverlayStack) == 0, "Confirm dialog should close")
            assert(PTSettingsGui.CountStyleOverrides("Default") == 0)
            assert(PTSettingsGui.ResetStyleOverridesButton:IsEnabled() == 0)
            assert(PTProfileManager.GetProfile("Default").Width == 114, "Profile width must live-restore to 114")
            assert(ui.healthBar:GetWidth() == 114, "UnitFrame width must live-restore to 114")
            assert(ui.healthBar.statusBarTexture == Puppeteer.BarStyles["Modern"], "Texture must live-restore to Modern")

            -- 8. ResetFramePosition saves position
            assert(Puppeteer.ResetFramePosition("Party") == true)
            assert(PTOptions.FrameOptions["Party"] and PTOptions.FrameOptions["Party"].Position ~= nil)
            """
        )

    def test_advanced_script_status_about_runtime_and_link_editbox(self):
        l = make_settings_ui_env(locale="zhCN")
        l.execute(
            """
            -- Advanced script status starts as localized Empty
            assert(PTSettingsGui.LoadScriptStatusLabel:GetText() == "空")
            assert(PTSettingsGui.PostLoadScriptStatusLabel:GetText() == "空")

            -- About runtime info updates when loadout changes and About tab is shown
            assert(string.find(PTSettingsGui.AboutSessionInfoLabel:GetText(), "zhCN", 1, true) ~= nil)
            assert(string.find(PTSettingsGui.AboutSessionInfoLabel:GetText(), "默认", 1, true) ~= nil,
                "Default loadout name must be localized in zhCN, got: "..tostring(PTSettingsGui.AboutSessionInfoLabel:GetText()))
            assert(string.find(PTSettingsGui.AboutModSummaryLabel:GetText(), "Nampower", 1, true) ~= nil)
            assert(string.find(PTSettingsGui.AboutModSummaryLabel:GetText(), "ClassicAPI", 1, true) ~= nil)

            PTBindings.Loadouts["RaidHeal"] = {
                UseFriendlyForHostile = false,
                Bindings = { Friendly = { None = {} }, Hostile = { None = {} } }
            }
            PTBindings.SelectedLoadout = "RaidHeal"
            PTSettingsGui.TabFrame:SetSelectedTab("About")
            assert(string.find(PTSettingsGui.AboutSessionInfoLabel:GetText(), "RaidHeal", 1, true) ~= nil,
                "About runtime info must refresh on tab show")

            -- Link editbox highlights on focus and rejects edits without infinite recursion
            local linkBox = PTSettingsGui.CreateLinkEditbox(PTSettingsGui.TabFrame, "https://example.test/repo")
            linkBox:SetFocus()
            assert(linkBox:GetHandle().highlighted == true, "Link editbox must highlight text on focus")
            linkBox:SetText("tampered")
            assert(linkBox:GetText() == "https://example.test/repo", "Link editbox must stay read-only")
            """
        )

    def test_audit_regressions_tooltips_dropdowns_sliders_testmode_and_anchors(self):
        l = make_settings_ui_env(locale="zhCN", has_classic_api=False)
        l.execute(
            """
            -- 1. Hovering a PTGuiText label with tooltip must NOT pass a FontString to GameTooltip:SetOwner
            local widthComp = PTSettingsGui.StyleOverrideComponents["Width"]
            local labelContainer = widthComp.label:GetContainer():GetHandle()
            assert(labelContainer.scripts.OnEnter ~= nil, "Label container must have OnEnter tooltip script")
            local prev = _G.this
            _G.this = labelContainer
            labelContainer.scripts.OnEnter()
            _G.this = prev
            assert(_G.PTGuiInfoTooltip._owner == labelContainer, "Tooltip owner must be the container Frame, not FontString")

            -- 2. Dropdown FlatText has explicit SetHeight(14) to prevent 2-line overflow
            local texDropdown = PTSettingsGui.StyleOverrideComponents["HealthBarStyle"].dropdown
            assert(texDropdown.FlatText:GetHeight() == 14, "Dropdown FlatText must have explicit height 14")
            assert(PTSettingsGui.StyleOverrideDropdown:GetWidth() == 168)
            assert(texDropdown:GetWidth() == 240)

            -- 3. EditBoxSlider snaps typed decimals to value step and clears focus on style switch
            widthComp.checkbox:GetHandle():Click()
            local eb = widthComp.slider:GetEditbox()
            eb:SetFocus()
            eb:SetText("120.7")
            assert(PTOptions.StyleOverrides["Default"].Width == 121,
                "Decimal input should snap to integer step 1, got: "..tostring(PTOptions.StyleOverrides["Default"].Width))
            PTSettingsGui.SetSelectedStyleOverride("Small")
            assert(eb:GetHandle().focused == false, "Switching styles must clear editbox focus")
            assert(not widthComp.slider:IsShown(), "Small style has no width override")
            PTSettingsGui.SetSelectedStyleOverride("Default")
            assert(eb:GetText() == "121", "Switching back must show Default's snapped value 121")

            -- 4. Reset Frame Position updates AnchorDropdown text back to Top Left
            local partyGroup = Puppeteer.UnitFrameGroups["Party"]
            partyGroup:GetContainer():ClearAllPoints()
            partyGroup:GetContainer():SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -50, 50)
            PuppeteerSettings.SaveFramePositions()
            PTSettingsGui.AnchorDropdown:UpdateText()
            assert(PTSettingsGui.AnchorDropdown:GetText() == "Bottom Right")
            Puppeteer.ResetFramePosition("Party")
            PTSettingsGui.TabFrame:SetSelectedTab("Customize")
            assert(PTSettingsGui.AnchorDropdown:GetText() == "Top Left",
                "AnchorDropdown must refresh after position reset, got: "..tostring(PTSettingsGui.AnchorDropdown:GetText()))

            -- 5. Advanced experiments disable when no GUID / Cast support is present
            local advContainer = PTSettingsGui.TabFrame:GetTabContainer("Options").TabPanel:GetTabContainer("Advanced")
            local advLeft = advContainer:GetHandle().children[1]
            local advCBs = {}
            for _, child in ipairs(advLeft.children) do
                if child.GuiInstance and child.GuiInstance:Type() == "checkbox" then
                    table.insert(advCBs, child.GuiInstance)
                end
            end
            assert(table.getn(advCBs) == 3)
            assert(advCBs[1]:IsEnabled() == 1, "Auto Role stays enabled")
            assert(advCBs[2]:IsEnabled() == nil, "Enemy Frames must disable without GUID support")
            assert(advCBs[3]:IsEnabled() == nil, "Cast Icons must disable without cast event support")

            -- 6. Live override in Test Mode updates newly revealed test units immediately
            Puppeteer.TestUI = true
            local extraUI = PTUnitFrame:New("party1", false)
            partyGroup:AddUI(extraUI, true)
            extraUI:Hide(true)
            extraUI.nameText:SetText("")
            PTOptions.StyleOverrides["Default"].MinUnitsX = 2
            Puppeteer.RefreshProfileGroups("Default")
            assert(extraUI:IsShown(), "Test mode slot should be shown after RefreshProfileGroups")
            assert(extraUI.nameText:GetText() ~= "", "Newly revealed test mode unit must be populated by UpdateAll")
            """
        )

    def test_zhcn_settings_ui_has_no_unlocalized_english_labels(self):
        l = make_settings_ui_env(locale="zhCN")
        texts = list(
            l.eval(
                """
                (function()
                    local out = {}
                    for _, fs in ipairs(ALL_FONT_STRINGS) do
                        local t = fs:GetText()
                        if t and t ~= "" then
                            table.insert(out, t)
                        end
                    end
                    return out
                end)()
                """
            ).values()
        )
        # Check for obvious untranslated UI prose sentences (>= 3 ASCII words)
        allowed_patterns = (
            r"^https?://",
            r"^/pt\b",
            r"OldManAlpha",
            r"i2ichardt",
            r"Oldmana",
            r"rj299@yahoo\.com",
            r"SuperWoW",
            r"ClassicAPI",
            r"UnitXP",
            r"Nampower",
            r"Puppeteer",
            r"ChatGPT",
            r"Shagu",
            r"Turtle",
            r"Shift|Control|Alt",
            r"Default",
            r"zhCN",
            r"GUID",
            r"PVP",
            r"LFT",
        )
        leaked = []
        for raw in texts:
            clean = re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", raw).strip()
            if not clean:
                continue
            # If it contains any CJK character, it's localized
            if re.search(r"[\u4e00-\u9fff]", clean):
                continue
            # Ignore pure symbols, version tags, numbers, single technical words
            if re.match(r"^[vX\d\.\-\s·|/>%]+$", clean):
                continue
            if any(re.search(pat, clean) for pat in allowed_patterns):
                continue
            if len(re.findall(r"[A-Za-z]{2,}", clean)) >= 2:
                leaked.append(clean)
        self.assertEqual(leaked, [], f"Untranslated English UI strings found in zhCN Settings UI: {leaked}")


if __name__ == "__main__":
    unittest.main()
