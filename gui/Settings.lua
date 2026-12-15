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

    local versionText = PTGuiLib.GetText(TabFrame, "v"..Puppeteer.VERSION, 10)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", brandText, "RIGHT", 8, -1)

    PTGuiLib.GetText(TabFrame, "Puppeteer Settings", 11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", versionText, "RIGHT", 10, 0)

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

function CreateTab_Options_Casting(panel)
    local container = panel:CreateTab("Casting")

    local leftCard, leftStartY = CreateSectionCard(container)
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local rightCard, rightStartY = CreateSectionCard(container)
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 34, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    leftFactory:dropdown("Cast When (Mouse)", "What mouse button state to start casting spells at", "CastWhen", {"Mouse Up", "Mouse Down"}, function()
        for _, ui in ipairs(Puppeteer.AllUnitFrames) do
            ui:RegisterClicks()
        end
    end)
    leftFactory:dropdown("Cast When (Keys)", "What key state to start casting spells at", "CastWhenKey", {"Key Up", "Key Down"})
    local resSpell = util.ResurrectionSpells[util.GetClass("player")]
    local autoResInfo = not resSpell and "This does nothing for your class" or {string.format(T("Replaces your bound spells with %s when clicking on a dead ally"), resSpell),
        "All other types of binds, such as Actions, will not be replaced"}
    leftFactory:checkbox("Auto Resurrect", autoResInfo, "AutoResurrect")
    leftFactory:checkbox("PVP Flag Protection", {"Stops you from casting spells on PVP flagged players if you're not flagged",
        "Attempting to cast will prompt you to make an exception",
        "Only stops you from using Spell bindings"}, "PVPFlagProtection")

    local rightLayout = NewCardRowLayout(rightCard, rightStartY, 34, 14)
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
end

function CreateTab_Options_SpellsTooltip(panel)
    local container = panel:CreateTab("Spells Tooltip")

    local leftCard, leftStartY = CreateSectionCard(container)
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local rightCard, rightStartY = CreateSectionCard(container)
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 34, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    leftFactory:checkbox("Enable Spells Tooltip", {"Show the spells tooltip when hovering over unit frames"}, "SpellsTooltip.Enabled")
    leftFactory:checkbox("Show % Mana Cost", {"Show the percent mana cost in the spells tooltip",
        "Does nothing for non-mana users"}, "SpellsTooltip.ShowManaPercentCost")
    leftFactory:checkbox("Show # Mana Cost", {"Show the number mana cost in the spells tooltip",
        "Does nothing for non-mana users"}, "SpellsTooltip.ShowManaCost")
    leftFactory:checkbox("Shortened Keys", "Shortens keys to 1 letter", "SpellsTooltip.AbbreviatedKeys")
    leftFactory:checkbox("Colored Keys", "Color code the keys as opposed to all being white", "SpellsTooltip.ColoredKeys")
    leftFactory:checkbox("Show Item Count", {"Show the amount of your bound items", colorize(T("Warning: This causes lag!"), 1, 0.4, 0.4)},
        "SpellsTooltip.ShowItemCount")

    local rightLayout = NewCardRowLayout(rightCard, rightStartY, 34, 14)
    local rightFactory = NewCardComponentFactory(rightCard, rightLayout)

    rightFactory:slider("Hide Casts Above", "Hide cast count if above this threshold", "SpellsTooltip.HideCastsAbove", 0, 50)
    rightFactory:slider("Critical Casts Level", "Show yellow text at this threshold", "SpellsTooltip.CriticalCastsLevel", 0, 50)
    rightFactory:checkbox("Show Power Bar", "Show a power bar in the spells tooltip", "SpellsTooltip.ShowPowerBar", function()
        if PTOptions.SpellsTooltip.ShowPowerBar then
            Puppeteer.SpellsTooltipPowerBar:Show()
        else
            Puppeteer.SpellsTooltipPowerBar:Hide()
        end
    end)
    rightFactory:dropdown("Show Power As", "What type of information to show for power amounts", "SpellsTooltip.ShowPowerAs",
        {"Power", "Power/Max Power", "Power %"})
    rightFactory:dropdown("Attach To", "What the tooltip should be attached to", "SpellsTooltip.AttachTo",
        {"Button", "Frame", "Group", "Screen"})
    rightFactory:dropdown("Anchor", "Where the tooltip should be anchored", "SpellsTooltip.Anchor",
        {"Top Left", "Top Right", "Bottom Left", "Bottom Right"})
end

function CreateTab_Options_Other(panel)
    local container = panel:CreateTab("Other")

    local leftCard, leftStartY = CreateSectionCard(container)
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local rightCard, rightStartY = CreateSectionCard(container)
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 32, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    leftFactory:checkbox("Always Show Target", "Always show the target frame, regardless of whether you have a target or not",
        "AlwaysShowTargetFrame", function() Puppeteer.CheckTarget() end)
    leftFactory:subHeader("Show Targets:")
    leftFactory:checkbox("Friendly", {"Show the Target frame when targeting friendlies", "No effect if Always Show Target is checked"},
        "ShowTargets.Friendly", function() Puppeteer.CheckTarget() end)
    leftFactory:checkbox("Hostile", {"Show the Target frame when targeting hostiles", "No effect if Always Show Target is checked"},
        "ShowTargets.Hostile", function() Puppeteer.CheckTarget() end)
    leftFactory:subHeader("Hide Party Frames:")
    leftFactory:checkbox("In Party", {"Hide default party frames while in party", "This may cause issues with other addons"},
        "DisablePartyFrames.InParty", function() Puppeteer.CheckPartyFramesEnabled() end)
    leftFactory:checkbox("In Raid", {"Hide default party frames while in raid", "This may cause issues with other addons"},
        "DisablePartyFrames.InRaid", function() Puppeteer.CheckPartyFramesEnabled() end)
    leftFactory:divider()
    leftFactory:checkbox("Hide While Solo", "If enabled, all Puppeteer frames will be hidden when not in a party or raid",
        "HideWhileSolo", function() Puppeteer.CheckGroup() end)

    local rightLayout = NewCardRowLayout(rightCard, rightStartY, 34, 14)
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
end

function CreateTab_Options_Advanced(panel)
    local C = PTGuiTheme.Colors
    local container = panel:CreateTab("Advanced")

    local leftCard, leftStartY = CreateSectionCard(container, "Experiments",
        "Features which are not complete and/or need more testing. Use at your own risk.")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(363)

    local leftLayout = NewCardRowLayout(leftCard, leftStartY, 34, 14)
    local leftFactory = NewCardComponentFactory(leftCard, leftLayout)
    container.factory = leftFactory

    leftFactory:checkbox("(TWoW) Auto Role", {"If enabled, the Role Action menu shows auto role detection options", "Enabled Account-Wide"},
        "Global.Experiments.AutoRole",
        Puppeteer.InitRoleDropdown)
    leftFactory:checkbox("Enemy Frames",
        {"If enabled, you will see an additional frame group with in-combat enemies", "Requires GUID support from ClassicAPI or SuperWoW",
        "Enabled Per-Character"},
        "Experiments.Enemy",
        function()
            if util.HasGUIDUnits() then Puppeteer.SetEnemyTrackingEnabled(PuppeteerSettings.IsExperimentEnabled("Enemy")) end
        end)
    leftFactory:checkbox("Cast Icons", {"If enabled, you will see incoming casts over unit frames",
        "This feature is highly subject to changes", "Requires reliable cast and target data from ClassicAPI or SuperWoW", "Enabled Per-Character"},
        "Experiments.CastIcons",
        function()
            if PTHealPredict then
                PTHealPredict.RemoveAllCastIcons()
            end
        end)

    local rightCard, rightStartY = CreateSectionCard(container, "Load & Postload Scripts")
    rightCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    rightCard:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local rightHandle = rightCard:GetHandle()
    local textWidth = 335

    local loadScriptInfo = CreateLabel(rightCard, "The Load Script runs after profiles are initialized, but before UIs are created, "..
            "making it good for editing profile attributes. GetProfile and CreateProfile are defined locals.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetWidth(textWidth)
        :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 14, rightStartY)

    local loadScriptButton = PTGuiLib.Get("button", rightCard)
        :SetPoint("TOPLEFT", loadScriptInfo, "BOTTOMLEFT", 0, -10)
        :SetSize(160, 24)
        :SetText("Edit Load Script")
        :OnClick(function()
            local editor
            editor = PTGuiLib.Get("puppeteer_load_script_editor", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER")
                :SetTitle("Edit Load Script")
            editor:GetEditbox():SetText(PTOptions.Scripts.OnLoad or "")
            editor:SetCallback(function(save, data)
                if save then
                    PTOptions.Scripts.OnLoad = data
                end
                editor:Dispose()
                PopOverlayFrame()
            end)
            editor:GetEditbox():SetFocus()
            AddOverlayFrame(editor)
        end)

    local div1 = PTGuiTheme.CreateDivider(rightHandle, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    div1:SetPoint("TOPLEFT", loadScriptButton:GetHandle(), "BOTTOMLEFT", 0, -14)
    div1:SetWidth(textWidth)

    local postLoadScriptInfo = CreateLabel(rightCard, "The Postload Script runs after everything is initialized. "..
            "GetProfile and CreateProfile are defined locals.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetWidth(textWidth)
        :SetPoint("TOPLEFT", div1, "BOTTOMLEFT", 0, -14)

    local postLoadScriptButton = PTGuiLib.Get("button", rightCard)
        :SetPoint("TOPLEFT", postLoadScriptInfo, "BOTTOMLEFT", 0, -10)
        :SetSize(160, 24)
        :SetText("Edit Postload Script")
        :OnClick(function()
            local editor
            editor = PTGuiLib.Get("puppeteer_load_script_editor", TabFrame)
                :SetPoint("CENTER", TabFrame, "CENTER")
                :SetTitle("Edit Postload Script")
            editor:GetEditbox():SetText(PTOptions.Scripts.OnPostLoad or "")
            editor:SetCallback(function(save, data)
                if save then
                    PTOptions.Scripts.OnPostLoad = data
                end
                editor:Dispose()
                PopOverlayFrame()
            end)
            editor:GetEditbox():SetFocus()
            AddOverlayFrame(editor)
        end)

    local div2 = PTGuiTheme.CreateDivider(rightHandle, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    div2:SetPoint("TOPLEFT", postLoadScriptButton:GetHandle(), "BOTTOMLEFT", 0, -14)
    div2:SetWidth(textWidth)

    local reloadInfo = CreateLabel(rightCard, "A reload or relog is required for any script changes to take effect.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetWidth(textWidth)
        :SetPoint("TOPLEFT", div2, "BOTTOMLEFT", 0, -14)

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

    local generalInfo = CreateLabel(container, "Some client mods enhance your experience with Puppeteer by enabling additional functionality.")
        :SetFontSize(11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("LEFT")
        :SetPoint("TOPLEFT", container, "TOPLEFT", 2, -4)
        :SetPoint("TOPRIGHT", container, "TOPRIGHT", -6, -4)

    local modColors = {
        ["SuperWoW"] = {1, 0.4, 0.4},
        ["UnitXP SP3"] = {0.4, 0.4, 1},
        ["Nampower"] = {0.4, 1, 0.4},
        ["VanillaUtils"] = {1, 1, 1}
    }
    local detectedTexts = {
        ["Detected"] = colorize(T("Mod Detected"), 0.2, 1, 0.2).." - %s",
        ["Not Detected"] = colorize(T("Mod Not Detected"), 1, 0.2, 0.2),
        ["Outdated"] = colorize(T("Mod Detected (Out of Date)"), 1, 1, 0).." - %s"
    }
    local detectedLabelTexts = {}
    for _, mod in ipairs({"SuperWoW", "UnitXP SP3", "Nampower"}) do
        detectedLabelTexts[mod] = string.format(detectedTexts[util.GetModVersionState(mod)], util.GetModVersionText(mod))
    end

    local function createModCard(yTop, height, modName, infoText, url, linkBottomY)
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

        CreateLabel(card, detectedLabelTexts[modName])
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
            :SetPoint("TOPLEFT", card, "TOPLEFT", 12, -42)
            :SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -42)

        local linkLabel = CreateLabel(card, "Link:")
            :SetFontSize(11)
            :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
            :SetJustifyH("LEFT")
            :SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, linkBottomY + 4)

        CreateLinkEditbox(card, url)
            :SetPoint("LEFT", linkLabel, "RIGHT", 8, 0)
            :SetSize(340, 22)

        return card
    end

    local yCursor = -28

    -- SuperWoW
    local superCardHeight = 266
    local superCard = createModCard(yCursor, superCardHeight, "SuperWoW",
        "SuperWoW provides the following enhancements:\n\n"..
        "• Enables tracking of many class buff and debuff timers\n"..
        "• Enhances spell casting by directly casting on targets rather than split-second target switching tricks\n"..
        "• Allows you to see accurate distance to other friendly players and NPCs\n"..
        "• Mousing over unit frames properly sets your mouseover target\n"..
        "• Shows incoming healing from players that do not have HealComm and predicts more accurate numbers\n"..
        "• Add players/mobs to a separate Focus frame (By using the Focus action bind)",
        "https://github.com/balakethelock/SuperWoW", 44)

    local toggleDivider = PTGuiTheme.CreateDivider(superCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    toggleDivider:SetPoint("BOTTOMLEFT", superCard:GetHandle(), "BOTTOMLEFT", 10, 38)
    toggleDivider:SetPoint("BOTTOMRIGHT", superCard:GetHandle(), "BOTTOMRIGHT", -10, 38)

    local mouseoverTooltip = {"Requires ClassicAPI or SuperWoW",
        "If enabled, hovering over frames will set your mouseover target"}
    local setMouseoverLabel = CreateLabel(superCard, "Set Mouseover")
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("BOTTOMLEFT", superCard, "BOTTOMLEFT", 12, 13)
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
    if not util.HasGUIDUnits() then
        setMouseoverCheckbox:Disable()
    end

    local classicTooltip = {"Use available ClassicAPI capabilities", "Changes take effect after /reload"}
    local classicCheckbox = CreateCheckbox(superCard, 36, 18)
        :SetPoint("BOTTOMRIGHT", superCard, "BOTTOMRIGHT", -12, 10)
        :ApplyTooltip(classicTooltip)
        :SetScript("OnClick", function(self)
            SetOption("UseClassicAPI", self:GetChecked() == 1)
        end)
    classicCheckbox:SetChecked(GetOption("UseClassicAPI"))
    CreateLabel(superCard, "ClassicAPI")
        :SetFontSize(11)
        :SetJustifyH("RIGHT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("RIGHT", classicCheckbox, "LEFT", -10, 0)
        :ApplyTooltip(classicTooltip)

    yCursor = yCursor - superCardHeight - 10

    -- UnitXP SP3
    local unitXPHeight = 148
    createModCard(yCursor, unitXPHeight, "UnitXP SP3",
        "UnitXP SP3 provides the following enhancements:\n\n"..
        "• Displays when units are out of line-of-sight\n"..
        "• Allows you to see more accurate distance than SuperWoW and also see distance to enemies",
        "https://codeberg.org/konaka/UnitXP_SP3/wiki", 12)

    yCursor = yCursor - unitXPHeight - 10

    -- Nampower
    local nampowerHeight = 160
    createModCard(yCursor, nampowerHeight, "Nampower",
        "Nampower v3.0+ is required by Puppeteer and provides:\n\n"..
        "• Client Spell.dbc lookup for automatic localized spell and aura resolution\n"..
        "• Spell cast queuing like in modern versions of WoW, drastically increasing casting efficiency\n"..
        "• Tracking of additional buff/debuff timers and spell resource costs",
        "https://gitea.com/avitasia/nampower", 12)

    local totalHeight = math.abs(yCursor) + nampowerHeight + 12
    scrollFrame:SetContentHeight(totalHeight)
    scrollFrame:HookScript("OnShow", function(self)
        self:FixNextUpdate()
    end)
end

function CreateTab_Customize()
    local C = PTGuiTheme.Colors
    local container = TabFrame:CreateTab("Customize")

    -- Left Column: Frame Group Settings (258px)
    local leftCard, leftStartY = CreateSectionCard(container, "Frame Group Settings")
    leftCard:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    leftCard:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
    leftCard:SetWidth(258)

    local preferredFrameOrder = {"Party", "Pets", "Raid", "Raid Pets", "Target", "Raid Mark", "Focus"}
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
            for name, group in pairs(Puppeteer.UnitFrameGroups) do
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
            end
        })
        :SetText("Party")
    FrameDropdown = frameDropdown

    yPos = yPos - 50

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
                    return
                end

                local group = Puppeteer.UnitFrameGroups[selectedFrame]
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

                gui:UpdateText()
            end
        })
        :SetTextUpdater(function(self)
            self:SetText(GetSelectedProfileName(frameDropdown:GetText()))
        end)
    StyleDropdown = styleDropdown

    yPos = yPos - 50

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
                    util.ConvertAnchor(group:GetContainer(), option)
                    PuppeteerSettings.SaveFramePositions()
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
    leftDiv:SetPoint("TOPLEFT", leftCard:GetHandle(), "TOPLEFT", leftPad, yPos - 52)
    leftDiv:SetPoint("TOPRIGHT", leftCard:GetHandle(), "TOPRIGHT", -leftPad, yPos - 52)

    local toggleLayout = NewCardRowLayout(leftCard, yPos - 64, 32, leftPad)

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

    local reloadUI = PTGuiLib.Get("button", leftCard)
        :SetPoint("BOTTOMLEFT", leftCard, "BOTTOMLEFT", leftPad, 12)
        :SetSize(fullWidth, 26)
        :SetButtonStyle("primary")
        :SetText("Reload UI")
        :OnClick(ReloadUI)

    PTGuiLib.GetText(leftCard, T("You must reload or relog for any changes to take effect!"), 10)
        :SetTextColor(1, 0.5, 0.5)
        :SetJustifyH("LEFT")
        :SetWidth(fullWidth)
        :SetPoint("BOTTOMLEFT", reloadUI, "TOPLEFT", 0, 8)

    UpdateFrameOptions()

    -- Right Column: Style Overrides (468px)
    local rightCard = PTGuiLib.Get("container", container)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
        :SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
        :SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)

    local explainerTooltip = {
        "Style Overrides",
        "Style Overrides are an inelegant, temporary measure to enable customization "..
            "of commonly requested unit frame edits. Some settings may be visually incompatible with one another. "..
            "This will be replaced in a future date with a system that is much more robust.",
        colorize(T("You must reload or relog for any changes to take effect!"), 1, 0.5, 0.5)
    }

    PTGuiLib.GetText(rightCard, "Style Overrides", 13)
        :SetFontFlags("OUTLINE")
        :SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        :SetJustifyH("LEFT")
        :SetPoint("LEFT", rightCard, "TOPLEFT", 12, -25)
        :ApplyTooltip(explainerTooltip)

    local editStyleTooltip = "The style to edit the overrides of"
    local overrideStyleDropdown = CreateDropdown(rightCard, 155)
        :SetPoint("RIGHT", rightCard, "TOPRIGHT", -12, -25)
        :SetText("Default")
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

    local rightDiv = PTGuiTheme.CreateDivider(rightCard:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    rightDiv:SetPoint("TOPLEFT", rightCard:GetHandle(), "TOPLEFT", 10, -50)
    rightDiv:SetPoint("TOPRIGHT", rightCard:GetHandle(), "TOPRIGHT", -10, -50)

    local overrideContainer = PTGuiLib.Get("scroll_frame", rightCard)
        :SetPoint("TOPLEFT", rightCard, "TOPLEFT", 4, -54)
        :SetPoint("BOTTOMRIGHT", rightCard, "BOTTOMRIGHT", -4, 4)
    StyleOverrideContainer = overrideContainer

    SetSelectedStyleOverride(PTProfileManager.DEFAULT_PROFILE_NAME)

    local rowY = -6
    local function nextRowCenterY(text)
        local rowHeight = (type(text) == "string" and string.find(text, "\n", 1, true)) and 36 or 32
        local centerY = rowY - (rowHeight / 2)
        rowY = rowY - rowHeight
        return centerY
    end

    local function addDropdown(text, tooltip, optionLoc, options)
        CreateStyleOverrideDropdown(text, tooltip, optionLoc, options, nextRowCenterY(text))
    end

    local function addSlider(text, tooltip, optionLoc, minVal, maxVal)
        CreateStyleOverrideSlider(text, tooltip, optionLoc, minVal, maxVal, nextRowCenterY(text))
    end

    local barStyles = util.ToArray(Puppeteer.BarStyles)
    table.sort(barStyles)

    addDropdown("Health Bar Color", nil, "HealthBarColor", {"Green To Red", "Green", "Class"})
    addDropdown("Health Bar Texture", nil, "HealthBarStyle", barStyles)
    addDropdown("Health Display", "What kind of text is displayed as health", "HealthDisplay", {"Health", "Health/Max Health", "% Health", "Hidden"})
    addDropdown("Missing Health Display", "What kind of text is displayed as missing health", "MissingHealthDisplay", {"-Health", "-% Health", "Hidden"})
    addDropdown("Incoming Heal Display", nil, "IncomingHealDisplay", {"Overheal", "Heal", "Hidden"})
    addDropdown("Power Bar Texture", nil, "PowerBarStyle", barStyles)
    addDropdown("Power Display", "What kind of text is displayed as power", "PowerDisplay", {"Power", "Power/Max Power", "% Power", "Hidden"})
    addDropdown("Name Text Color", "'Default' is default Blizzard yellow text", "NameText.Color", {"Class", "Default"})
    addDropdown("Show Debuff Colors On", nil, "ShowDebuffColorsOn", {"Health Bar", "Name", "Health", "Hidden"})
    addDropdown("Sort Units By", "The sorting algorithm for units in a group", "SortUnitsBy", {"ID", "Name", "Class Name"})
    addDropdown("Growth Orientation", "Vertical grows units up and down, Horizontal grows units left and right", "Orientation", {"Vertical", "Horizontal"})
    addDropdown("Split Raid Into Groups", "If enabled, raids will be split based on the groups", "SplitRaidIntoGroups", {true, false})
    addDropdown("Border Style", "The border of the group", "BorderStyle", {"Flat", "Tooltip", "Dialog Box", "Borderless"})
    addSlider("Background Opacity", "How opaque the background of the frame group is in %", "BackgroundOpacity", 0, 100)
    addSlider("Max Units In Axis", "The maximum number of units in the growth axis until it must shift down", "MaxUnitsInAxis", 1, 20)
    addSlider("Min Units X", "The minimum amount of unit space to take on the X-axis", "MinUnitsX", 0, 20)
    addSlider("Min Units Y", "The minimum amount of unit space to take on the Y-axis", "MinUnitsY", 0, 20)
    addSlider("Horizontal Spacing", "The number of pixels between units", "HorizontalSpacing", 0, 20)
    addSlider("Vertical Spacing", "The number of pixels between units", "VerticalSpacing", 0, 20)
    addSlider("Show Distance At\n(Friendly)", "How many yards to start showing friendly distance at", "ShowDistanceThreshold.Friendly", 0, 100)
    addSlider("Show Distance At\n(Hostile)", "How many yards to start showing hostile distance at", "ShowDistanceThreshold.Hostile", 0, 100)
    addSlider("Out of Range At\n(Friendly)", "How many yards to fade out friendly units", "OutOfRangeThreshold.Friendly", 0, 100)
    addSlider("Out of Range At\n(Hostile)", "How many yards to fade out hostile units", "OutOfRangeThreshold.Hostile", 0, 100)
    addSlider("Out of Range Opacity", "How opaque out of range players appear in %", "OutOfRangeOpacity", 0, 100)
    local visualIssues = colorize(T("Adjusting this value may cause visual issues!"), 1, 0.4, 0.4)
    addSlider("Unit Frame Width", {"The width of each unit frame", visualIssues}, "Width", 20, 250)
    addSlider("Health Bar Height", {"The height of the health bar", visualIssues}, "HealthBarHeight", 1, 100)
    addSlider("Power Bar Height", {"The height of the power bar", visualIssues}, "PowerBarHeight", 1, 100)
    addSlider("Aura Tracker Height", {"The height of tracked auras", visualIssues}, "AuraTracker.Height", 0, 50)

    overrideContainer:SetContentHeight(math.abs(rowY) + 10)
    overrideContainer:HookScript("OnShow", function(self)
        self:FixNextUpdate()
    end)
    PopulateStyleOverrides()
end

function UpdateFrameOptions()
    LockFrameCheckbox:SetChecked(PuppeteerSettings.IsFrameLocked(FrameDropdown:GetText()))
    HideTitleCheckbox:SetChecked(PuppeteerSettings.IsTitleHidden(FrameDropdown:GetText()))
    HideFrameCheckbox:SetChecked(PuppeteerSettings.IsFrameHidden(FrameDropdown:GetText()))
end

StyleOverrideComponents = {}

CurrentStyleOverride = nil

function CreateStyleOverrideDropdown(text, tooltip, optionLoc, options, rowCenterY)
    local C = PTGuiTheme.Colors
    local label = CreateLabel(StyleOverrideContainer, text)
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetWidth(185)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :ApplyTooltip(tooltip)
    local dropdown = CreateDropdown(StyleOverrideContainer, 220)
        :ApplyTooltip(tooltip)
    if rowCenterY then
        label:SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 10, rowCenterY)
        dropdown:SetPoint("RIGHT", StyleOverrideContainer, "TOPRIGHT", -10, rowCenterY)
    end
    dropdown:SetDynamicOptions(function(addOption, level, args)
        addOption("text", "Use Style Default",
            "initFunc", args.initFunc,
            "func", args.func)
        for _, option in ipairs(options) do
            addOption("text", tostring(option),
                "option", option,
                "initFunc", args.initFunc,
                "func", args.func)
        end
    end, {
        initFunc = function(self, gui)
            self.checked = gui:GetText() == self.text
        end,
        func = function(self, gui)
            SetStyleOverride(GetSelectedStyleOverride(), optionLoc, self.option)
            gui:UpdateText()
        end
    })
    :SetTextUpdater(function(gui)
        local value = GetStyleOverride(GetSelectedStyleOverride(), optionLoc)
        gui:SetText(value ~= nil and tostring(value) or "Use Style Default")
    end)
    StyleOverrideComponents[optionLoc] = {Updater = function()
        dropdown:UpdateText()
    end}
    return dropdown, label
end

function CreateStyleOverrideSlider(text, tooltip, optionLoc, min, max, rowCenterY)
    local C = PTGuiTheme.Colors
    local label = CreateLabel(StyleOverrideContainer, text)
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetWidth(165)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :ApplyTooltip(tooltip)
    local checkbox = CreateCheckbox(StyleOverrideContainer, 36, 18)
        :ApplyTooltip(tooltip, colorize(T("Check to override style default"), 1, 0.4, 1))
    if rowCenterY then
        label:SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 10, rowCenterY)
        checkbox:SetPoint("LEFT", StyleOverrideContainer, "TOPLEFT", 182, rowCenterY)
    end
    local slider = CreateSlider(StyleOverrideContainer, 205, 24)
    slider:SetMinMaxValues(min, max)
    slider:GetSlider():SetNumberedText()
    slider:GetSlider():HookScript("OnValueChanged", function()
        SetStyleOverride(GetSelectedStyleOverride(), optionLoc, slider:GetSlider():GetValue())
    end)
    slider:SetPoint("LEFT", checkbox, "RIGHT", 8, 0)
    slider:ApplyTooltip(tooltip)
    local function Checkbox_OnClick()
        local value = GetStyleOverride(GetSelectedStyleOverride(), optionLoc)
        if checkbox:GetChecked() then
            slider:Show()
            if value == nil then
                value = GetStyleOverride(PTProfileManager.GetDefaultProfile(CurrentStyleOverride), optionLoc)
                SetStyleOverride(GetSelectedStyleOverride(), optionLoc, value)
            end
            slider:SetValue(value)
        else
            slider:Hide()
            SetStyleOverride(GetSelectedStyleOverride(), optionLoc, nil)
        end
    end
    checkbox:SetScript("OnClick", Checkbox_OnClick)
    StyleOverrideComponents[optionLoc] = {Updater = function()
        local hasOverride = GetStyleOverride(GetSelectedStyleOverride(), optionLoc) ~= nil
        checkbox:SetChecked(hasOverride)
        Checkbox_OnClick()
    end}
    return checkbox, slider, label
end

function GetSelectedStyleOverride()
    return PTOptions.StyleOverrides[CurrentStyleOverride]
end

function SetSelectedStyleOverride(style)
    CurrentStyleOverride = style
    if not PTOptions.StyleOverrides[CurrentStyleOverride] then
        PTOptions.StyleOverrides[CurrentStyleOverride] = {}
    end
    StyleOverrideDropdown:SetText(style)
    PopulateStyleOverrides()
end

function PopulateStyleOverrides()
    for _, component in pairs(StyleOverrideComponents) do
        component.Updater()
    end
end

function TraverseOverride(style, location)
    local path = util.SplitString(location, ".")
    local currentTable = style
    for i = 1, table.getn(path) - 1 do
        if not currentTable[path[i]] then
            currentTable[path[i]] = {}
        end
        currentTable = currentTable[path[i]]
    end
    return currentTable, path[table.getn(path)]
end

function GetStyleOverride(style, location)
    local optionTable, location = TraverseOverride(style, location)
    return optionTable[location]
end

function SetStyleOverride(style, location, value)
    local optionTable, location = TraverseOverride(style, location)
    optionTable[location] = value
end

function CreateTab_About()
    local C = PTGuiTheme.Colors
    local container = TabFrame:CreateTab("About")

    local card, bodyTopY = CreateSectionCard(container, "Puppeteer")
    card:SetSize(520, 370)
    card:SetPoint("CENTER", container, "CENTER", 0, 0)

    PTGuiLib.GetText(card,
            T("Puppeteer Version ")..Puppeteer.VERSION..
            "\n\n"..T("Puppeteer Author: OldManAlpha").."\n"..T("Turtle Nordanaar IGN: Oldmana, Lowall, Jmdruid")..
            "\n\n"..T("HealersMate Original Author: i2ichardt").."\nEmail: rj299@yahoo.com"..
            "\n\n"..T("Additional Contributors")..
            "\n"..T("Turtle WoW Community: Answers to addon development questions")..
            "\n"..T("Shagu: Utility functions & providing a wealth of research material")..
            "\n"..T("ChatGPT: Utility functions"),
            11)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetJustifyH("CENTER")
        :SetWidth(480)
        :SetPoint("TOP", card, "TOP", 0, bodyTopY - 6)

    local footerDiv = PTGuiTheme.CreateDivider(card:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
    footerDiv:SetPoint("BOTTOMLEFT", card:GetHandle(), "BOTTOMLEFT", 20, 74)
    footerDiv:SetPoint("BOTTOMRIGHT", card:GetHandle(), "BOTTOMRIGHT", -20, 74)

    PTGuiLib.GetText(card, "Check For Updates, Report Issues, Make Suggestions:", 11)
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
        :SetJustifyH("CENTER")
        :SetPoint("BOTTOM", card, "BOTTOM", 0, 48)

    CreateLinkEditbox(card, "https://github.com/OldManAlpha/Puppeteer")
        :SetPoint("BOTTOM", card, "BOTTOM", 0, 16)
        :SetSize(360, 24)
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
            :SetPoint("TOPLEFT", card, "TOPLEFT", 12, -10)

        local dividerY = -32
        if subtitleText then
            CreateLabel(card, subtitleText)
                :SetFontSize(10)
                :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
                :SetJustifyH("LEFT")
                :SetPoint("TOPLEFT", card, "TOPLEFT", 12, -28)
                :SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -28)
            dividerY = -58
        end

        local divider = PTGuiTheme.CreateDivider(card:GetHandle(), "HORIZONTAL", 1, C.BORDER_SUBTLE)
        divider:SetPoint("TOPLEFT", card:GetHandle(), "TOPLEFT", 10, dividerY)
        divider:SetPoint("TOPRIGHT", card:GetHandle(), "TOPRIGHT", -10, dividerY)
        bodyTopY = dividerY - 10
    end

    return card, bodyTopY
end

function NewCardRowLayout(card, startY, rowHeight, padX)
    local layout = {
        y = startY or -12,
        rowHeight = rowHeight or 32,
        padX = padX or 12
    }
    function layout:nextCenterY(customHeight)
        local h = customHeight or self.rowHeight
        local cy = self.y - (h / 2)
        self.y = self.y - h
        return cy
    end
    function layout:addGap(gap)
        self.y = self.y - (gap or 8)
    end
    function layout:addDivider()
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
            return checkbox, label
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
            return dropdown, label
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
            return slider, label
        end,
        ["subHeader"] = function(self, text)
            rowLayout:addDivider()
            local cy = rowLayout:nextCenterY(22)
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
        :SetScript("OnTextChanged", function(self)
            self:SetText(site)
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
