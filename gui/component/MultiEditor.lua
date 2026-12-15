PTMultiEditor = PTGuiComponent:Extend("puppeteer_multi_editor")

function PTMultiEditor:New()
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
        :SetText("Edit Multi Binding")
    obj:AddComponent("title", title)

    local toolbar = PTGuiLib.Get("container", frame)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLBAR)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -42)
        :SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -42)
        :SetHeight(40)

    local titleTooltip = {"The title of the Multi-menu, leave blank for no title",
        "If there's no custom tooltip text set, this title will be", "used in the spells tooltip"}
    local titleLabel = PTGuiLib.GetText(toolbar, "Menu Title", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", toolbar, "LEFT", 10, 0)
        :ApplyTooltip(titleTooltip)
    local titleEditbox = PTGuiLib.Get("editbox", toolbar)
        :SetPoint("LEFT", titleLabel, "RIGHT", 6, 0)
        :SetSize(145, 24)
        :ApplyTooltip(titleTooltip)
        :SetScript("OnTextChanged", function(self)
            if not obj.Binding or not obj.Binding.Data then
                return
            end
            obj.Binding.Data.Title = self:GetText() ~= "" and self:GetText() or nil
        end)
    obj:AddComponent("TitleEditbox", titleEditbox)

    local titleColorTooltip = "Use a custom color for the title"
    local titleColorLabel = PTGuiLib.GetText(toolbar, "Title Color", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", titleEditbox, "RIGHT", 14, 0)
        :ApplyTooltip(titleColorTooltip)
    local titleColorCheckbox = PTGuiLib.Get("checkbox", toolbar)
        :SetPoint("LEFT", titleColorLabel, "RIGHT", 6, 0)
        :SetSize(36, 18)
        :ApplyTooltip(titleColorTooltip)
        :OnClick(function(self)
            if self:GetChecked() then
                local color = Puppeteer.BindTypeTooltipColors[obj.Binding.Type]
                obj:GetTitleColorSelect():SetColorRGB(color[1], color[2], color[3])
                obj.Binding.Data.TitleColor = {color[1], color[2], color[3]}
            else
                obj.Binding.Data.TitleColor = nil
            end
            obj:UpdateTitleTextColor()
        end)
    obj:AddComponent("TitleColorCheckbox", titleColorCheckbox)
    local titleColorSelect = PTGuiLib.Get("color_select", toolbar)
        :SetPoint("LEFT", titleColorCheckbox, "RIGHT", 6, 0)
        :SetSize(28, 18)
        :SetColorSelectHandler(function(self)
            obj.Binding.Data.TitleColor = self:GetColor()
        end)
    obj:AddComponent("TitleColorSelect", titleColorSelect)

    local multiKeepOpenTooltip = {"If enabled, the Multi-menu will stay open after clicking a binding",
        "It will still close if a different menu is triggered"}
    local multiKeepOpenCheckbox = PTGuiLib.Get("checkbox", toolbar)
        :SetPoint("RIGHT", toolbar, "RIGHT", -10, 0)
        :SetSize(36, 18)
        :ApplyTooltip(multiKeepOpenTooltip)
        :OnClick(function(self)
            if self:GetChecked() then
                obj.Binding.Data.KeepOpen = true
            else
                obj.Binding.Data.KeepOpen = nil
            end
        end)
    obj:AddComponent("KeepOpenCheckbox", multiKeepOpenCheckbox)
    PTGuiLib.GetText(toolbar, "Keep Open", 11)
        :SetJustifyH("RIGHT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("RIGHT", multiKeepOpenCheckbox, "LEFT", -6, 0)
        :ApplyTooltip(multiKeepOpenTooltip)

    local interface = PTGuiLib.Get("puppeteer_spell_bind_interface", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -90)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 48)
        :SetLeftLabel("Controls")
    obj:AddComponent("BindInterface", interface)

    local add = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 12)
        :SetSize(160, 26)
        :SetText("Add Binding")
        :OnClick(function()
            if table.getn(interface.Bindings) >= 20 then
                Puppeteer.Info("Cannot add any more bindings!")
                return
            end
            local binding = {}
            table.insert(interface.Bindings, binding)
            local line = interface:AddSpellLine()
            line:SetMode(PTSpellLine.MODE_ORDERED)
            line:SetBinding(binding)
            interface:UpdateLinePositions()
        end)

    local done = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
        :SetSize(160, 26)
        :SetButtonStyle("primary")
        :SetText("Done")
        :OnClick(function()
            obj:Dispose()
        end)
    return obj
end

function PTMultiEditor:OnAcquire()
    self.super.OnAcquire(self)
    self:SetSize(540, 430)
    self:GetBindInterface():GetScrollFrame():FixNextUpdate()
    PTUtil.RunLater(function()
        self:GetBindInterface():UpdateLineWidths()
    end)
end

function PTMultiEditor:OnDispose()
    self.super.OnDispose(self)
    self:GetBindInterface():ClearSpellLines()
end

PTMultiEditor:CreateGetter("BindInterface")
PTMultiEditor:CreateGetter("TitleEditbox")
PTMultiEditor:CreateGetter("TitleColorCheckbox")
PTMultiEditor:CreateGetter("TitleColorSelect")
PTMultiEditor:CreateGetter("KeepOpenCheckbox")

PTMultiEditor.UpdateTitleTextColor = PTGuiUtil.CreateColorUpdater(
    PTMultiEditor.GetTitleColorCheckbox,
    PTMultiEditor.GetTitleColorSelect,
    function(self) return self.Binding.Data.TitleColor end)

function PTMultiEditor:SetBinding(multiBinding)
    self.Binding = multiBinding
    local interface = self:GetBindInterface()
    if not multiBinding.Data then
        multiBinding.Data = {Bindings = {}}
    end
    interface:SetBindings(multiBinding.Data.Bindings)
    for i, binding in ipairs(multiBinding.Data.Bindings) do
        local line = interface:AddSpellLine(i, "")
        line:SetMode(PTSpellLine.MODE_ORDERED)
        line:SetBinding(binding)
    end
    self:GetTitleEditbox():SetText(multiBinding.Data.Title or "")
    self:UpdateTitleTextColor()
    self:GetKeepOpenCheckbox():SetChecked(multiBinding.Data.KeepOpen)
end

PTGuiLib.RegisterComponent(PTMultiEditor)
