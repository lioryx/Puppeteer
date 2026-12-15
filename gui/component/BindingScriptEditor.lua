PTBindingScriptEditor = PTGuiComponent:Extend("puppeteer_binding_script_editor")
local colorize = PTUtil.Colorize

function PTBindingScriptEditor:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName())
    frame:EnableMouse(true)
    obj:SetHandle(frame)
    obj:SetSimpleBackground(PTGuiComponent.BACKGROUND_DIALOG)

    local C = PTGuiTheme.Colors

    local title = PTGuiLib.Get("title", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
        :SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
        :SetHeight(32)
        :SetText("Edit Binding Script")
    obj:AddComponent("Title", title)

    local optionsBar = PTGuiLib.Get("container", frame)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLBAR)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -42)
        :SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -42)
        :SetHeight(38)

    local customTextTooltip = "The text shown in the spells tooltip for this binding"
    local name = PTGuiLib.GetText(optionsBar, "Custom Tooltip Text", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", optionsBar, "LEFT", 10, 0)
        :ApplyTooltip(customTextTooltip)
    local nameEditbox = PTGuiLib.Get("editbox", optionsBar)
        :SetPoint("LEFT", name, "RIGHT", 8, 0)
        :SetSize(155, 24)
        :ApplyTooltip(customTextTooltip)
        :SetScript("OnTextChanged", function(self)
            if not obj.Binding then
                return
            end
            obj.Binding.Tooltip.Data = self:GetText() ~= "" and self:GetText() or nil
            obj.Binding.Tooltip.Type = obj.Binding.Tooltip.Data and "CUSTOM" or "DEFAULT"
        end)
    obj:AddComponent("TooltipTextEditbox", nameEditbox)

    local textColorTooltip = "Use a custom color for this binding in the tooltip"
    local colorSelect = PTGuiLib.Get("color_select", optionsBar)
        :SetPoint("RIGHT", optionsBar, "RIGHT", -10, 0)
        :SetSize(28, 18)
        :SetColorSelectHandler(function(colorSelect)
            local r, g, b = colorSelect:GetColorRGB()
            obj.Binding.Tooltip.TextColor = {r, g, b}
        end)
    obj:AddComponent("TooltipColorSelect", colorSelect)
    local tooltipColorCheckbox = PTGuiLib.Get("checkbox", optionsBar)
        :SetPoint("RIGHT", optionsBar, "RIGHT", -44, 0)
        :SetSize(36, 18)
        :ApplyTooltip(textColorTooltip)
        :OnClick(function(self)
            if self:GetChecked() then
                local color = Puppeteer.BindTypeTooltipColors[obj.Binding.Type]
                obj:GetTooltipColorSelect():SetColorRGB(color[1], color[2], color[3])
                obj.Binding.Tooltip.TextColor = {color[1], color[2], color[3]}
            else
                obj.Binding.Tooltip.TextColor = nil
            end
            obj:UpdateTooltipTextColor()
        end)
    obj:AddComponent("TooltipColorCheckbox", tooltipColorCheckbox)
    PTGuiLib.GetText(optionsBar, "Custom Text Color", 11)
        :SetJustifyH("RIGHT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("RIGHT", tooltipColorCheckbox, "LEFT", -8, 0)
        :ApplyTooltip(textColorTooltip)

    local varsBar = PTGuiLib.Get("container", frame)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -86)
        :SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -86)
        :SetHeight(44)

    PTGuiLib.GetText(varsBar, "Predefined local variables (hover for more info):", 10)
        :SetPoint("TOPLEFT", varsBar, "TOPLEFT", 10, -5)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])

    local local1 = PTGuiLib.GetText(varsBar, "unit", 11)
        :SetTextColor(0.4, 1, 0.4)
        :SetPoint("TOPLEFT", varsBar, "TOPLEFT", 10, -23)
        :SetJustifyH("LEFT")
        :ApplyTooltip("The unit being clicked", "This will be resolved to a GUID if clicking on a focus")
    local local2 = PTGuiLib.GetText(varsBar, "unresolvedUnit", 11)
        :SetTextColor(0.4, 1, 0.4)
        :SetPoint("LEFT", local1, "RIGHT", 20, 0)
        :SetJustifyH("LEFT")
        :ApplyTooltip("The unresolved unit being clicked",
            "If a focus is being clicked, this will be a phony", "unit, such as 'focus1'")
    local local3 = PTGuiLib.GetText(varsBar, "unitData", 11)
        :SetTextColor(0.4, 1, 0.4)
        :SetPoint("LEFT", local2, "RIGHT", 20, 0)
        :SetJustifyH("LEFT")
        :ApplyTooltip("Cache stored by Puppeteer about the unit",
            "Some useful APIs:",
            "unitData:HasBuff(buffName) -- Returns true if the unit has buffName",
            "unitData:HasDebuff(debuffName) -- Returns true if the unit has debuffName",
            "unitData:HasDebuffType(typeName) -- Returns true if the unit has the debuff type(such as \"Magic\")",
            "unitData:GetAuraTimeRemaining(auraName) -- Returns the time remaining on an aura, or nil if unknown(SuperWoW required)")
    local local4 = PTGuiLib.GetText(varsBar, "unitFrame", 11)
        :SetTextColor(0.4, 1, 0.4)
        :SetPoint("LEFT", local3, "RIGHT", 20, 0)
        :SetJustifyH("LEFT")
        :ApplyTooltip("The PTUnitFrame instance that was clicked")

    local editbox = PTGuiLib.Get("multi_line_editbox", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -138)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 48)
        :SetScript("OnTabPressed", function(self)
            self:GetHandle():Insert("  ")
        end)
    editbox:GetScrollFrame():SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
    obj:AddComponent("Editbox", editbox)

    local cancelButton = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 12)
        :SetSize(150, 26)
        :SetText("Cancel")
        :OnClick(function()
            obj.Callback(false)
        end, true)

    local saveButton = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
        :SetSize(150, 26)
        :SetButtonStyle("primary")
        :SetText("Save")
        :OnClick(function()
            obj.Callback(true, editbox:GetText(), nameEditbox:GetText())
        end, true)
    return obj
end

function PTBindingScriptEditor:OnAcquire()
    self.super.OnAcquire(self)
    self:GetEditbox():SetText("")
    self:GetEditbox():GetScrollFrame():FixNextUpdate()
    self:SetSize(540, 440)
end

function PTBindingScriptEditor:OnDispose()
    self.super.OnDispose(self)
end

PTBindingScriptEditor:CreateGetter("Editbox")
PTBindingScriptEditor:CreateGetter("TooltipTextEditbox")
PTBindingScriptEditor:CreateGetter("TooltipColorCheckbox")
PTBindingScriptEditor:CreateGetter("TooltipColorSelect")

PTBindingScriptEditor.UpdateTooltipTextColor = PTGuiUtil.CreateColorUpdater(
    PTBindingScriptEditor.GetTooltipColorCheckbox,
    PTBindingScriptEditor.GetTooltipColorSelect,
    function(self) return self.Binding and self.Binding.Tooltip.TextColor end)

function PTBindingScriptEditor:SetCallback(func)
    self.Callback = func
    return self
end

function PTBindingScriptEditor:SetBinding(binding)
    self.Binding = binding
    if not binding.Tooltip then
        binding.Tooltip = {}
    end
    self:GetEditbox():SetText(binding.Data or "")
    self:UpdateTooltipTextColor()
    self:GetTooltipTextEditbox():SetText(binding.Tooltip.Type == "CUSTOM" and binding.Tooltip.Data or "")
    return self
end

PTGuiLib.RegisterComponent(PTBindingScriptEditor)
