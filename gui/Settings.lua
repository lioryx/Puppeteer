PTSettingsGui = {}
PTUtil.SetEnvironment(PTSettingsGui, PuppeteerSettings)
local util = PTUtil
local colorize = util.Colorize
local compost = AceLibrary("Compost-2.0")
local GetOption = PuppeteerSettings.GetOption
local SetOption = PuppeteerSettings.SetOption
local T = PTLocale.T

TabFrame = PTGuiLib.Get("tab_frame"):Hide()

function Init()
    local C = PTGuiTheme.Colors

    TabFrame:SetPoint("CENTER")
        :SetSize(760, 560)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_DIALOG)
        :SetSpecial()
        :SetTabStyle("primary")

    local origHide = TabFrame:GetHandle().Hide
    TabFrame:GetHandle().Hide = function(self)
        origHide(self)
        if EditedBindings then
            if Puppeteer.GetNumLoadoutChanges(Puppeteer.GetBindings(), EditedBindings) > 0 then
                Puppeteer.Info("You have unsaved changes to your bindings")
            end
        end
    end

    if PTOptions.Debug2 then
        TabFrame:Show()
    end

    local brandText = PTGuiLib.GetText(TabFrame, "|cffFF9000Puppeteer|r", 15)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", TabFrame, "TOPLEFT", 14, -19)

    local versionText = PTGuiLib.GetText(TabFrame, "v"..(Puppeteer.VERSION or ""), 10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", brandText, "RIGHT", 8, -1)

    local titleSep = PTGuiTheme.CreateDivider(TabFrame:GetHandle(), "VERTICAL", 1, C.BORDER_SUBTLE)
    titleSep:SetHeight(12)
    titleSep:SetPoint("LEFT", versionText:GetHandle(), "RIGHT", 10, 0)

    PTGuiLib.GetText(TabFrame, "Settings", 11)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", titleSep, "RIGHT", 10, 0)

    local closeButton = PTGuiLib.Get("button", TabFrame)
        :SetSize(24, 24)
        :SetButtonStyle("danger")
        :SetText("X")
        :SetPoint("TOPRIGHT", TabFrame, "TOPRIGHT", -10, -7)
        :ApplyTooltip("Close")
        :OnClick(function()
            TabFrame:Hide()
        end)

    TestModeButton = PTGuiLib.Get("button", TabFrame)
        :SetSize(110, 24)
        :SetPoint("RIGHT", closeButton, "LEFT", -8, 0)
        :ApplyTooltip({"Test Mode", "Show all unit frame groups filled with test members to adjust layout and positions"})
        :OnClick(function()
            Puppeteer.ToggleTestMode()
        end)
    UpdateTestModeUI()

    local headerDivider = PTGuiTheme.CreateDivider(TabFrame:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    headerDivider:SetPoint("TOPLEFT", TabFrame:GetHandle(), "TOPLEFT", 1, -38)
    headerDivider:SetPoint("TOPRIGHT", TabFrame:GetHandle(), "TOPRIGHT", -1, -38)

    CreateTab_Bindings()
    CreateTab_Options()
    CreateTab_Customize()
    CreateTab_About()
end

function UpdateTestModeUI()
    if not TestModeButton then
        return
    end
    if Puppeteer.IsTestMode() then
        TestModeButton:SetButtonStyle("primary"):SetText("Test Mode: ON")
    else
        TestModeButton:SetButtonStyle("default"):SetText("Test Mode")
    end
end

OverlayStack = {}
OverlayBlockInputs = {}
function AddOverlayFrame(overlayFrame)
    table.insert(OverlayStack, overlayFrame)
    local block = PTGuiLib.Get("puppeteer_input_block", TabFrame)
    block:SetScript("OnMouseDown", TabFrame:GetScript("OnMouseDown"), true)
    block:SetScript("OnMouseUp", TabFrame:GetScript("OnMouseUp"), true)
    table.insert(OverlayBlockInputs, block)
    block:SetFrameLevel(overlayFrame:GetFrameLevel() + (table.getn(OverlayStack) * 200) - 100)
    overlayFrame:SetFrameLevel(overlayFrame:GetFrameLevel() + (table.getn(OverlayStack) * 200))
    PTUtil.FixFrameLevels(overlayFrame:GetHandle())
end

function PopOverlayFrame()
    local index = table.getn(OverlayStack)
    table.remove(OverlayStack, index)
    local block = table.remove(OverlayBlockInputs, index)
    block:Dispose()
end

EditedBindings = {}
BindingsContext = {Target = "Friendly", Modifier = "None"}
function CreateTab_Bindings()
    local C = PTGuiTheme.Colors
    local container = TabFrame:CreateTab("Bindings")

    local toolbar = PTGuiLib.Get("container", container)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLBAR)
        :SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
        :SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
        :SetHeight(40)

    local selectLoadoutLabel = CreateLabel(toolbar, "Select Loadout")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", toolbar, "LEFT", 12, 0)
    local selectLoadoutDropdown = CreateDropdown(toolbar, 175)
        :SetPoint("LEFT", selectLoadoutLabel, "RIGHT", 8, 0)
        :SetDynamicOptions(function(addOption, level, args)
            for _, name in ipairs(Puppeteer.GetBindingLoadoutNames()) do
                addOption("text", name,
                    "checked", Puppeteer.GetSelectedBindingsLoadoutName() == name,
                    "func", args.func)
            end
        end, {
            func = function(self)
                local loadoutName = self.text
                if Puppeteer.LoadoutEquals(Puppeteer.GetBindings(), EditedBindings) then
                    Puppeteer.SetSelectedBindingsLoadout(loadoutName)
                else
                    local dialog
                    dialog = PTGuiLib.Get("simple_dialog", TabFrame)
                        :SetPoint("CENTER", TabFrame, "CENTER")
                        :SetTitle("Unsaved Changes")
                        :SetText("You have unsaved changes to your bindings. What would you like to do?")
                        :AddButton("Save changes & switch", function()
                            SaveBindings()
                            Puppeteer.SetSelectedBindingsLoadout(loadoutName)
                            PopOverlayFrame()
                            dialog:Dispose()
                        end)
                        :AddButton("Discard changes & switch", function()
                            Puppeteer.SetSelectedBindingsLoadout(loadoutName)
                            PopOverlayFrame()
                            dialog:Dispose()
                        end)
                        :AddButton("Carry changes over", function()
                            local editedBindings = EditedBindings
                            Puppeteer.SetSelectedBindingsLoadout(loadoutName)
                            EditedBindings = editedBindings
                            UpdateBindingsInterface()
                            UpdateUnsavedChanges()
                            PopOverlayFrame()
                            dialog:Dispose()
                        end)
                        :AddButton("Cancel", function()
                            PopOverlayFrame()
                            dialog:Dispose()
                        end)
                    AddOverlayFrame(dialog)
                    PlaySound("igMainMenuOpen")
                end
            end
        })
        :SetTextUpdater(function(self)
            self:SetText(Puppeteer.GetSelectedBindingsLoadoutName())
        end)
    LoadoutsDropdown = selectLoadoutDropdown

    local newLoadout = PTGuiLib.Get("button", toolbar)
        :SetPoint("LEFT", selectLoadoutDropdown, "RIGHT", 8, 0)
        :SetSize(68, 24)
        :SetText("New")
        :OnClick(function(self)
            if util.GetTableSize(Puppeteer.GetBindingLoadouts()) >= 20 then
                Puppeteer.Info("You cannot create any more loadouts!")
                return
            end

            if Puppeteer.LoadoutEquals(Puppeteer.GetBindings(), EditedBindings) then
                PromptNewLoadout()
            else
                local dialog
                dialog = PTGuiLib.Get("simple_dialog", TabFrame)
                    :SetPoint("CENTER", TabFrame, "CENTER")
                    :SetTitle("Unsaved Changes")
                    :SetText("You have unsaved changes to your bindings. What would you like to do?")
                    :AddButton("Save changes", function()
                        SaveBindings()
                        PopOverlayFrame()
                        dialog:Dispose()
                        PromptNewLoadout()
                    end)
                    :AddButton("Discard changes", function()
                        LoadBindings()
                        PopOverlayFrame()
                        dialog:Dispose()
                        PromptNewLoadout()
                    end)
                    :AddButton("Cancel", function()
                        PopOverlayFrame()
                        dialog:Dispose()
                    end)
                AddOverlayFrame(dialog)
                PlaySound("igMainMenuOpen")
            end
        end)

    local deleteLoadout = PTGuiLib.Get("button", toolbar)
        :SetPoint("LEFT", newLoadout, "RIGHT", 6, 0)
        :SetSize(68, 24)
        :SetText("Delete")
        :OnClick(function()
            local loadouts = Puppeteer.GetBindingLoadouts()
            local currentLoadoutName = Puppeteer.GetSelectedBindingsLoadoutName()
            local anotherLoadoutName
            for k, v in pairs(loadouts) do
                if k ~= Puppeteer.GetSelectedBindingsLoadoutName() then
                    anotherLoadoutName = k
                    break
                end
            end
            if not anotherLoadoutName then
                Puppeteer.Info("Cannot delete the only loadout")
                return
            end
            local dialog = PTGuiLib.Get("simple_dialog", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER", 0, 40)
            dialog:SetTitle("Confirm Delete")
            dialog:SetText(string.format(T("Are you sure you want to delete binding loadout '%s'?"), currentLoadoutName))
            dialog:AddButton("Yes, delete loadout", function()
                dialog:Dispose()
                PopOverlayFrame()
                Puppeteer.SetSelectedBindingsLoadout(anotherLoadoutName)
                loadouts[currentLoadoutName] = nil
            end)
            dialog:AddButton("No, keep loadout", function()
                dialog:Dispose()
                PopOverlayFrame()
            end)
            dialog:PlayOpenSound()
            AddOverlayFrame(dialog)
        end)

    PTGuiLib.Get("button", toolbar)
        :SetPoint("RIGHT", toolbar, "RIGHT", -10, 0)
        :SetSize(165, 24)
        :SetText("Add or Remove Buttons")
        :ApplyTooltip("Edit what buttons you can bind spells to")
        :OnClick(function()
            local editor = PTGuiLib.Get("puppeteer_button_editor", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER")
            AddOverlayFrame(editor)
        end)

    local filterStrip = PTGuiLib.Get("container", container)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
        :SetPoint("TOPLEFT", container, "TOPLEFT", 0, -46)
        :SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -46)
        :SetHeight(38)

    local bindingsForLabel = CreateLabel(filterStrip, "Bindings For")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", filterStrip, "LEFT", 12, 0)

    local bindingsForDropdown = CreateDropdown(filterStrip, 115)
        :SetPoint("LEFT", bindingsForLabel, "RIGHT", 8, 0)
        :SetDynamicOptions(function(addOption, level, args)
            if not EditedBindings.UseFriendlyForHostile then
                for _, option in ipairs(args.options) do
                    addOption("text", option,
                        "dropdownText", option,
                        "initFunc", args.initFunc,
                        "func", args.func)
                end
            end
        end, {
            options = {"Friendly", "Hostile"},
            initFunc = function(self, gui)
                self.checked = self.text == gui:GetText()
            end,
            func = function(self)
                SetTargetContext(self.text)
                UpdateBindingsInterface()
            end
        })
        :SetTextUpdater(function(self)
            self:SetText(EditedBindings.UseFriendlyForHostile and "All Targets" or BindingsContext.Target)
        end)
    BindingsForDropdown = bindingsForDropdown

    local universalBindingsCheckbox = CreateCheckbox(filterStrip, 36, 18)
        :SetPoint("LEFT", bindingsForDropdown, "RIGHT", 20, 0)
        :ApplyTooltip("Use the same bindings for both friendly and hostile targets")
        :OnClick(function(self)
            EditedBindings.UseFriendlyForHostile = self:GetChecked() == 1
            SetTargetContext("Friendly")
            BindingsForDropdown:SetEnabled(not EditedBindings.UseFriendlyForHostile)
            UpdateBindingsInterface()
            UpdateUnsavedChanges()
        end)
    UniversalBindingsCheckbox = universalBindingsCheckbox

    CreateLabel(filterStrip, "Universal Bindings")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", universalBindingsCheckbox, "RIGHT", 8, 0)
        :ApplyTooltip("Use the same bindings for both friendly and hostile targets")

    local keyDropdown = CreateDropdown(filterStrip, 155)
        :SetPoint("RIGHT", filterStrip, "RIGHT", -10, 0)
        :SetSimpleOptions(util.GetKeyModifiers(), function(modifier)
            return {
                text = modifier,
                initFunc = function(self, gui)
                    self.checked = self.text == gui:GetText()
                end,
                func = function(self, gui)
                    gui:SetText(self.text)
                    SetModifierContext(self.text)
                    UpdateBindingsInterface()
                end
            }
        end, "None")

    CreateLabel(filterStrip, "Key Modifier")
        :SetFontSize(11)
        :SetJustifyH("RIGHT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("RIGHT", keyDropdown, "LEFT", -8, 0)

    local interface = PTGuiLib.Get("puppeteer_spell_bind_interface", container)
        :SetPoint("TOPLEFT", container, "TOPLEFT", 0, -92)
        :SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 42)
    SpellBindInterface = interface

    local actionBar = PTGuiLib.Get("container", container)
        :SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
        :SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
        :SetHeight(36)

    UnsavedChangesText = PTGuiLib.GetText(actionBar, "", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(1.0, 0.565, 0.0)
        :SetPoint("LEFT", actionBar, "LEFT", 2, 0)

    SaveAndCloseButton = PTGuiLib.Get("button", actionBar)
        :SetPoint("RIGHT", actionBar, "RIGHT", 0, 0)
        :SetSize(118, 26)
        :SetButtonStyle("primary")
        :SetText("Save & Close")
        :OnClick(function()
            SaveBindings()
            TabFrame:Hide()
        end)

    SaveButton = PTGuiLib.Get("button", actionBar)
        :SetPoint("RIGHT", SaveAndCloseButton, "LEFT", -8, 0)
        :SetSize(118, 26)
        :SetText("Save Changes")
        :OnClick(function()
            SaveBindings()
        end)

    DiscardButton = PTGuiLib.Get("button", actionBar)
        :SetPoint("RIGHT", SaveButton, "LEFT", -8, 0)
        :SetSize(118, 26)
        :SetText("Discard Changes")
        :OnClick(function()
            LoadBindings()
        end)

    LoadBindings()
end

function PromptNewLoadout()
    local newLoadout = PTGuiLib.Get("puppeteer_new_loadout", TabFrame)
        :SetPoint("CENTER", TabFrame, "CENTER")
    AddOverlayFrame(newLoadout)
    PlaySound("igMainMenuOpen")
end

function SetTargetContext(friendlyOrHostile)
    BindingsContext.Target = friendlyOrHostile
    BindingsForDropdown:UpdateText()
end

function SetModifierContext(modifier)
    BindingsContext.Modifier = modifier
end

function SetBindingsContext(friendlyOrHostile, modifier)
    SetTargetContext(friendlyOrHostile)
    SetModifierContext(modifier)
end

function GetBindingsContext()
    local targetBindings = EditedBindings.Bindings[BindingsContext.Target]
    if not targetBindings then
        targetBindings = {}
        EditedBindings.Bindings[BindingsContext.Target] = targetBindings
    end
    local bindings = EditedBindings.Bindings[BindingsContext.Target][BindingsContext.Modifier]
    if not bindings then
        bindings = {}
        EditedBindings.Bindings[BindingsContext.Target][BindingsContext.Modifier] = bindings
    end
    return bindings
end

function UpdateBindingsInterface()
    local bindings = GetBindingsContext()
    for _, button in ipairs(PTOptions.Buttons) do
        if not bindings[button] then
            bindings[button] = {}
        end
    end
    SpellBindInterface:SetBindings(bindings)
end

function ReloadBindingLines()
    SpellBindInterface:ClearSpellLines()
    for _, button in ipairs(PTOptions.Buttons) do
        SpellBindInterface:AddSpellLine(button, PTOptions.ButtonInfo[button].Name or button)
    end
end

function LoadBindings()
    ReloadBindingLines()
    LoadoutsDropdown:UpdateText()
    EditedBindings = util.CloneTable(Puppeteer.GetBindings(), true)
    UniversalBindingsCheckbox:SetChecked(EditedBindings.UseFriendlyForHostile)
    if EditedBindings.UseFriendlyForHostile then
        SetTargetContext("Friendly")
    end
    BindingsForDropdown:SetEnabled(not EditedBindings.UseFriendlyForHostile)
    BindingsForDropdown:UpdateText()
    UpdateBindingsInterface()
    UpdateUnsavedChanges()
end

function SaveBindings()
    Puppeteer.GetBindingLoadouts()[Puppeteer.GetSelectedBindingsLoadoutName()] = Puppeteer.PruneLoadout(EditedBindings)
    LoadBindings()
end

function UpdateUnsavedChanges()
    local ok, changes = pcall(Puppeteer.GetNumLoadoutChanges, Puppeteer.GetBindings(), EditedBindings)
    if not ok then
        Puppeteer.print(changes)
        changes = "ERROR"
    end
    if changes == 0 then
        UnsavedChangesText:Hide()
        DiscardButton:SetEnabled(false)
        SaveAndCloseButton:SetEnabled(false)
        SaveButton:SetEnabled(false)
    else
        UnsavedChangesText:Show()
        UnsavedChangesText:SetText(string.format(T("You have %s unsaved changes to your bindings"), changes))
        DiscardButton:SetEnabled(true)
        SaveAndCloseButton:SetEnabled(true)
        SaveButton:SetEnabled(true)
    end
end

function CreateTab_Options()
    local container = TabFrame:CreateTab("Options")

    local tabPanel = PTGuiLib.Get("tab_panel", container)
    tabPanel:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    tabPanel:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
    container.TabPanel = tabPanel

    CreateTab_Options_Casting(tabPanel)
    CreateTab_Options_SpellsTooltip(tabPanel)
    CreateTab_Options_Other(tabPanel)
    CreateTab_Options_Advanced(tabPanel)
    CreateTab_Options_Mods(tabPanel)
end

local function countScriptLines(text)
    if not text or text == "" then
        return 0
    end
    local count = 1
    local pos = 1
    while true do
        local found = string.find(text, "\n", pos, true)
        if not found then
            break
        end
        count = count + 1
        pos = found + 1
    end
    return count
end

local function formatScriptStatus(text)
    local lines = countScriptLines(text)
    if lines == 0 then
        return T("Empty"), false
    end
    if lines == 1 then
        return string.format(T("%s Line"), 1), true
    end
    return string.format(T("%s Lines"), lines), true
end

local function localizeModVersion(verText)
    if not verText or verText == "" then
        return ""
    end
    if verText == "Old Version" then
        return T("Old Version")
    end
    if string.sub(verText, 1, 8) == "Version " then
        local rest = string.sub(verText, 9)
        if rest == "1.1 or older" then
            rest = T("1.1 or older")
        end
        return T("Version ")..rest
    end
    return verText
end

local function getClassicAPIStatus()
    local installed = (ClassicAPI ~= nil) or (CLASSIC_API_VERSION ~= nil)
    if not installed then
        return "Not Detected", {}
    end
    local caps = {}
    local capOrder = {"GUID", "Distance", "Sight", "AuraSlots", "AuraDelta", "Casts", "Timer"}
    if PTClientAPI and PTClientAPI.Capabilities then
        for _, name in ipairs(capOrder) do
            if PTClientAPI.Capabilities[name] then
                table.insert(caps, name)
            end
        end
    end
    if PTClientAPI and PTClientAPI.Enabled then
        return "Detected", caps
    end
    return "Disabled", caps
end

function CreateTab_Options_Casting(panel)
    local C = PTGuiTheme.Colors
    local container = panel:CreateTab("Casting")

    local leftCard, leftStartY = CreateSectionCard(container, "Cast Triggers & Safety")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local rightCard, rightStartY = CreateSectionCard(container, "Targeting Behavior")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 36, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    leftFactory:dropdown("Cast When (Mouse)", "What mouse button state to start casting spells at", "CastWhen", {"Mouse Up", "Mouse Down"}, function()
        for _, ui in ipairs(Puppeteer.AllUnitFrames) do
            ui:RegisterClicks()
        end
    end)
    leftFactory:dropdown("Cast When (Keys)", "What key state to start casting spells at", "CastWhenKey", {"Key Up", "Key Down"})
    leftFactory:divider()
    local resSpell = util.ResurrectionSpells[util.GetClass("player")]
    local autoResInfo = not resSpell and "This does nothing for your class" or {string.format(T("Replaces your bound spells with %s when clicking on a dead ally"), resSpell),
        "All other types of binds, such as Actions, will not be replaced"}
    local _, _, setAutoResEnabled = leftFactory:checkbox("Auto Resurrect", autoResInfo, "AutoResurrect")
    if not resSpell then
        setAutoResEnabled(false)
    end
    leftFactory:checkbox("PVP Flag Protection", {"Stops you from casting spells on PVP flagged players if you're not flagged",
        "Attempting to cast will prompt you to make an exception",
        "Only stops you from using Spell bindings"}, "PVPFlagProtection")

    local rightLayout = NewCardRowLayout(rightCard, rightStartY, 36, 14)
    local rightFactory = NewCardComponentFactory(rightCard, rightLayout)

    rightFactory:checkbox("Target While Casting", {"Target the unit while most bindings run",
        "Note that these binding types override this rule:",
        "Spell - Always targets unless using SuperWoW",
        "Action - Never targets unless specified by action",
        "Item - Always targets",
        "Multi - Never targets"}, "TargetWhileCasting")
    rightFactory:checkbox("Target After Casting", {"Target the unit after most bindings run",
        "Note that these binding types override this rule:",
        "Multi - Never targets"}, "TargetAfterCasting")
    rightFactory:subHeader("Binding Type Overrides")

    local rulesY = rightLayout:getY() - 4
    local rulesLines = {
        "Spell - Always targets unless using SuperWoW",
        "Action - Never targets unless specified by action",
        "Item - Always targets",
        "Multi - Never targets"
    }
    for _, line in ipairs(rulesLines) do
        CreateLabel(rightCard, "• "..T(line))
            :SetFontSize(10)
            :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, rulesY)
            :SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, rulesY)
        rulesY = rulesY - 22
    end
end

function CreateTab_Options_SpellsTooltip(panel)
    local container = panel:CreateTab("Spells Tooltip")

    local leftCard, leftStartY = CreateSectionCard(container, "Tooltip Content")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local rightCard, rightStartY = CreateSectionCard(container, "Casts, Power & Placement")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 34, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    local isManaUser = util.ClassPowerTypes[util.GetClass("player")] == "mana"
    local dependentRows = {}
    local manaRows = {}
    local setShowPowerAsEnabled

    local function updateSpellsTooltipState()
        local enabled = GetOption("SpellsTooltip.Enabled") and true or false
        for _, setEnabled in ipairs(dependentRows) do
            setEnabled(enabled)
        end
        for _, setEnabled in ipairs(manaRows) do
            setEnabled(enabled and isManaUser)
        end
        if setShowPowerAsEnabled then
            setShowPowerAsEnabled(enabled and (GetOption("SpellsTooltip.ShowPowerBar") and true or false))
        end
    end

    leftFactory:checkbox("Enable Spells Tooltip", {"Show the spells tooltip when hovering over unit frames"},
        "SpellsTooltip.Enabled", updateSpellsTooltipState)
    leftFactory:divider()

    local _, _, setManaPctEnabled = leftFactory:checkbox("Show % Mana Cost", {"Show the percent mana cost in the spells tooltip",
        "Does nothing for non-mana users"}, "SpellsTooltip.ShowManaPercentCost")
    local _, _, setManaNumEnabled = leftFactory:checkbox("Show # Mana Cost", {"Show the number mana cost in the spells tooltip",
        "Does nothing for non-mana users"}, "SpellsTooltip.ShowManaCost")
    table.insert(manaRows, setManaPctEnabled)
    table.insert(manaRows, setManaNumEnabled)

    local _, _, setShortKeysEnabled = leftFactory:checkbox("Shortened Keys", "Shortens keys to 1 letter", "SpellsTooltip.AbbreviatedKeys")
    local _, _, setColoredKeysEnabled = leftFactory:checkbox("Colored Keys", "Color code the keys as opposed to all being white", "SpellsTooltip.ColoredKeys")
    local _, _, setItemCountEnabled = leftFactory:checkbox("Show Item Count", {"Show the amount of your bound items", colorize(T("Warning: This causes lag!"), 1, 0.4, 0.4)},
        "SpellsTooltip.ShowItemCount")
    table.insert(dependentRows, setShortKeysEnabled)
    table.insert(dependentRows, setColoredKeysEnabled)
    table.insert(dependentRows, setItemCountEnabled)

    local rightLayout = NewCardRowLayout(rightCard, rightStartY, 34, 14)
    local rightFactory = NewCardComponentFactory(rightCard, rightLayout)

    local _, _, setHideCastsEnabled = rightFactory:slider("Hide Casts Above", "Hide cast count if above this threshold", "SpellsTooltip.HideCastsAbove", 0, 50)
    local _, _, setCritCastsEnabled = rightFactory:slider("Critical Casts Level", "Show yellow text at this threshold", "SpellsTooltip.CriticalCastsLevel", 0, 50)
    rightFactory:divider()
    local _, _, setPowerBarEnabled = rightFactory:checkbox("Show Power Bar", "Show a power bar in the spells tooltip", "SpellsTooltip.ShowPowerBar", function()
        if Puppeteer.SpellsTooltipPowerBar then
            if PTOptions.SpellsTooltip.ShowPowerBar then
                Puppeteer.SpellsTooltipPowerBar:Show()
            else
                Puppeteer.SpellsTooltipPowerBar:Hide()
            end
        end
        updateSpellsTooltipState()
    end)
    local _, _, setPowerAsEnabled = rightFactory:dropdown("Show Power As", "What type of information to show for power amounts", "SpellsTooltip.ShowPowerAs",
        {"Power", "Power/Max Power", "Power %"})
    setShowPowerAsEnabled = setPowerAsEnabled
    rightFactory:divider()
    local _, _, setAttachEnabled = rightFactory:dropdown("Attach To", "What the tooltip should be attached to", "SpellsTooltip.AttachTo",
        {"Button", "Frame", "Group", "Screen"})
    local _, _, setAnchorEnabled = rightFactory:dropdown("Anchor", "Where the tooltip should be anchored", "SpellsTooltip.Anchor",
        {"Top Left", "Top Right", "Bottom Left", "Bottom Right"})

    table.insert(dependentRows, setHideCastsEnabled)
    table.insert(dependentRows, setCritCastsEnabled)
    table.insert(dependentRows, setPowerBarEnabled)
    table.insert(dependentRows, setAttachEnabled)
    table.insert(dependentRows, setAnchorEnabled)

    updateSpellsTooltipState()
end

function CreateTab_Options_Other(panel)
    local container = panel:CreateTab("Other")

    local leftCard, leftStartY = CreateSectionCard(container, "Target & Frame Visibility")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local rightCard, rightStartY = CreateSectionCard(container, "Interaction & Helpers")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 32, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    local setFriendlyTargetEnabled, setHostileTargetEnabled
    local function updateTargetFilterState()
        local active = not GetOption("AlwaysShowTargetFrame")
        if setFriendlyTargetEnabled then
            setFriendlyTargetEnabled(active)
        end
        if setHostileTargetEnabled then
            setHostileTargetEnabled(active)
        end
    end

    leftFactory:checkbox("Always Show Target", "Always show the target frame, regardless of whether you have a target or not",
        "AlwaysShowTargetFrame", function()
            updateTargetFilterState()
            Puppeteer.CheckTarget()
        end)
    leftFactory:subHeader("Show Targets:")
    local _, _, setFriendly = leftFactory:checkbox("Friendly", {"Show the Target frame when targeting friendlies", "No effect if Always Show Target is checked"},
        "ShowTargets.Friendly", function() Puppeteer.CheckTarget() end)
    local _, _, setHostile = leftFactory:checkbox("Hostile", {"Show the Target frame when targeting hostiles", "No effect if Always Show Target is checked"},
        "ShowTargets.Hostile", function() Puppeteer.CheckTarget() end)
    setFriendlyTargetEnabled = setFriendly
    setHostileTargetEnabled = setHostile
    updateTargetFilterState()

    leftFactory:subHeader("Hide Party Frames:")
    leftFactory:checkbox("In Party", {"Hide default party frames while in party", "This may cause issues with other addons"},
        "DisablePartyFrames.InParty", function() Puppeteer.CheckPartyFramesEnabled() end)
    leftFactory:checkbox("In Raid", {"Hide default party frames while in raid", "This may cause issues with other addons"},
        "DisablePartyFrames.InRaid", function() Puppeteer.CheckPartyFramesEnabled() end)
    leftFactory:divider()
    leftFactory:checkbox("Hide While Solo", "If enabled, all Puppeteer frames will be hidden when not in a party or raid",
        "HideWhileSolo", function() Puppeteer.CheckGroup() end)

    local rightLayout = NewCardRowLayout(rightCard, rightStartY, 32, 14)
    local rightFactory = NewCardComponentFactory(rightCard, rightLayout)

    rightFactory:checkbox("Drag All Frames", {"If enabled, all frames will be moved when dragging",
        "Use the inverse key to move a single frame; Opposite effect if disabled"}, "FrameDrag.MoveAll")
    rightFactory:dropdown("Inverse Key", {"This key will be used to do the opposite of the default drag operation"},
        "FrameDrag.AltMoveKey", {"Shift", "Control", "Alt"}, nil, 120)
    rightFactory:divider()
    rightFactory:checkbox("Show Heal Predictions", {"See predictions on incoming healing", "Enhanced by available ClassicAPI or SuperWoW capabilities"},
        "UseHealPredictions", function() Puppeteer.UpdateAllIncomingHealing() end)
    rightFactory:checkbox("Out of Range Arrow", {"See an arrow when hovering over an out of range player"},
        "OutOfRangeArrow", function() Puppeteer.SetOutOfRangeArrowEnabled(PTOptions.OutOfRangeArrow) end)
    rightFactory:checkbox("(TWoW) LFT Auto Role", {"Automatically assign roles when joining LFT groups",
        "This functionality was tested for 1.18.0 and may break in future updates"}, "LFTAutoRole",
        function() Puppeteer.SetLFTAutoRoleEnabled(PTOptions.LFTAutoRole) end)
    rightFactory:divider()
    rightFactory:checkbox("Show Minimap Button", "Show a draggable Puppeteer button around the minimap",
        "MinimapButton.Enabled", function()
            if PTMinimapButton then
                PTMinimapButton.UpdateVisibility()
            end
        end)
    local showLoadMsgCB = rightFactory:checkbox("Show Load Message", "Print a welcome message in chat when Puppeteer loads",
        "Global.ShowLoadMessage")

    container:HookScript("OnShow", function()
        showLoadMsgCB:SetChecked(GetOption("Global.ShowLoadMessage"))
    end)
end

function CreateTab_Options_Advanced(panel)
    local C = PTGuiTheme.Colors
    local container = panel:CreateTab("Advanced")

    local leftCard, leftStartY = CreateSectionCard(container, "Experiments",
        "Features which are not complete and/or need more testing. Use at your own risk.")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 36, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    local hasGuid = util.HasGUIDUnits() and true or false
    local hasCasts = (util.IsSuperWowPresent() or (PTClientAPI and PTClientAPI.Capabilities and PTClientAPI.Capabilities.Casts)) and true or false

    leftFactory:checkbox("(TWoW) Auto Role", {"If enabled, the Role Action menu shows auto role detection options", "Enabled Account-Wide"},
        "Global.Experiments.AutoRole",
        Puppeteer.InitRoleDropdown)
    local _, _, setEnemyFramesEnabled = leftFactory:checkbox("Enemy Frames",
        {"If enabled, you will see an additional frame group with in-combat enemies", "Requires GUID support from ClassicAPI or SuperWoW",
        "Enabled Per-Character"},
        "Experiments.Enemy",
        function()
            if util.HasGUIDUnits() then Puppeteer.SetEnemyTrackingEnabled(PuppeteerSettings.IsExperimentEnabled("Enemy")) end
        end)
    if not hasGuid then
        setEnemyFramesEnabled(false)
    end
    local _, _, setCastIconsEnabled = leftFactory:checkbox("Cast Icons", {"If enabled, you will see incoming casts over unit frames",
        "This feature is highly subject to changes", "Requires reliable cast and target data from ClassicAPI or SuperWoW", "Enabled Per-Character"},
        "Experiments.CastIcons",
        function()
            if PTHealPredict then
                PTHealPredict.RemoveAllCastIcons()
            end
        end)
    if not hasCasts then
        setCastIconsEnabled(false)
    end

    -- Client capability readout at bottom of Experiments card
    local envDiv = PTGuiTheme.CreateDivider(leftCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    envDiv:SetPoint("BOTTOMLEFT", leftCard:GetHandle(), "BOTTOMLEFT", 14, 78)
    envDiv:SetPoint("BOTTOMRIGHT", leftCard:GetHandle(), "BOTTOMRIGHT", -14, 78)

    CreateLabel(leftCard, "Environment Support")
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        :SetJustifyH("LEFT")
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", 14, 56)

    local function addSupportRow(yBottom, labelText, supported)
        CreateLabel(leftCard, labelText)
            :SetFontSize(10)
            :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            :SetJustifyH("LEFT")
            :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", 14, yBottom)
        local statusColor = supported and C.STATUS_OK or C.TEXT_DISABLED
        CreateLabel(leftCard, supported and "Available" or "Unavailable")
            :SetFontSize(10)
            :SetFontFlags("OUTLINE")
            :SetTextColor(statusColor[1], statusColor[2], statusColor[3])
            :SetJustifyH("RIGHT")
            :SetPoint("BOTTOMRIGHT", leftCard, "BOTTOMRIGHT", -14, yBottom)
    end
    addSupportRow(34, "GUID Units (Enemy / Focus)", hasGuid)
    addSupportRow(14, "Cast & Target Events (Cast Icons)", hasCasts)

    local rightCard, rightStartY = CreateSectionCard(container, "Load & Postload Scripts")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local rightHandle = rightCard:GetHandle()

    local loadScriptInfo = CreateLabel(rightCard, "The Load Script runs after profiles are initialized, but before UIs are created, "..
            "making it good for editing profile attributes. GetProfile and CreateProfile are defined locals.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, rightStartY)
        :SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, rightStartY)

    local loadScriptStatus
    local function updateLoadScriptStatus()
        local text, hasScript = formatScriptStatus(PTOptions.Scripts and PTOptions.Scripts.OnLoad)
        loadScriptStatus:SetText(text)
        local col = hasScript and C.ACCENT or C.TEXT_MUTED
        loadScriptStatus:SetTextColor(col[1], col[2], col[3])
    end

    local loadScriptButton = PTGuiLib.Get("button", rightCard)
        :SetPoint("TOPLEFT", loadScriptInfo, "BOTTOMLEFT", 0, -10)
        :SetSize(160, 24)
        :SetText("Edit Load Script")
        :OnClick(function()
            PTOptions.Scripts = PTOptions.Scripts or {}
            local editor
            editor = PTGuiLib.Get("puppeteer_load_script_editor", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER")
                :SetTitle("Edit Load Script")
            editor:GetEditbox():SetText(PTOptions.Scripts.OnLoad or "")
            editor:SetCallback(function(save, data)
                if save then
                    PTOptions.Scripts = PTOptions.Scripts or {}
                    PTOptions.Scripts.OnLoad = data
                    updateLoadScriptStatus()
                end
                editor:Dispose()
                PopOverlayFrame()
            end)
            editor:GetEditbox():SetFocus()
            AddOverlayFrame(editor)
        end)

    loadScriptStatus = CreateLabel(rightCard, "")
        :SetFontSize(10)
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", loadScriptButton, "RIGHT", 10, 0)
    LoadScriptStatusLabel = loadScriptStatus
    updateLoadScriptStatus()

    local div1 = PTGuiTheme.CreateDivider(rightHandle, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    div1:SetPoint("TOPLEFT", loadScriptButton:GetHandle(), "BOTTOMLEFT", 0, -14)
    div1:SetWidth(335)

    local postLoadScriptInfo = CreateLabel(rightCard, "The Postload Script runs after everything is initialized. "..
            "GetProfile and CreateProfile are defined locals.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", div1, "BOTTOMLEFT", 0, -14)
        :SetPoint("TOPRIGHT", div1, "BOTTOMRIGHT", 0, -14)

    local postLoadScriptStatus
    local function updatePostLoadScriptStatus()
        local text, hasScript = formatScriptStatus(PTOptions.Scripts and PTOptions.Scripts.OnPostLoad)
        postLoadScriptStatus:SetText(text)
        local col = hasScript and C.ACCENT or C.TEXT_MUTED
        postLoadScriptStatus:SetTextColor(col[1], col[2], col[3])
    end

    local postLoadScriptButton = PTGuiLib.Get("button", rightCard)
        :SetPoint("TOPLEFT", postLoadScriptInfo, "BOTTOMLEFT", 0, -10)
        :SetSize(160, 24)
        :SetText("Edit Postload Script")
        :OnClick(function()
            PTOptions.Scripts = PTOptions.Scripts or {}
            local editor
            editor = PTGuiLib.Get("puppeteer_load_script_editor", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER")
                :SetTitle("Edit Postload Script")
            editor:GetEditbox():SetText(PTOptions.Scripts.OnPostLoad or "")
            editor:SetCallback(function(save, data)
                if save then
                    PTOptions.Scripts = PTOptions.Scripts or {}
                    PTOptions.Scripts.OnPostLoad = data
                    updatePostLoadScriptStatus()
                end
                editor:Dispose()
                PopOverlayFrame()
            end)
            editor:GetEditbox():SetFocus()
            AddOverlayFrame(editor)
        end)

    postLoadScriptStatus = CreateLabel(rightCard, "")
        :SetFontSize(10)
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", postLoadScriptButton, "RIGHT", 10, 0)
    PostLoadScriptStatusLabel = postLoadScriptStatus
    updatePostLoadScriptStatus()

    local div2 = PTGuiTheme.CreateDivider(rightHandle, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    div2:SetPoint("TOPLEFT", postLoadScriptButton:GetHandle(), "BOTTOMLEFT", 0, -14)
    div2:SetWidth(335)

    local reloadInfo = CreateLabel(rightCard, "A reload or relog is required for any script changes to take effect.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", div2, "BOTTOMLEFT", 0, -14)
        :SetPoint("TOPRIGHT", div2, "BOTTOMRIGHT", 0, -14)

    PTGuiLib.Get("button", rightCard)
        :SetPoint("TOPLEFT", reloadInfo, "BOTTOMLEFT", 0, -10)
        :SetSize(130, 26)
        :SetButtonStyle("primary")
        :SetText("Reload UI")
        :OnClick(function()
            ReloadUI()
        end)
end

function CreateTab_Options_Mods(panel)
    local C = PTGuiTheme.Colors
    local container, scrollFrame = panel:CreateTab("Mods", true)

    local modColors = {
        ["SuperWoW"] = {1, 0.45, 0.45},
        ["ClassicAPI"] = {0.42, 0.78, 1.0},
        ["UnitXP SP3"] = {0.55, 0.62, 1.0},
        ["Nampower"] = {0.4, 1, 0.55}
    }

    local function formatModStatus(modName)
        local state = util.GetModVersionState(modName)
        local ver = localizeModVersion(util.GetModVersionText(modName))
        if state == "Detected" then
            return colorize(T("Mod Detected"), C.STATUS_OK).." - "..ver, state
        elseif state == "Outdated" then
            return colorize(T("Mod Detected (Out of Date)"), C.STATUS_WARN).." - "..ver, state
        end
        return colorize(T("Mod Not Detected"), C.STATUS_ERR), state
    end

    local classicState, classicCaps = getClassicAPIStatus()

    -- Top summary bar showing detection status for all 4 client mods at a glance
    local summaryBar = PTGuiLib.Get("container", container)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLBAR)
        :SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
        :SetPoint("TOPRIGHT", container, "TOPRIGHT", -4, 0)
        :SetHeight(36)

    local summaryItems = {
        {name = "SuperWoW", state = util.GetModVersionState("SuperWoW")},
        {name = "ClassicAPI", state = classicState},
        {name = "UnitXP SP3", state = util.GetModVersionState("UnitXP SP3")},
        {name = "Nampower", state = util.GetModVersionState("Nampower")}
    }
    local colWidth = 174
    for idx, item in ipairs(summaryItems) do
        local xOff = 12 + (idx - 1) * colWidth
        local dot = summaryBar:GetHandle():CreateTexture(nil, "OVERLAY")
        dot:SetTexture(PTGuiTheme.WHITE8X8)
        dot:SetWidth(6)
        dot:SetHeight(6)
        dot:SetPoint("LEFT", summaryBar:GetHandle(), "LEFT", xOff, 0)
        local dotColor = C.TEXT_DISABLED
        local textColor = C.TEXT_MUTED
        if item.state == "Detected" then
            dotColor = C.STATUS_OK
            textColor = C.TEXT_PRIMARY
        elseif item.state == "Outdated" or item.state == "Disabled" then
            dotColor = C.STATUS_WARN
            textColor = C.TEXT_LABEL
        end
        dot:SetVertexColor(dotColor[1], dotColor[2], dotColor[3], 1)

        CreateLabel(summaryBar, item.name)
            :SetFontSize(11)
            :SetFontFlags("OUTLINE")
            :SetTextColor(textColor[1], textColor[2], textColor[3])
            :SetJustifyH("LEFT")
            :SetPoint("LEFT", dot, "RIGHT", 7, 0)
    end

    CreateLabel(container, "Some client mods enhance your experience with Puppeteer by enabling additional functionality.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", container, "TOPLEFT", 2, -44)
        :SetPoint("TOPRIGHT", container, "TOPRIGHT", -6, -44)

    local function createModCard(yTop, height, modName, statusText, infoText, url, linkBottomY)
        local card = PTGuiLib.Get("container", container)
            :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
            :SetPoint("TOPLEFT", container, "TOPLEFT", 0, yTop)
            :SetPoint("TOPRIGHT", container, "TOPRIGHT", -4, yTop)
            :SetHeight(height)

        CreateLabel(card, colorize(modName, modColors[modName]))
            :SetFontSize(14)
            :SetFontFlags("OUTLINE")
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", card, "TOPLEFT", 12, -10)

        CreateLabel(card, statusText)
            :SetFontSize(11)
            :SetFontFlags("OUTLINE")
            :SetJustifyH("RIGHT")
            :SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -12)

        local divider = PTGuiTheme.CreateDivider(card:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
        divider:SetPoint("TOPLEFT", card:GetHandle(), "TOPLEFT", 10, -34)
        divider:SetPoint("TOPRIGHT", card:GetHandle(), "TOPRIGHT", -10, -34)

        CreateLabel(card, infoText)
            :SetFontSize(11)
            :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", card, "TOPLEFT", 12, -44)
            :SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -44)

        if url then
            local linkLabel = CreateLabel(card, "Link:")
                :SetFontSize(11)
                :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
                :SetJustifyH("LEFT")
                :SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, linkBottomY + 4)

            CreateLinkEditbox(card, url)
                :SetPoint("LEFT", linkLabel, "RIGHT", 8, 0)
                :SetSize(420, 22)
        end

        return card
    end

    local yCursor = -68

    -- SuperWoW
    local superStatus = formatModStatus("SuperWoW")
    local superCardHeight = 294
    local superCard = createModCard(yCursor, superCardHeight, "SuperWoW", superStatus,
        "SuperWoW provides the following enhancements:\n\n"..
        "• Enables tracking of many class buff and debuff timers\n"..
        "• Enhances spell casting by directly casting on targets rather than split-second target switching tricks\n"..
        "• Allows you to see accurate distance to other friendly players and NPCs\n"..
        "• Mousing over unit frames properly sets your mouseover target\n"..
        "• Shows incoming healing from players that do not have HealComm and predicts more accurate numbers\n"..
        "• Add players/mobs to a separate Focus frame (By using the Focus action bind)",
        "https://github.com/balakethelock/SuperWoW", 48)

    local toggleDivider = PTGuiTheme.CreateDivider(superCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    toggleDivider:SetPoint("BOTTOMLEFT", superCard:GetHandle(), "BOTTOMLEFT", 10, 40)
    toggleDivider:SetPoint("BOTTOMRIGHT", superCard:GetHandle(), "BOTTOMRIGHT", -10, 40)

    local mouseoverTooltip = {"Requires ClassicAPI or SuperWoW",
        "If enabled, hovering over frames will set your mouseover target"}
    local hasGuidForMouseover = util.HasGUIDUnits() and true or false
    local moLabelColor = hasGuidForMouseover and C.TEXT_LABEL or C.TEXT_DISABLED
    local setMouseoverLabel = CreateLabel(superCard, "Set Mouseover")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(moLabelColor[1], moLabelColor[2], moLabelColor[3])
        :SetPoint("BOTTOMLEFT", superCard, "BOTTOMLEFT", 12, 14)
        :ApplyTooltip(mouseoverTooltip)
    local setMouseoverCheckbox = CreateCheckbox(superCard, 36, 18)
        :SetPoint("LEFT", setMouseoverLabel, "RIGHT", 10, 0)
        :ApplyTooltip(mouseoverTooltip)
        :SetScript("OnClick", function(self)
            SetOption("SetMouseover", self:GetChecked() == 1)
            for _, frames in pairs(Puppeteer.PTUnitFrames) do
                for _, ui in ipairs(frames) do
                    if ui.button and ui.button.SetAttribute then ui.button:SetAttribute("unit", nil) end
                end
            end
            if not PTOptions.SetMouseover and util.IsSuperWowPresent() then SetMouseoverUnit(nil) end
        end)
    setMouseoverCheckbox:SetChecked(GetOption("SetMouseover"))
    if not hasGuidForMouseover then
        setMouseoverCheckbox:Disable()
    end

    yCursor = yCursor - superCardHeight - 10

    -- ClassicAPI (dedicated card)
    local classicStatusText
    if classicState == "Detected" then
        classicStatusText = colorize(T("Mod Detected"), C.STATUS_OK)
    elseif classicState == "Disabled" then
        classicStatusText = colorize(T("Disabled"), C.STATUS_WARN)
    else
        classicStatusText = colorize(T("Mod Not Detected"), C.STATUS_ERR)
    end
    local capSummary = table.getn(classicCaps) > 0 and table.concat(classicCaps, ", ") or T("None")
    local classicCardHeight = 138
    local classicCard = createModCard(yCursor, classicCardHeight, "ClassicAPI", classicStatusText,
        T("Use available ClassicAPI capabilities").."\n\n"..
        T("Active Capabilities: ")..capSummary,
        nil, 12)

    local classicDiv = PTGuiTheme.CreateDivider(classicCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    classicDiv:SetPoint("BOTTOMLEFT", classicCard:GetHandle(), "BOTTOMLEFT", 10, 40)
    classicDiv:SetPoint("BOTTOMRIGHT", classicCard:GetHandle(), "BOTTOMRIGHT", -10, 40)

    local classicTooltip = {"Use available ClassicAPI capabilities", "Changes take effect after /reload"}
    local classicLabel = CreateLabel(classicCard, "Enable ClassicAPI")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("BOTTOMLEFT", classicCard, "BOTTOMLEFT", 12, 14)
        :ApplyTooltip(classicTooltip)
    local classicCheckbox = CreateCheckbox(classicCard, 36, 18)
        :SetPoint("LEFT", classicLabel, "RIGHT", 10, 0)
        :ApplyTooltip(classicTooltip)
        :SetScript("OnClick", function(self)
            SetOption("UseClassicAPI", self:GetChecked() == 1)
        end)
    classicCheckbox:SetChecked(GetOption("UseClassicAPI"))

    CreateLabel(classicCard, "Changes take effect after /reload")
        :SetFontSize(10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("RIGHT")
        :SetPoint("BOTTOMRIGHT", classicCard, "BOTTOMRIGHT", -12, 15)

    yCursor = yCursor - classicCardHeight - 10

    -- UnitXP SP3
    local unitXPStatus = formatModStatus("UnitXP SP3")
    local unitXPHeight = 158
    createModCard(yCursor, unitXPHeight, "UnitXP SP3", unitXPStatus,
        "UnitXP SP3 provides the following enhancements:\n\n"..
        "• Displays when units are out of line-of-sight\n"..
        "• Allows you to see more accurate distance than SuperWoW and also see distance to enemies",
        "https://codeberg.org/konaka/UnitXP_SP3/wiki", 12)

    yCursor = yCursor - unitXPHeight - 10

    -- Nampower
    local nampowerStatus = formatModStatus("Nampower")
    local nampowerHeight = 176
    createModCard(yCursor, nampowerHeight, "Nampower", nampowerStatus,
        "Nampower v3.0+ is required by Puppeteer and provides:\n\n"..
        "• Client Spell.dbc lookup for automatic localized spell and aura resolution\n"..
        "• Spell cast queuing like in modern versions of WoW, drastically increasing casting efficiency\n"..
        "• Tracking of additional buff/debuff timers and spell resource costs",
        "https://gitea.com/avitasia/nampower", 12)

    local totalHeight = math.abs(yCursor) + nampowerHeight + 12
    scrollFrame:SetContentHeight(totalHeight)
    scrollFrame:HookScript("OnShow", function(self)
        classicCheckbox:SetChecked(GetOption("UseClassicAPI"))
        self:FixNextUpdate()
    end)
end

local preferredFrameOrder = {"Party", "Pets", "Raid", "Raid Pets", "Target", "Raid Mark", "Focus", "Enemy"}

function PromptResetAllPositions()
    local dialog
    dialog = PTGuiLib.Get("simple_dialog", TabFrame)
        :SetPoint("CENTER", TabFrame, "CENTER")
        :SetTitle("Reset All Positions")
        :SetText("Reset all Puppeteer frame groups back to the center of the screen?")
        :AddButton("Yes, reset positions", function()
            PopOverlayFrame()
            dialog:Dispose()
            Puppeteer.ResetAllFramePositions()
            Puppeteer.Info("Reset all frame positions.")
        end)
        :AddButton("Cancel", function()
            PopOverlayFrame()
            dialog:Dispose()
        end)
    dialog:PlayOpenSound()
    AddOverlayFrame(dialog)
end

local function formatOverrideOptionDisplay(value)
    if type(value) == "boolean" then
        return value and T("Enabled") or T("Disabled")
    end
    if value == nil then
        return T("Use Style Default")
    end
    return PTLocale.TranslateText(tostring(value))
end

local function formatSliderDefaultText(value, unitKey)
    if value == nil then
        return T("Default")
    end
    local numStr = tostring(value)
    if unitKey == "%" then
        return string.format(T("Default: %s%%"), numStr)
    elseif unitKey == "yd" then
        return string.format(T("Default: %s %s"), numStr, PTLocale.TK("Distance.Yd", "yd"))
    elseif unitKey == "px" then
        return string.format(T("Default: %s px"), numStr)
    end
    return string.format(T("Default: %s"), numStr)
end

local function getGroupsUsingStyle(styleName)
    local groups = {}
    for _, name in ipairs(preferredFrameOrder) do
        if Puppeteer.UnitFrameGroups[name] and PuppeteerSettings.GetSelectedProfileName(name) == styleName then
            table.insert(groups, PTLocale.TK("FrameGroup."..name, name))
        end
    end
    for name in pairs(Puppeteer.UnitFrameGroups) do
        if not util.ArrayContains(preferredFrameOrder, name) and PuppeteerSettings.GetSelectedProfileName(name) == styleName then
            table.insert(groups, PTLocale.TK("FrameGroup."..name, name))
        end
    end
    return groups
end

function CreateTab_Customize()
    local C = PTGuiTheme.Colors
    local container = TabFrame:CreateTab("Customize")

    -- Left Column: Frame Group Settings (258px)
    local leftCard, leftStartY = CreateSectionCard(container, "Frame Group Settings")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(258)

    local leftPad = 12
    local fullWidth = 234
    local yPos = leftStartY

    local frameTooltip = "The frame to edit the attributes of"
    CreateLabel(leftCard, "Configure Frame")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", leftPad, yPos)
        :ApplyTooltip(frameTooltip)
    local frameDropdown = CreateDropdown(leftCard, fullWidth)
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", leftPad, yPos - 16)
        :ApplyTooltip(frameTooltip)
        :SetDynamicOptions(function(addOption, level, args)
            for _, name in ipairs(preferredFrameOrder) do
                if Puppeteer.UnitFrameGroups[name] then
                    addOption("text", name,
                        "dropdownText", name,
                        "initFunc", args.initFunc,
                        "func", args.func)
                end
            end
            for name in pairs(Puppeteer.UnitFrameGroups) do
                if not util.ArrayContains(preferredFrameOrder, name) then
                    addOption("text", name,
                        "dropdownText", name,
                        "initFunc", args.initFunc,
                        "func", args.func)
                end
            end
        end, {
            initFunc = function(self, gui)
                self.checked = self.text == gui:GetText()
            end,
            func = function(self, gui)
                StyleDropdown:UpdateText()
                AnchorDropdown:UpdateText()
                UpdateFrameOptions()
                local activeStyle = PuppeteerSettings.GetSelectedProfileName(gui:GetText())
                if activeStyle and StyleOverrideDropdown then
                    SetSelectedStyleOverride(activeStyle)
                end
            end
        })
        :SetText("Party")
    FrameDropdown = frameDropdown

    yPos = yPos - 48

    local GetSelectedProfileName = PuppeteerSettings.GetSelectedProfileName
    local styleTooltip = "The style of the frame"
    CreateLabel(leftCard, "Choose Style")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", leftPad, yPos)
        :ApplyTooltip(styleTooltip)
    local styleDropdown = CreateDropdown(leftCard, fullWidth)
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", leftPad, yPos - 16)
        :ApplyTooltip(styleTooltip)
        :SetDynamicOptions(function(addOption, level, args)
            local profiles = PTProfileManager.GetProfileNames()
            for _, profile in ipairs(profiles) do
                addOption("text", profile,
                    "checked", GetSelectedProfileName(frameDropdown:GetText()) == profile,
                    "func", args.func)
            end
        end, {
            func = function(self, gui)
                local selectedFrame = frameDropdown:GetText()
                PTOptions.ChosenProfiles[selectedFrame] = self.text

                if selectedFrame == "Focus" and not util.HasGUIDUnits() then
                    gui:UpdateText()
                    if StyleOverrideDropdown then
                        SetSelectedStyleOverride(self.text)
                    end
                    return
                end

                local group = Puppeteer.UnitFrameGroups[selectedFrame]
                if group then
                    group.profile = GetSelectedProfile(selectedFrame)
                    local oldUIs = group.uis
                    group.uis = {}
                    group:ResetFrameLevel()
                    for unit, ui in pairs(oldUIs) do
                        ui:GetRootContainer():SetParent(nil)
                        ui:GetRootContainer():Hide()
                        local newUI = PTUnitFrame:New(unit, ui.isCustomUnit)
                        util.RemoveElement(Puppeteer.AllUnitFrames, ui)
                        table.insert(Puppeteer.AllUnitFrames, newUI)
                        local unitUIs = Puppeteer.GetUnitFrames(unit)
                        util.RemoveElement(unitUIs, ui)
                        table.insert(unitUIs, newUI)
                        group:AddUI(newUI, true)
                        if ui.guidUnit then
                            newUI.guidUnit = ui.guidUnit
                        elseif unit ~= "target" then
                            newUI:Hide()
                        end
                    end
                    Puppeteer.CheckGroup()
                    group:UpdateUIPositions()
                    group:ApplyProfile()
                end

                gui:UpdateText()
                if StyleOverrideDropdown then
                    SetSelectedStyleOverride(self.text)
                end
            end
        })
        :SetTextUpdater(function(self)
            self:SetText(GetSelectedProfileName(frameDropdown:GetText()))
        end)
    StyleDropdown = styleDropdown

    yPos = yPos - 48

    local anchors = {"TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT"}
    local readableAnchorMap = {
        TOPLEFT = "Top Left",
        TOP = "Top",
        TOPRIGHT = "Top Right",
        LEFT = "Left",
        CENTER = "Center",
        RIGHT = "Right",
        BOTTOMLEFT = "Bottom Left",
        BOTTOM = "Bottom",
        BOTTOMRIGHT = "Bottom Right"
    }
    local anchorTooltip = {
        "The point the frame is anchored to, affecting the direction it expands/retracts",
        "Top Left: Expands right and down",
        "Top: Expands equally left & right and down",
        "Top Right: Expands left and down",
        "Left: Expands right and equally up & down",
        "Center: Expands equally in all directions",
        "Right: Expands left and equally up & down",
        "Bottom Left: Expands right and up",
        "Bottom: Expands equally left & right and up",
        "Bottom Right: Expands left and up"
    }
    CreateLabel(leftCard, "Anchor")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", leftPad, yPos)
        :ApplyTooltip(anchorTooltip)
    local anchorDropdown = CreateDropdown(leftCard, fullWidth)
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", leftPad, yPos - 16)
        :ApplyTooltip(anchorTooltip)
        :SetSimpleOptions(anchors, function(option)
            return {
                initFunc = function(self)
                    self.checked = PuppeteerSettings.GetFramePosition(frameDropdown:GetText()) == option
                end,
                func = function(self, gui)
                    local group = Puppeteer.UnitFrameGroups[frameDropdown:GetText()]
                    if group then
                        util.ConvertAnchor(group:GetContainer(), option)
                        PuppeteerSettings.SaveFramePositions()
                    end
                    gui:UpdateText()
                end,
                text = readableAnchorMap[option]
            }
        end)
        :SetTextUpdater(function(self)
            self:SetText(readableAnchorMap[PuppeteerSettings.GetFramePosition(frameDropdown:GetText())])
        end)
    AnchorDropdown = anchorDropdown

    local leftDiv = PTGuiTheme.CreateDivider(leftCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    leftDiv:SetPoint("TOPLEFT", leftCard:GetHandle(), "TOPLEFT", leftPad, yPos - 50)
    leftDiv:SetPoint("TOPRIGHT", leftCard:GetHandle(), "TOPRIGHT", -leftPad, yPos - 50)

    local toggleLayout = NewCardRowLayout(leftCard, yPos - 58, 32, leftPad)

    local function addFrameToggle(labelText, tooltip, onClick)
        local cy = toggleLayout:nextCenterY()
        CreateLabel(leftCard, labelText)
            :SetFontSize(11)
            :SetJustifyH("LEFT")
            :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
            :SetPoint("LEFT", leftCard, "TOPLEFT", leftPad, cy)
            :ApplyTooltip(tooltip)
        local cb = CreateCheckbox(leftCard, 36, 18)
            :SetPoint("RIGHT", leftCard, "TOPRIGHT", -leftPad, cy)
            :ApplyTooltip(tooltip)
            :OnClick(onClick)
        return cb
    end

    LockFrameCheckbox = addFrameToggle("Lock Frame", {"If checked, this frame will not be movable",
        "Note: This setting is also accessible by right-clicking the group title bar"}, function(self)
        local frameName = frameDropdown:GetText()
        PuppeteerSettings.SetFrameLocked(frameName, self:GetChecked() == 1)
    end)

    HideTitleCheckbox = addFrameToggle("Hide Title", {"If checked, the title of this frame will be hidden",
        colorize(T("Note: When you want to move the frame, you need to enable the title!"), 1, 0.4, 0.4)}, function(self)
        local frameName = frameDropdown:GetText()
        PuppeteerSettings.SetTitleHidden(frameName, self:GetChecked() == 1)
    end)

    HideFrameCheckbox = addFrameToggle("Hide Frame", "If checked, this frame will not be visible", function(self)
        local frameName = frameDropdown:GetText()
        PuppeteerSettings.SetFrameHidden(frameName, self:GetChecked() == 1)
        Puppeteer.CheckGroup()
    end)

    -- Position actions & live-preview footer
    local footerDiv = PTGuiTheme.CreateDivider(leftCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    footerDiv:SetPoint("BOTTOMLEFT", leftCard:GetHandle(), "BOTTOMLEFT", leftPad, 114)
    footerDiv:SetPoint("BOTTOMRIGHT", leftCard:GetHandle(), "BOTTOMRIGHT", -leftPad, 114)

    PTGuiLib.GetText(leftCard, "Changes apply live. Enable Test Mode to preview.", 10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetWidth(fullWidth)
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", leftPad, 80)

    PTGuiLib.Get("button", leftCard)
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", leftPad, 44)
        :SetSize(fullWidth, 24)
        :SetText("Reset Frame Position")
        :ApplyTooltip("Move the currently selected frame group back to the center of the screen")
        :OnClick(function()
            local frameName = frameDropdown:GetText()
            if Puppeteer.ResetFramePosition(frameName) then
                Puppeteer.Info(string.format(T("Reset position for %s."), PTLocale.TK("FrameGroup."..frameName, frameName)))
            end
        end)

    PTGuiLib.Get("button", leftCard)
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", leftPad, 12)
        :SetSize(fullWidth, 24)
        :SetText("Reset All Positions")
        :ApplyTooltip("Reset all frame groups back to the center of the screen")
        :OnClick(PromptResetAllPositions)

    UpdateFrameOptions()

    -- Right Column: Style Overrides (468px)
    local rightCard = PTGuiLib.Get("container", container)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
        :SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
        :SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local explainerTooltip = {
        "Style Overrides",
        "Customize colors, textures, layout, range thresholds, and dimensions for each style.",
        "Changes apply immediately to every frame group using the selected style."
    }

    PTGuiLib.GetText(rightCard, "Style Overrides", 13)
        :SetFontFlags("OUTLINE")
        :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", rightCard, "TOPLEFT", 12, -22)
        :ApplyTooltip(explainerTooltip)

    local resetOverridesBtn = PTGuiLib.Get("button", rightCard)
        :SetPoint("RIGHT", rightCard, "TOPRIGHT", -12, -22)
        :SetSize(64, 24)
        :SetText("Reset")
        :ApplyTooltip("Clear all style overrides for the selected style and restore its defaults")
        :OnClick(function()
            local styleName = CurrentStyleOverride
            if not styleName or CountStyleOverrides(styleName) == 0 then
                return
            end
            local dialog
            dialog = PTGuiLib.Get("simple_dialog", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER")
                :SetTitle("Reset Style Overrides")
                :SetText(string.format(T("Clear all custom overrides for style '%s' and restore its defaults?"), PTLocale.TranslateText(styleName)))
                :AddButton("Yes, reset style", function()
                    PopOverlayFrame()
                    dialog:Dispose()
                    PTOptions.StyleOverrides = PTOptions.StyleOverrides or {}
                    PTOptions.StyleOverrides[styleName] = {}
                    PopulateStyleOverrides()
                    Puppeteer.RefreshProfileGroups(styleName)
                end)
                :AddButton("Cancel", function()
                    PopOverlayFrame()
                    dialog:Dispose()
                end)
            dialog:PlayOpenSound()
            AddOverlayFrame(dialog)
        end)
    ResetStyleOverridesButton = resetOverridesBtn

    local editStyleTooltip = "The style to edit the overrides of"
    local overrideStyleDropdown = CreateDropdown(rightCard, 168)
        :SetPoint("RIGHT", resetOverridesBtn, "LEFT", -6, 0)
        :SetText(GetSelectedProfileName(frameDropdown:GetText()))
        :ApplyTooltip(editStyleTooltip)
        :SetDynamicOptions(function(addOption, level, args)
            local profiles = PTProfileManager.GetProfileNames()
            for _, profile in ipairs(profiles) do
                addOption("text", profile,
                    "initFunc", args.initFunc,
                    "func", args.func)
            end
        end, {
            initFunc = function(self, gui)
                self.checked = gui:GetText() == self.text
            end,
            func = function(self)
                SetSelectedStyleOverride(self.text)
            end
        })
    StyleOverrideDropdown = overrideStyleDropdown

    CreateLabel(rightCard, "Edit Style")
        :SetFontSize(11)
        :SetJustifyH("RIGHT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("RIGHT", overrideStyleDropdown, "LEFT", -8, 0)
        :ApplyTooltip(editStyleTooltip)

    local metaStrip = PTGuiLib.Get("container", rightCard)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLBAR)
        :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 10, -44)
        :SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -10, -44)
        :SetHeight(24)

    StyleOverrideCountText = CreateLabel(metaStrip, "")
        :SetFontSize(10)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("RIGHT")
        :SetPoint("RIGHT", metaStrip, "RIGHT", -8, 0)

    StyleOverrideUsedByText = CreateLabel(metaStrip, "")
        :SetFontSize(10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetHeight(12)
        :SetPoint("LEFT", metaStrip, "LEFT", 8, 0)
        :SetPoint("RIGHT", StyleOverrideCountText, "LEFT", -8, 0)

    local overrideContainer = PTGuiLib.Get("scroll_frame", rightCard)
        :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 4, -72)
        :SetPoint("BOTTOMRIGHT", rightCard, "BOTTOMRIGHT", -4, 4)
    StyleOverrideContainer = overrideContainer

    CurrentStyleOverride = GetSelectedProfileName(frameDropdown:GetText())
    PTOptions.StyleOverrides = PTOptions.StyleOverrides or {}
    if not PTOptions.StyleOverrides[CurrentStyleOverride] then
        PTOptions.StyleOverrides[CurrentStyleOverride] = {}
    end

    local rowY = -4
    local stripeIndex = 0
    local function addOverrideSection(titleText)
        if rowY < -6 then
            rowY = rowY - 8
        end
        stripeIndex = 0
        local headerH = 24
        local cy = rowY - (headerH / 2)
        CreateLabel(StyleOverrideContainer, titleText)
            :SetFontSize(11)
            :SetFontFlags("OUTLINE")
            :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
            :SetJustifyH("LEFT")
            :SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 10, cy)
        local rule = PTGuiTheme.CreateDivider(StyleOverrideContainer:GetContainer(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
        rule:SetPoint("TOPLEFT", StyleOverrideContainer:GetContainer(), "TOPLEFT", 10, rowY - headerH + 1)
        rule:SetPoint("TOPRIGHT", StyleOverrideContainer:GetContainer(), "TOPRIGHT", -10, rowY - headerH + 1)
        rowY = rowY - headerH - 2
    end

    local function allocOverrideRow(rowHeight)
        stripeIndex = stripeIndex + 1
        local topY = rowY
        local centerY = rowY - (rowHeight / 2)
        rowY = rowY - rowHeight
        return topY, centerY, rowHeight, math.mod(stripeIndex, 2) == 0
    end

    local barStyles = util.ToArray(Puppeteer.BarStyles)
    table.sort(barStyles)
    local visualIssues = colorize(T("Adjusting this value may cause visual issues!"), 1, 0.4, 0.4)

    local overrideSections = {
        {
            title = "Bars & Colors",
            items = {
                {kind = "dropdown", label = "Health Bar Color", tooltip = "Color mode used to fill friendly unit health bars", loc = "HealthBarColor", options = {"Class", "Green To Red", "Green", "Hostile"}},
                {kind = "dropdown", label = "Health Bar Texture", tooltip = "Status bar texture used for health and incoming heal bars", loc = "HealthBarStyle", options = barStyles},
                {kind = "dropdown", label = "Health Display", tooltip = "What kind of text is displayed as health", loc = "HealthDisplay", options = {"Health", "Health/Max Health", "% Health", "Hidden"}},
                {kind = "dropdown", label = "Missing Health Display", tooltip = "What kind of text is displayed as missing health", loc = "MissingHealthDisplay", options = {"-Health", "-% Health", "Hidden"}},
                {kind = "dropdown", label = "Incoming Heal Display", tooltip = "How predicted incoming healing is drawn on health bars", loc = "IncomingHealDisplay", options = {"Overheal", "Heal", "Hidden"}},
                {kind = "dropdown", label = "Power Bar Texture", tooltip = "Status bar texture used for mana, rage, and energy bars", loc = "PowerBarStyle", options = barStyles},
                {kind = "dropdown", label = "Power Display", tooltip = "What kind of text is displayed as power", loc = "PowerDisplay", options = {"Power", "Power/Max Power", "% Power", "Hidden"}},
                {kind = "dropdown", label = "Name Text Color", tooltip = "'Default' is default Blizzard yellow text", loc = "NameText.Color", options = {"White", "Class", "Default"}},
                {kind = "dropdown", label = "Show Debuff Colors On", tooltip = "Which unit frame element highlights dispellable debuff types", loc = "ShowDebuffColorsOn", options = {"Health Bar", "Name", "Health", "Hidden"}}
            }
        },
        {
            title = "Group Layout",
            items = {
                {kind = "dropdown", label = "Sort Units By", tooltip = "The sorting algorithm for units in a group", loc = "SortUnitsBy", options = {"ID", "Name", "Class Name"}},
                {kind = "dropdown", label = "Growth Orientation", tooltip = "Vertical grows units up and down, Horizontal grows units left and right", loc = "Orientation", options = {"Vertical", "Horizontal"}},
                {kind = "dropdown", label = "Split Raid Into Groups", tooltip = "If enabled, raids will be split based on the groups", loc = "SplitRaidIntoGroups", options = {true, false}},
                {kind = "dropdown", label = "Border Style", tooltip = "The border of the group", loc = "BorderStyle", options = {"Flat", "Tooltip", "Dialog Box", "Borderless"}},
                {kind = "slider", label = "Background Opacity", tooltip = "How opaque the background of the frame group is in %", loc = "BackgroundOpacity", min = 0, max = 100, unit = "%"},
                {kind = "slider", label = "Max Units In Axis", tooltip = "The maximum number of units in the growth axis until it must shift down", loc = "MaxUnitsInAxis", min = 1, max = 20},
                {kind = "slider", label = "Min Units X", tooltip = "The minimum amount of unit space to take on the X-axis", loc = "MinUnitsX", min = 0, max = 20},
                {kind = "slider", label = "Min Units Y", tooltip = "The minimum amount of unit space to take on the Y-axis", loc = "MinUnitsY", min = 0, max = 20},
                {kind = "slider", label = "Horizontal Spacing", tooltip = "The number of pixels between units", loc = "HorizontalSpacing", min = 0, max = 20, unit = "px"},
                {kind = "slider", label = "Vertical Spacing", tooltip = "The number of pixels between units", loc = "VerticalSpacing", min = 0, max = 20, unit = "px"}
            }
        },
        {
            title = "Range & Fading",
            items = {
                {kind = "slider", label = "Show Distance At\n(Friendly)", tooltip = "How many yards to start showing friendly distance at", loc = "ShowDistanceThreshold.Friendly", min = 0, max = 100, unit = "yd"},
                {kind = "slider", label = "Show Distance At\n(Hostile)", tooltip = "How many yards to start showing hostile distance at", loc = "ShowDistanceThreshold.Hostile", min = 0, max = 100, unit = "yd"},
                {kind = "slider", label = "Out of Range At\n(Friendly)", tooltip = "How many yards to fade out friendly units", loc = "OutOfRangeThreshold.Friendly", min = 0, max = 100, unit = "yd"},
                {kind = "slider", label = "Out of Range At\n(Hostile)", tooltip = "How many yards to fade out hostile units", loc = "OutOfRangeThreshold.Hostile", min = 0, max = 100, unit = "yd"},
                {kind = "slider", label = "Out of Range Opacity", tooltip = "How opaque out of range players appear in %", loc = "OutOfRangeOpacity", min = 0, max = 100, unit = "%"}
            }
        },
        {
            title = "Dimensions",
            items = {
                {kind = "slider", label = "Unit Frame Width", tooltip = {"The width of each unit frame", visualIssues}, loc = "Width", min = 20, max = 250, unit = "px"},
                {kind = "slider", label = "Health Bar Height", tooltip = {"The height of the health bar", visualIssues}, loc = "HealthBarHeight", min = 1, max = 100, unit = "px"},
                {kind = "slider", label = "Power Bar Height", tooltip = {"The height of the power bar", visualIssues}, loc = "PowerBarHeight", min = 0, max = 100, unit = "px"},
                {kind = "slider", label = "Aura Tracker Height", tooltip = {"The height of tracked auras", visualIssues}, loc = "AuraTracker.Height", min = 0, max = 50, unit = "px"}
            }
        }
    }

    for _, section in ipairs(overrideSections) do
        addOverrideSection(section.title)
        for _, item in ipairs(section.items) do
            if item.kind == "dropdown" then
                local topY, cy, h, striped = allocOverrideRow(32)
                CreateStyleOverrideDropdown(item.label, item.tooltip, item.loc, item.options, topY, cy, h, striped)
            else
                local isMultiLine = type(item.label) == "string" and string.find(item.label, "\n", 1, true) ~= nil
                local topY, cy, h, striped = allocOverrideRow(isMultiLine and 42 or 36)
                CreateStyleOverrideSlider(item.label, item.tooltip, item.loc, item.min, item.max, topY, cy, h, striped, item.unit)
            end
        end
    end

    overrideContainer:SetContentHeight(math.abs(rowY) + 12)
    overrideContainer:HookScript("OnShow", function(self)
        self:FixNextUpdate()
    end)

    container:HookScript("OnShow", function()
        UpdateFrameOptions()
        if AnchorDropdown then
            AnchorDropdown:UpdateText()
        end
        UpdateStyleOverrideMeta()
    end)

    SetSelectedStyleOverride(CurrentStyleOverride)
end

function UpdateFrameOptions()
    LockFrameCheckbox:SetChecked(PuppeteerSettings.IsFrameLocked(FrameDropdown:GetText()))
    HideTitleCheckbox:SetChecked(PuppeteerSettings.IsTitleHidden(FrameDropdown:GetText()))
    HideFrameCheckbox:SetChecked(PuppeteerSettings.IsFrameHidden(FrameDropdown:GetText()))
end

StyleOverrideComponents = {}
CurrentStyleOverride = nil
IsPopulatingStyleOverrides = false

local function createOverrideRowDecor(topY, height, striped)
    local C = PTGuiTheme.Colors
    local contentHandle = StyleOverrideContainer:GetContainer()
    if striped then
        local bg = contentHandle:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(PTGuiTheme.WHITE8X8)
        bg:SetVertexColor(C.BG_ROW_ALT[1], C.BG_ROW_ALT[2], C.BG_ROW_ALT[3], C.BG_ROW_ALT[4] or 0.025)
        bg:SetPoint("TOPLEFT", contentHandle, "TOPLEFT", 4, topY)
        bg:SetPoint("TOPRIGHT", contentHandle, "TOPRIGHT", -4, topY)
        bg:SetHeight(height)
    end
    local marker = contentHandle:CreateTexture(nil, "ARTWORK")
    marker:SetTexture(PTGuiTheme.WHITE8X8)
    marker:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 1)
    marker:SetWidth(2)
    marker:SetHeight(height - 8)
    marker:SetPoint("TOPLEFT", contentHandle, "TOPLEFT", 4, topY - 4)
    marker:Hide()
    return marker
end

local function updateOverrideRowAccent(label, marker, isOverridden)
    local C = PTGuiTheme.Colors
    if isOverridden then
        label:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        if marker then
            marker:Show()
        end
    else
        label:SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        if marker then
            marker:Hide()
        end
    end
end

function CountStyleOverrides(styleName)
    local overrides = styleName and PTOptions.StyleOverrides and PTOptions.StyleOverrides[styleName]
    if not overrides then
        return 0
    end
    local count = 0
    for optionLoc in pairs(StyleOverrideComponents) do
        if GetStyleOverride(overrides, optionLoc) ~= nil then
            count = count + 1
        end
    end
    return count
end

function UpdateStyleOverrideMeta()
    local C = PTGuiTheme.Colors
    local styleName = CurrentStyleOverride
    if StyleOverrideUsedByText and styleName then
        local groups = getGroupsUsingStyle(styleName)
        local usedByStr = table.getn(groups) > 0 and (T("Used by: ")..table.concat(groups, ", ")) or T("Used by: None")
        StyleOverrideUsedByText:SetText(usedByStr)
        StyleOverrideUsedByText:ApplyTooltip(usedByStr)
    end
    local count = CountStyleOverrides(styleName)
    if StyleOverrideCountText then
        if count == 0 then
            StyleOverrideCountText:SetText(T("No Overrides"))
            StyleOverrideCountText:SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        elseif count == 1 then
            StyleOverrideCountText:SetText(string.format(T("%s Override"), 1))
            StyleOverrideCountText:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        else
            StyleOverrideCountText:SetText(string.format(T("%s Overrides"), count))
            StyleOverrideCountText:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        end
    end
    if ResetStyleOverridesButton then
        ResetStyleOverridesButton:SetEnabled(count > 0)
    end
end

local function applyStyleOverrideChange(optionLoc, value)
    local styleName = CurrentStyleOverride
    local styleTable = GetSelectedStyleOverride()
    local prev = GetStyleOverride(styleTable, optionLoc)
    if prev == value then
        return
    end
    SetStyleOverride(styleTable, optionLoc, value)
    UpdateStyleOverrideMeta()
    if not IsPopulatingStyleOverrides then
        Puppeteer.RefreshProfileGroups(styleName)
    end
end

function CreateStyleOverrideDropdown(text, tooltip, optionLoc, options, topY, rowCenterY, rowHeight, striped)
    local C = PTGuiTheme.Colors
    local marker = createOverrideRowDecor(topY, rowHeight, striped)
    local label = CreateLabel(StyleOverrideContainer, text)
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetWidth(166)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :ApplyTooltip(tooltip)
    local dropdown = CreateDropdown(StyleOverrideContainer, 240)
        :ApplyTooltip(tooltip)
    if rowCenterY then
        label:SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 12, rowCenterY)
        dropdown:SetPoint("RIGHT", StyleOverrideContainer, "TOPRIGHT", -10, rowCenterY)
    end
    dropdown:SetDynamicOptions(function(addOption, level, args)
        local defaultVal = GetStyleOverride(PTProfileManager.GetDefaultProfile(CurrentStyleOverride), optionLoc)
        local defaultLabel = string.format(T("Use Default (%s)"), formatOverrideOptionDisplay(defaultVal))
        addOption("text", defaultLabel,
            "isDefaultOption", true,
            "initFunc", args.initFunc,
            "func", args.func)
        for _, option in ipairs(options) do
            addOption("text", formatOverrideOptionDisplay(option),
                "option", option,
                "initFunc", args.initFunc,
                "func", args.func)
        end
    end, {
        initFunc = function(self)
            local current = GetStyleOverride(GetSelectedStyleOverride(), optionLoc)
            if self.isDefaultOption then
                self.checked = current == nil
            else
                self.checked = current == self.option
            end
        end,
        func = function(self, gui)
            applyStyleOverrideChange(optionLoc, self.option)
            gui:UpdateText()
        end
    })
    :SetTextUpdater(function(gui)
        local value = GetStyleOverride(GetSelectedStyleOverride(), optionLoc)
        if value ~= nil then
            gui:SetText(formatOverrideOptionDisplay(value))
            updateOverrideRowAccent(label, marker, true)
        else
            local defaultVal = GetStyleOverride(PTProfileManager.GetDefaultProfile(CurrentStyleOverride), optionLoc)
            gui:SetText(string.format(T("Use Default (%s)"), formatOverrideOptionDisplay(defaultVal)))
            updateOverrideRowAccent(label, marker, false)
        end
    end)
    StyleOverrideComponents[optionLoc] = {
        dropdown = dropdown,
        label = label,
        marker = marker,
        Updater = function()
            dropdown:UpdateText()
        end
    }
    return dropdown, label
end

function CreateStyleOverrideSlider(text, tooltip, optionLoc, min, max, topY, rowCenterY, rowHeight, striped, unitKey)
    local C = PTGuiTheme.Colors
    local marker = createOverrideRowDecor(topY, rowHeight, striped)
    local label = CreateLabel(StyleOverrideContainer, text)
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetWidth(164)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :ApplyTooltip(tooltip)
    local checkbox = CreateCheckbox(StyleOverrideContainer, 36, 18)
        :ApplyTooltip(tooltip, colorize(T("Check to override style default"), 1, 0.65, 0.25))
    if rowCenterY then
        label:SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 12, rowCenterY)
        checkbox:SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 182, rowCenterY)
    end
    local slider = CreateSlider(StyleOverrideContainer, 210, 24)
    slider:SetMinMaxValues(min, max)
    slider:GetSlider():SetNumberedText()
    slider:GetSlider():HookScript("OnValueChanged", function()
        if IsPopulatingStyleOverrides or not checkbox:GetChecked() then
            return
        end
        applyStyleOverrideChange(optionLoc, slider:GetSlider():GetValue())
    end)
    slider:SetPoint("LEFT", checkbox, "RIGHT", 8, 0)
    slider:ApplyTooltip(tooltip)

    local defaultPreview = CreateLabel(StyleOverrideContainer, "")
        :SetFontSize(10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", checkbox, "RIGHT", 12, 0)
        :ApplyTooltip(tooltip, colorize(T("Check to override style default"), 1, 0.65, 0.25))

    local function syncSliderRow(fromUser)
        local defaultVal = GetStyleOverride(PTProfileManager.GetDefaultProfile(CurrentStyleOverride), optionLoc)
        defaultPreview:SetText(formatSliderDefaultText(defaultVal, unitKey))
        if not fromUser then
            slider:GetEditbox():ClearFocus()
        end
        local checked = checkbox:GetChecked() == 1
        if checked then
            defaultPreview:Hide()
            slider:Show()
            local value = GetStyleOverride(GetSelectedStyleOverride(), optionLoc)
            if value == nil then
                value = defaultVal
                if value == nil then
                    value = min
                end
                if fromUser then
                    applyStyleOverrideChange(optionLoc, value)
                end
            end
            local prevPop = IsPopulatingStyleOverrides
            IsPopulatingStyleOverrides = true
            slider:SetValue(value)
            IsPopulatingStyleOverrides = prevPop
            updateOverrideRowAccent(label, marker, true)
        else
            slider:Hide()
            defaultPreview:Show()
            if fromUser then
                applyStyleOverrideChange(optionLoc, nil)
            end
            updateOverrideRowAccent(label, marker, false)
        end
    end

    checkbox:SetScript("OnClick", function()
        syncSliderRow(true)
    end)

    StyleOverrideComponents[optionLoc] = {
        checkbox = checkbox,
        slider = slider,
        defaultPreview = defaultPreview,
        label = label,
        marker = marker,
        Updater = function()
            local hasOverride = GetStyleOverride(GetSelectedStyleOverride(), optionLoc) ~= nil
            checkbox:SetChecked(hasOverride)
            syncSliderRow(false)
        end
    }
    return checkbox, slider, label
end

function GetSelectedStyleOverride()
    PTOptions.StyleOverrides = PTOptions.StyleOverrides or {}
    if not PTOptions.StyleOverrides[CurrentStyleOverride] then
        PTOptions.StyleOverrides[CurrentStyleOverride] = {}
    end
    return PTOptions.StyleOverrides[CurrentStyleOverride]
end

function SetSelectedStyleOverride(style)
    CurrentStyleOverride = style
    PTOptions.StyleOverrides = PTOptions.StyleOverrides or {}
    if not PTOptions.StyleOverrides[CurrentStyleOverride] then
        PTOptions.StyleOverrides[CurrentStyleOverride] = {}
    end
    if StyleOverrideDropdown then
        StyleOverrideDropdown:SetText(style)
    end
    PopulateStyleOverrides()
end

function PopulateStyleOverrides()
    local prevPop = IsPopulatingStyleOverrides
    IsPopulatingStyleOverrides = true
    for _, component in pairs(StyleOverrideComponents) do
        component.Updater()
    end
    IsPopulatingStyleOverrides = prevPop
    UpdateStyleOverrideMeta()
end

function TraverseOverride(style, location, createMissing)
    if not style then
        return nil, nil
    end
    local path = util.SplitString(location, ".")
    local currentTable = style
    local len = table.getn(path)
    for i = 1, len - 1 do
        local key = path[i]
        if type(currentTable[key]) ~= "table" then
            if not createMissing then
                return nil, path[len]
            end
            currentTable[key] = {}
        end
        currentTable = currentTable[key]
    end
    return currentTable, path[len]
end

function GetStyleOverride(style, location)
    local optionTable, key = TraverseOverride(style, location, false)
    if not optionTable then
        return nil
    end
    return optionTable[key]
end

function SetStyleOverride(style, location, value)
    if not style then
        return
    end
    if value == nil then
        local path = util.SplitString(location, ".")
        local len = table.getn(path)
        local stack = {}
        local currentTable = style
        for i = 1, len - 1 do
            local key = path[i]
            if type(currentTable[key]) ~= "table" then
                return
            end
            table.insert(stack, {parent = currentTable, key = key, child = currentTable[key]})
            currentTable = currentTable[key]
        end
        currentTable[path[len]] = nil
        for i = table.getn(stack), 1, -1 do
            local entry = stack[i]
            if util.IsTableEmpty(entry.child) then
                entry.parent[entry.key] = nil
            else
                break
            end
        end
        return
    end
    local optionTable, key = TraverseOverride(style, location, true)
    if optionTable then
        optionTable[key] = value
    end
end

function CreateTab_About()
    local C = PTGuiTheme.Colors
    local container = TabFrame:CreateTab("About")

    -- Top Hero Card (736 x 82)
    local heroCard = PTGuiLib.Get("container", container)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
        :SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
        :SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
        :SetHeight(82)

    local iconFrame = CreateFrame("Frame", nil, heroCard:GetHandle())
    iconFrame:SetWidth(46)
    iconFrame:SetHeight(46)
    iconFrame:SetPoint("LEFT", heroCard:GetHandle(), "LEFT", 14, 0)
    PTGuiTheme.ApplyFlatBackdrop(iconFrame, C.BG_WINDOW, C.BORDER_FOCUS)

    local iconTex = iconFrame:CreateTexture(nil, "ARTWORK")
    iconTex:SetTexture("Interface\\Icons\\Spell_Holy_FlashHeal")
    iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    iconTex:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 2, -2)
    iconTex:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -2, 2)

    local heroTitle = PTGuiLib.GetText(heroCard, "|cffFF9000Puppeteer|r", 17)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", heroCard, "TOPLEFT", 72, -16)

    PTGuiLib.GetText(heroCard, "v"..(Puppeteer.VERSION or ""), 11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", heroTitle, "RIGHT", 8, -1)

    CreateLabel(heroCard, "Unit frames & click-casting addon tailored for healers")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", heroCard, "TOPLEFT", 72, -44)

    local sessionInfoText = CreateLabel(heroCard, "")
        :SetFontSize(10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("RIGHT")
        :SetPoint("TOPRIGHT", heroCard, "TOPRIGHT", -14, -20)

    local modSummaryText = CreateLabel(heroCard, "")
        :SetFontSize(10)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("RIGHT")
        :SetPoint("TOPRIGHT", heroCard, "TOPRIGHT", -14, -44)

    local function updateAboutRuntimeInfo()
        local localeName = GetLocale and GetLocale() or "enUS"
        local loadoutName = Puppeteer.GetSelectedBindingsLoadoutName and Puppeteer.GetSelectedBindingsLoadoutName() or "Default"
        sessionInfoText:SetText(string.format(T("Locale: %s  |  Loadout: %s"), localeName, PTLocale.TranslateText(loadoutName)))

        local classicState = getClassicAPIStatus()
        local modEntries = {
            {"SuperWoW", util.GetModVersionState("SuperWoW")},
            {"ClassicAPI", classicState},
            {"UnitXP SP3", util.GetModVersionState("UnitXP SP3")},
            {"Nampower", util.GetModVersionState("Nampower")}
        }
        local parts = {}
        for _, entry in ipairs(modEntries) do
            local name, state = entry[1], entry[2]
            if state == "Detected" then
                table.insert(parts, colorize(name, C.STATUS_OK))
            elseif state == "Outdated" or state == "Disabled" then
                table.insert(parts, colorize(name, C.STATUS_WARN))
            else
                table.insert(parts, colorize(name, C.TEXT_DISABLED))
            end
        end
        modSummaryText:SetText(table.concat(parts, " · "))
    end
    AboutSessionInfoLabel = sessionInfoText
    AboutModSummaryLabel = modSummaryText
    updateAboutRuntimeInfo()
    container:HookScript("OnShow", updateAboutRuntimeInfo)

    -- Bottom Left Card: Credits & Project (363 x 378)
    local leftCard, leftStartY = CreateSectionCard(container, "Credits & Project")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -92)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local cy = leftStartY
    local function addCreditBlock(roleTitle, primaryText, detailText)
        CreateLabel(leftCard, roleTitle)
            :SetFontSize(10)
            :SetFontFlags("OUTLINE")
            :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", leftCard, "TOPLEFT", 14, cy)
        cy = cy - 16
        CreateLabel(leftCard, primaryText)
            :SetFontSize(12)
            :SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", leftCard, "TOPLEFT", 14, cy)
        cy = cy - 17
        CreateLabel(leftCard, detailText)
            :SetFontSize(10)
            :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", leftCard, "TOPLEFT", 14, cy)
            :SetPoint("TOPRIGHT", leftCard, "TOPRIGHT", -14, cy)
        cy = cy - 26
    end

    addCreditBlock("Puppeteer Author", "OldManAlpha", T("Turtle Nordanaar IGN: Oldmana, Lowall, Jmdruid"))
    addCreditBlock("HealersMate Original Author", "i2ichardt", T("Email: ").."rj299@yahoo.com")

    local creditDiv = PTGuiTheme.CreateDivider(leftCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    creditDiv:SetPoint("TOPLEFT", leftCard:GetHandle(), "TOPLEFT", 14, cy + 4)
    creditDiv:SetPoint("TOPRIGHT", leftCard:GetHandle(), "TOPRIGHT", -14, cy + 4)
    cy = cy - 10

    CreateLabel(leftCard, "Additional Contributors")
        :SetFontSize(10)
        :SetFontFlags("OUTLINE")
        :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", leftCard, "TOPLEFT", 14, cy)
    cy = cy - 18

    local contributors = {
        "Turtle WoW Community: Answers to addon development questions",
        "Shagu: Utility functions & providing a wealth of research material",
        "ChatGPT: Utility functions"
    }
    for _, line in ipairs(contributors) do
        CreateLabel(leftCard, "• "..T(line))
            :SetFontSize(10)
            :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", leftCard, "TOPLEFT", 14, cy)
            :SetPoint("TOPRIGHT", leftCard, "TOPRIGHT", -14, cy)
        cy = cy - 28
    end

    local footerDiv = PTGuiTheme.CreateDivider(leftCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    footerDiv:SetPoint("BOTTOMLEFT", leftCard:GetHandle(), "BOTTOMLEFT", 14, 70)
    footerDiv:SetPoint("BOTTOMRIGHT", leftCard:GetHandle(), "BOTTOMRIGHT", -14, 70)

    CreateLabel(leftCard, "Check For Updates, Report Issues, Make Suggestions:")
        :SetFontSize(10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", 14, 48)
        :SetPoint("BOTTOMRIGHT", leftCard, "BOTTOMRIGHT", -14, 48)

    CreateLinkEditbox(leftCard, "https://github.com/OldManAlpha/Puppeteer")
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", 14, 14)
        :SetSize(335, 24)

    -- Bottom Right Card: Slash Commands & Tips (363 x 378)
    local rightCard, rightStartY = CreateSectionCard(container, "Slash Commands & Tips")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local commands = {
        {"/pt", "Opens the addon configuration"},
        {"/pt test", "Toggles test mode showing all frames filled with test units"},
        {"/pt reset", "Resets all frame positions"},
        {"/pt toggle", "Shows/hides the UI"},
        {"/pt roles", "Broadcast the roles you have assigned to chat"},
        {"/pt silent", "Turns off/on message when addon loads"},
        {"/pt help", "Prints all slash commands in chat"}
    }

    local cmdY = rightStartY
    local cmdRowH = 27
    local rightHandle = rightCard:GetHandle()
    for idx, entry in ipairs(commands) do
        local rowCenterY = cmdY - (cmdRowH / 2)
        if math.mod(idx, 2) == 0 then
            local rowBg = rightHandle:CreateTexture(nil, "BACKGROUND")
            rowBg:SetTexture(PTGuiTheme.WHITE8X8)
            rowBg:SetVertexColor(C.BG_ROW_ALT[1], C.BG_ROW_ALT[2], C.BG_ROW_ALT[3], C.BG_ROW_ALT[4] or 0.025)
            rowBg:SetPoint("TOPLEFT", rightHandle, "TOPLEFT", 6, cmdY)
            rowBg:SetPoint("TOPRIGHT", rightHandle, "TOPRIGHT", -6, cmdY)
            rowBg:SetHeight(cmdRowH)
        end
        CreateLabel(rightCard, entry[1])
            :SetFontSize(11)
            :SetFontFlags("OUTLINE")
            :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
            :SetJustifyH("LEFT")
            :SetWidth(68)
            :SetPoint("LEFT", rightCard, "TOPLEFT", 14, rowCenterY)

        CreateLabel(rightCard, entry[2])
            :SetFontSize(10)
            :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
            :SetJustifyH("LEFT")
            :SetPoint("LEFT", rightCard, "TOPLEFT", 86, rowCenterY)
            :SetPoint("RIGHT", rightCard, "TOPRIGHT", -14, rowCenterY)

        cmdY = cmdY - cmdRowH
    end

    local tipsDiv = PTGuiTheme.CreateDivider(rightHandle, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    tipsDiv:SetPoint("TOPLEFT", rightHandle, "TOPLEFT", 14, cmdY - 6)
    tipsDiv:SetPoint("TOPRIGHT", rightHandle, "TOPRIGHT", -14, cmdY - 6)

    local tipY = cmdY - 14
    CreateLabel(rightCard, "Quick Tips")
        :SetFontSize(10)
        :SetFontFlags("OUTLINE")
        :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, tipY)
    tipY = tipY - 16

    local tips = {
        "Right-click any group title bar to lock/unlock or open settings.",
        "Right-click the minimap button to toggle Test Mode quickly."
    }
    for _, tip in ipairs(tips) do
        CreateLabel(rightCard, "• "..T(tip))
            :SetFontSize(10)
            :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, tipY)
            :SetPoint("TOPRIGHT", rightCard, "TOPRIGHT", -14, tipY)
        tipY = tipY - 28
    end

    PTGuiLib.Get("button", rightCard)
        :SetPoint("BOTTOMLEFT", rightCard, "BOTTOMLEFT", 14, 14)
        :SetSize(162, 26)
        :SetText("Print Commands")
        :ApplyTooltip("Print all available /pt slash commands to chat")
        :OnClick(function()
            if SlashCmdList and SlashCmdList["PUPPETEER"] then
                SlashCmdList["PUPPETEER"]("help")
            end
        end)

    PTGuiLib.Get("button", rightCard)
        :SetPoint("BOTTOMRIGHT", rightCard, "BOTTOMRIGHT", -14, 14)
        :SetSize(162, 26)
        :SetText("Reset All Positions")
        :ApplyTooltip("Reset all frame groups back to the center of the screen")
        :OnClick(PromptResetAllPositions)
end


-- Section card & layout helpers

function CreateSectionCard(parent, titleText, subtitleText)
    local C = PTGuiTheme.Colors
    local card = PTGuiLib.Get("container", parent)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
    local bodyTopY = -12

    if titleText then
        CreateLabel(card, titleText)
            :SetFontSize(13)
            :SetFontFlags("OUTLINE")
            :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
            :SetJustifyH("LEFT")
            :SetPoint("TOPLEFT", card, "TOPLEFT", 14, -10)

        local dividerY = -32
        if subtitleText then
            CreateLabel(card, subtitleText)
                :SetFontSize(10)
                :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
                :SetJustifyH("LEFT")
                :SetPoint("TOPLEFT", card, "TOPLEFT", 14, -28)
                :SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -28)
            dividerY = -58
        end

        local divider = PTGuiTheme.CreateDivider(card:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
        divider:SetPoint("TOPLEFT", card:GetHandle(), "TOPLEFT", 10, dividerY)
        divider:SetPoint("TOPRIGHT", card:GetHandle(), "TOPRIGHT", -10, dividerY)
        bodyTopY = dividerY - 8
    end

    return card, bodyTopY
end

function NewCardRowLayout(card, startY, rowHeight, padX)
    local C = PTGuiTheme.Colors
    local layout = {
        y = startY or -12,
        rowHeight = rowHeight or 32,
        padX = padX or 12,
        rowIndex = 0
    }
    function layout:nextCenterY(customHeight, skipStripe)
        local h = customHeight or self.rowHeight
        local topY = self.y
        local cy = topY - (h / 2)
        self.y = topY - h
        if not skipStripe then
            self.rowIndex = self.rowIndex + 1
            if math.mod(self.rowIndex, 2) == 0 then
                local bg = card:GetHandle():CreateTexture(nil, "BACKGROUND")
                bg:SetTexture(PTGuiTheme.WHITE8X8)
                bg:SetVertexColor(C.BG_ROW_ALT[1], C.BG_ROW_ALT[2], C.BG_ROW_ALT[3], C.BG_ROW_ALT[4] or 0.025)
                bg:SetPoint("TOPLEFT", card:GetHandle(), "TOPLEFT", 4, topY)
                bg:SetPoint("TOPRIGHT", card:GetHandle(), "TOPRIGHT", -4, topY)
                bg:SetHeight(h)
            end
        end
        return cy
    end
    function layout:addGap(gap)
        self.y = self.y - (gap or 8)
    end
    function layout:addDivider()
        self.rowIndex = 0
        local div = PTGuiTheme.CreateDivider(card:GetHandle(), "HORIZONTAL", 1, PTGuiTheme.Colors.BORDER_SUBTLE)
        div:SetPoint("TOPLEFT", card:GetHandle(), "TOPLEFT", self.padX, self.y - 5)
        div:SetPoint("TOPRIGHT", card:GetHandle(), "TOPRIGHT", -self.padX, self.y - 5)
        self.y = self.y - 12
        return div
    end
    function layout:getY()
        return self.y
    end
    return layout
end

function NewCardComponentFactory(card, rowLayout)
    local C = PTGuiTheme.Colors
    local function makeRowEnabler(control, label)
        return function(enabled)
            enabled = enabled and true or false
            if control.SetEnabled then
                control:SetEnabled(enabled)
            elseif enabled and control.Enable then
                control:Enable()
            elseif not enabled and control.Disable then
                control:Disable()
            end
            local col = enabled and C.TEXT_LABEL or C.TEXT_DISABLED
            label:SetTextColor(col[1], col[2], col[3])
        end
    end
    return {
        ["layout"] = rowLayout,
        ["checkbox"] = function(self, text, tooltipText, optionLoc, clickFunc)
            local cy = rowLayout:nextCenterY()
            local label = CreateLabel(card, text)
                :SetFontSize(11)
                :SetJustifyH("LEFT")
                :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
                :SetPoint("LEFT", card, "TOPLEFT", rowLayout.padX, cy)
                :ApplyTooltip(tooltipText)
            local checkbox = CreateCheckbox(card, 36, 18)
                :SetPoint("RIGHT", card, "TOPRIGHT", -rowLayout.padX, cy)
                :ApplyTooltip(tooltipText)
                :SetScript("OnClick", function(self)
                    SetOption(optionLoc, self:GetChecked() == 1)
                    if clickFunc then
                        clickFunc(self)
                    end
                end)
            checkbox:SetChecked(GetOption(optionLoc))
            return checkbox, label, makeRowEnabler(checkbox, label)
        end,
        ["dropdown"] = function(self, text, tooltipText, optionLoc, options, selectFunc, width)
            local cy = rowLayout:nextCenterY()
            local label = CreateLabel(card, text)
                :SetFontSize(11)
                :SetJustifyH("LEFT")
                :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
                :SetPoint("LEFT", card, "TOPLEFT", rowLayout.padX, cy)
                :ApplyTooltip(tooltipText)
            local dropdown = CreateDropdown(card, width or 148)
                :SetPoint("RIGHT", card, "TOPRIGHT", -rowLayout.padX, cy)
                :ApplyTooltip(tooltipText)
            dropdown:SetSimpleOptions(options, function(option)
                return {
                    text = option,
                    dropdownText = option,
                    initFunc = function(self)
                        self.checked = GetOption(optionLoc) == self.text
                    end,
                    func = function(self)
                        SetOption(optionLoc, self.text)
                        if selectFunc then
                            selectFunc(self)
                        end
                    end
                }
            end, GetOption(optionLoc))
            return dropdown, label, makeRowEnabler(dropdown, label)
        end,
        ["slider"] = function(self, text, tooltipText, optionLoc, minValue, maxValue, width)
            local cy = rowLayout:nextCenterY(38)
            local label = CreateLabel(card, text)
                :SetFontSize(11)
                :SetJustifyH("LEFT")
                :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
                :SetPoint("LEFT", card, "TOPLEFT", rowLayout.padX, cy)
                :ApplyTooltip(tooltipText)
            local slider = CreateSlider(card, width or 165, 24)
                :SetPoint("RIGHT", card, "TOPRIGHT", -rowLayout.padX, cy)
                :ApplyTooltip(tooltipText)
            slider:SetMinMaxValues(minValue, maxValue)
            slider:SetValue(GetOption(optionLoc))
            slider:GetSlider():SetNumberedText()
            slider:GetSlider():HookScript("OnValueChanged", function(self)
                SetOption(optionLoc, self:GetValue())
            end)
            return slider, label, makeRowEnabler(slider, label)
        end,
        ["subHeader"] = function(self, text)
            rowLayout:addDivider()
            local cy = rowLayout:nextCenterY(22, true)
            local label = CreateLabel(card, text)
                :SetFontSize(11)
                :SetFontFlags("OUTLINE")
                :SetJustifyH("LEFT")
                :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
                :SetPoint("LEFT", card, "TOPLEFT", rowLayout.padX, cy)
            return label
        end,
        ["divider"] = function(self)
            return rowLayout:addDivider()
        end
    }
end

function CreateLinkEditbox(parent, site)
    return PTGuiLib.Get("editbox", parent)
        :SetText(site)
        :SetJustifyH("CENTER")
        :ApplyTooltip("Click to select, then press Ctrl+C to copy")
        :SetScript("OnEditFocusGained", function(self)
            self:HighlightText()
        end)
        :SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
        end)
        :SetScript("OnTextChanged", function(self)
            if self:GetText() ~= site then
                self:SetText(site)
                self:HighlightText()
            end
        end)
end

function CreateDropdown(parent, width)
    return PTGuiLib.Get("dropdown", parent)
        :SetSize(width or 148, 24)
end

function CreateSlider(parent, width, height)
    return PTGuiLib.Get("editbox_slider", parent)
        :SetSize(width or 165, height or 24)
end

function CreateCheckbox(parent, width, height)
    return PTGuiLib.Get("checkbox", parent)
        :SetSize(width or 36, height or 18)
end

function CreateLabel(parent, text)
    return PTGuiLib.GetText(parent, text)
end
