PTSpellBindInterface = PTGuiComponent:Extend("puppeteer_spell_bind_interface")

function PTSpellBindInterface:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName())
    obj:SetHandle(frame)
    obj:SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)

    local C = PTGuiTheme.Colors

    local headerBg = frame:CreateTexture(nil, "BACKGROUND")
    headerBg:SetTexture(PTGuiTheme.WHITE8X8)
    headerBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    headerBg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    headerBg:SetHeight(26)
    headerBg:SetVertexColor(C.BG_TOOLBAR[1], C.BG_TOOLBAR[2], C.BG_TOOLBAR[3], C.BG_TOOLBAR[4] or 0.96)

    local headerDivider = PTGuiTheme.CreateDivider(frame, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    headerDivider:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -27)
    headerDivider:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -27)

    local buttonLabel = PTGuiLib.Get("text", frame)
        :SetText("Button")
        :SetSize(88, 26)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
    local typeLabel = PTGuiLib.Get("text", frame)
        :SetText("Type")
        :SetSize(90, 26)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 102, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
    local bindingLabel = PTGuiLib.Get("text", frame)
        :SetText("Binding")
        :SetSize(200, 26)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 198, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])

    local bindingScrollFrame = PTGuiLib.Get("scroll_frame", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -28)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    bindingScrollFrame:HookScript("OnSizeChanged", function()
        obj:UpdateLineWidths()
    end)
    bindingScrollFrame:HookScript("OnShow", function()
        bindingScrollFrame:FixNextUpdate()
        PTUtil.RunLater(function()
            obj:UpdateLineWidths()
        end)
    end)

    obj:AddComponent("ScrollFrame", bindingScrollFrame)
    obj:AddComponent("LeftLabel", buttonLabel)

    obj.Lines = {}
    obj.LineMap = {}

    return obj
end

function PTSpellBindInterface:OnAcquire()
    self.super.OnAcquire(self)
    self:GetScrollFrame():FixNextUpdate()
    PTUtil.RunLater(function()
        self:UpdateLineWidths()
    end)
end

function PTSpellBindInterface:OnDispose()
    self:ClearSpellLines()
    self.super.OnDispose(self)
end

PTSpellBindInterface:CreateGetter("ScrollFrame")
PTSpellBindInterface:CreateGetter("LeftLabel")

function PTSpellBindInterface:SetLeftLabel(text)
    self:GetLeftLabel():SetText(text)
    return self
end

function PTSpellBindInterface:GetLineWidth()
    local scrollFrame = self:GetScrollFrame()
    local containerWidth = scrollFrame:GetContainer():GetWidth() or 0
    if containerWidth <= 0 then
        local sfWidth = scrollFrame:GetWidth() or 0
        if sfWidth > 0 then
            containerWidth = sfWidth - PTGuiScrollFrame.SCROLLBAR_PADDING
        end
    end
    return math.max(containerWidth - 10, 320)
end

function PTSpellBindInterface:UpdateLineWidths()
    local lineWidth = self:GetLineWidth()
    for _, line in ipairs(self.Lines) do
        line:SetWidth(lineWidth)
    end
end

function PTSpellBindInterface:SetBindings(bindings)
    self.Bindings = bindings
    for id, line in pairs(self.LineMap) do
        line:SetBinding(bindings[id])
    end
end

function PTSpellBindInterface:GetSpellLine(id)
    return self.LineMap[id]
end

function PTSpellBindInterface:SwapIndexes(index1, index2)
    self.Lines[index1], self.Lines[index2] = self.Lines[index2], self.Lines[index1]
    self.Bindings[index1], self.Bindings[index2] = self.Bindings[index2], self.Bindings[index1]
    self:UpdateLinePositions()
end

function PTSpellBindInterface:AddSpellLine(id, label)
    local line = PTGuiLib.Get("puppeteer_spell_line", self:GetScrollFrame())
        :SetSize(self:GetLineWidth(), 26)
        :SetLabel(label)
        :SetControlHandler(self)

    table.insert(self.Lines, line)
    if id then
        self.LineMap[id] = line
    end

    self:UpdateLinePositions()
    return line
end

function PTSpellBindInterface:RemoveSpellLineByID(id, noDispose)
    local line = self.LineMap[id]
    self.LineMap[id] = nil
    PTUtil.RemoveElement(self.Lines, line)
    if not noDispose then
        line:Dispose()
    end

    self:UpdateLinePositions()
end

function PTSpellBindInterface:RemoveSpellLine(line)
    for id, l in pairs(self.LineMap) do
        if line == l then
            self.LineMap[id] = nil
        end
    end
    PTUtil.RemoveElement(self.Lines, line)
    line:Dispose()

    self:UpdateLinePositions()
end

function PTSpellBindInterface:ClearSpellLines()
    for _, line in ipairs(self.Lines) do
        line:Dispose()
    end
    PTUtil.ClearTable(self.Lines)
    PTUtil.ClearTable(self.LineMap)
    self:GetScrollFrame():SetContentHeight(0)
end

function PTSpellBindInterface:UpdateLinePositions()
    local INTERVAL = 30
    local lineWidth = self:GetLineWidth()
    for i, line in ipairs(self.Lines) do
        line:ClearAllPoints()
        line:SetWidth(lineWidth)
        line:SetPoint("TOPLEFT", self:GetScrollFrame(), "TOPLEFT", 5, -5 - (INTERVAL * (i - 1)))
    end
    local count = table.getn(self.Lines)
    self:GetScrollFrame():SetContentHeight(count * INTERVAL + 10)
end

-- Control handler functions

function PTSpellBindInterface:OnLineDelete(line)
    local index = PTUtil.IndexOf(self.Lines, line)
    self:RemoveSpellLine(line)
    table.remove(self.Bindings, index)
end

function PTSpellBindInterface:OnLineUp(line)
    local index = PTUtil.IndexOf(self.Lines, line)
    if IsShiftKeyDown() then
        for i = index, 2, -1 do
            self:SwapIndexes(i, i - 1)
        end
    elseif index > 1 and table.getn(self.Lines) > 1 then
        self:SwapIndexes(index, index - 1)
    end
end

function PTSpellBindInterface:OnLineDown(line)
    local index = PTUtil.IndexOf(self.Lines, line)
    local lineCount = table.getn(self.Lines)
    if IsShiftKeyDown() then
        for i = index, lineCount - 1 do
            self:SwapIndexes(i, i + 1)
        end
    elseif index < lineCount then
        self:SwapIndexes(index, index + 1)
    end
end

-- End of control handler functions

PTGuiLib.RegisterComponent(PTSpellBindInterface)
