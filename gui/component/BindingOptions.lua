PTBindingOptions = PTGuiComponent:Extend("puppeteer_binding_options")
local T = PTLocale.T

function PTBindingOptions:New()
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
        :SetText("Binding Options")
    obj:AddComponent("title", title)

    local padX = 16
    local yPos = -54
    local rowStep = 36

    local tooltipTypeTooltip = "What type of text to show in the tooltip"
    local tooltipTypeLabel = PTGuiLib.GetText(frame, "Tooltip Text", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
        :ApplyTooltip(tooltipTypeTooltip)
    local tooltipTypeDropdown = PTGuiLib.Get("dropdown", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetWidth(180)
        :ApplyTooltip(tooltipTypeTooltip)
    obj:AddComponent("TooltipTypeDropdown", tooltipTypeDropdown)
    local initFunc = function(self, gui)
        self.checked = self.text == gui:GetText()
    end
    local func = function(self)
        obj.Binding.Tooltip.Type = self.type
        obj.Binding.Tooltip.Data = nil
        obj:UpdateTooltipType()
    end
    tooltipTypeDropdown:SetOptions({
        {
            text = "Default",
            type = "DEFAULT",
            initFunc = initFunc,
            func = func
        },
        {
            text = "Custom Text",
            type = "CUSTOM",
            initFunc = initFunc,
            func = func
        }
    })

    yPos = yPos - rowStep

    local tooltipCustomTextTooltip = "The text shown in the tooltip"
    local tooltipTextLabel = PTGuiLib.GetText(frame, "Custom Text", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
        :ApplyTooltip(tooltipCustomTextTooltip)
    obj:AddComponent("TooltipTextLabel", tooltipTextLabel)
    local tooltipTextEditbox = PTGuiLib.Get("editbox", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetSize(180, 24)
        :ApplyTooltip(tooltipCustomTextTooltip)
        :SetScript("OnTextChanged", function(self)
            if not obj.Binding then
                return
            end
            obj.Binding.Tooltip.Data = self:GetText() ~= "" and self:GetText() or nil
        end)
    obj:AddComponent("TooltipTextEditbox", tooltipTextEditbox)

    yPos = yPos - rowStep

    local textColorTooltip = "Use a custom color for this binding in the tooltip"
    local tooltipColorLabel = PTGuiLib.GetText(frame, "Custom Text Color", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
        :ApplyTooltip(textColorTooltip)
    local colorSelect = PTGuiLib.Get("color_select", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetSize(34, 20)
        :SetColorSelectHandler(function(colorSelect)
            local r, g, b = colorSelect:GetColorRGB()
            obj.Binding.Tooltip.TextColor = {r, g, b}
        end)
    obj:AddComponent("TooltipColorSelect", colorSelect)
    local tooltipColorCheckbox = PTGuiLib.Get("checkbox", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -(padX + 44), yPos)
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

    yPos = yPos - rowStep

    local targetWhileCastingTooltip = {"Target the unit while this binding runs",
            "Note that these binding types override this rule:",
            "Spell - Always targets unless using SuperWoW",
            "Action - Never targets unless specified by action",
            "Item - Always targets",
            "Multi - Never targets"}
    local targetWhileCastingLabel = PTGuiLib.GetText(frame, "Target While Casting", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
        :ApplyTooltip(targetWhileCastingTooltip)
    local targetWhileCastingDropdown = PTGuiLib.Get("dropdown", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetWidth(180)
        :ApplyTooltip(targetWhileCastingTooltip)
    obj:AddComponent("TargetWhileCastingDropdown", targetWhileCastingDropdown)

    yPos = yPos - rowStep

    local targetAfterCastingTooltip = "Target the unit after this binding runs"
    local targetAfterCastingLabel = PTGuiLib.GetText(frame, "Target After Casting", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
        :ApplyTooltip(targetAfterCastingTooltip)
    local targetAfterCastingDropdown = PTGuiLib.Get("dropdown", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetWidth(180)
        :ApplyTooltip(targetAfterCastingTooltip)
    obj:AddComponent("TargetAfterCastingDropdown", targetAfterCastingDropdown)

    local footerDivider = PTGuiTheme.CreateDivider(frame, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    footerDivider:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 50)
    footerDivider:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 50)

    local copy = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 14)
        :SetSize(115, 24)
        :SetText("Copy")
        :ApplyTooltip("Copy this binding in its current state to the clipboard")
        :OnClick(function()
            Puppeteer.SetBindingClipboard(obj.Binding)
            obj:GetPasteButton():SetEnabled(true)
            PlaySound("igSpellBookOpen")
        end)
    obj:AddComponent("CopyButton", copy)

    local paste = PTGuiLib.Get("button", frame)
        :SetPoint("LEFT", copy, "RIGHT", 8, 0)
        :SetSize(115, 24)
        :SetText("Paste")
        :ApplyTooltip("Overwrite this binding with your clipboard")
        :SetEnabled(false)
        :OnClick(function()
            local binding = obj.Binding
            PTUtil.ClearTable(binding)
            for k, v in pairs(Puppeteer.GetBindingClipboard()) do
                binding[k] = v
            end
            PlaySound("igSpellBookClose")
            obj:Dispose()
        end)
    obj:AddComponent("PasteButton", paste)

    local done = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 14)
        :SetSize(130, 24)
        :SetButtonStyle("primary")
        :SetText("Done")
        :OnClick(function()
            Puppeteer.PruneBinding(obj.Binding)
            obj:Dispose()
        end)
    obj:AddComponent("DoneButton", done)
    return obj
end

function PTBindingOptions:OnAcquire()
    self.super.OnAcquire(self)
    self:SetSize(420, 310)
    local populateDropdown = function(dropdown, settingName)
        local initFunc = function(option)
            option.checked = self.Binding[settingName] == option.setting
        end
        local func = function(option, gui)
            gui:SetText(option.text)
            self.Binding[settingName] = option.setting
        end
        dropdown:SetTextUpdater(function(gui)
            gui:SetTextBy("setting", self.Binding[settingName])
        end, true)
        dropdown:SetOptions({
            {
                text = string.format(T("Use Default (%s)"), PTOptions[settingName] and T("Yes") or T("No")),
                setting = nil,
                initFunc = initFunc,
                func = func
            },
            {
                text = "Yes",
                setting = true,
                initFunc = initFunc,
                func = func
            },
            {
                text = "No",
                setting = false,
                initFunc = initFunc,
                func = func
            }
        })
    end
    populateDropdown(self:GetTargetWhileCastingDropdown(), "TargetWhileCasting")
    populateDropdown(self:GetTargetAfterCastingDropdown(), "TargetAfterCasting")

    self:GetPasteButton():SetEnabled(Puppeteer.HasBindingClipboard())
end

function PTBindingOptions:OnDispose()
    self.super.OnDispose(self)
    self.Binding = nil
end

PTBindingOptions:CreateGetter("TooltipTypeDropdown")
PTBindingOptions:CreateGetter("TooltipTextLabel")
PTBindingOptions:CreateGetter("TooltipTextEditbox")
PTBindingOptions:CreateGetter("TooltipColorCheckbox")
PTBindingOptions:CreateGetter("TooltipColorSelect")
PTBindingOptions:CreateGetter("TargetWhileCastingDropdown")
PTBindingOptions:CreateGetter("TargetAfterCastingDropdown")
PTBindingOptions:CreateGetter("CopyButton")
PTBindingOptions:CreateGetter("PasteButton")

function PTBindingOptions:UpdateTooltipType()
    local type = self.Binding and self.Binding.Tooltip.Type or "DEFAULT"
    if type == "DEFAULT" then
        self:GetTooltipTextLabel():Hide()
        self:GetTooltipTextEditbox():Hide()
    elseif type == "CUSTOM" then
        self:GetTooltipTextLabel():Show()
        self:GetTooltipTextEditbox():Show()
        self:GetTooltipTextEditbox():SetText(self.Binding.Tooltip.Data or "")
    end
    self:GetTooltipTypeDropdown():SetTextBy("type", type)
end

PTBindingOptions.UpdateTooltipTextColor = PTGuiUtil.CreateColorUpdater(
    PTBindingOptions.GetTooltipColorCheckbox,
    PTBindingOptions.GetTooltipColorSelect,
    function(self) return self.Binding and self.Binding.Tooltip.TextColor end)

function PTBindingOptions:SetBinding(binding)
    self.Binding = binding
    if not binding.Tooltip then
        binding.Tooltip = {}
    end
    self:GetTargetWhileCastingDropdown():UpdateText()
    self:GetTargetAfterCastingDropdown():UpdateText()
    self:UpdateTooltipType()
    self:UpdateTooltipTextColor()
end

PTGuiLib.RegisterComponent(PTBindingOptions)
