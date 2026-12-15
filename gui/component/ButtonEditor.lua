PTButtonEditor = PTGuiComponent:Extend("puppeteer_button_editor")
local util = PTUtil
local RotateTexture = util.RotateTexture

function PTButtonEditor:New()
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
        :SetText("Edit Buttons")
    obj:AddComponent("Title", title)

    local listCard = PTGuiLib.Get("container", frame)
        :SetSimpleBackground(PTGuiComponent.BACKGROUND_TOOLTIP)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -42)
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 102)
    obj:AddComponent("ListCard", listCard)

    local listHandle = listCard:GetHandle()
    local headerBg = listHandle:CreateTexture(nil, "BACKGROUND")
    headerBg:SetTexture(PTGuiTheme.WHITE8X8)
    headerBg:SetPoint("TOPLEFT", listHandle, "TOPLEFT", 1, -1)
    headerBg:SetPoint("TOPRIGHT", listHandle, "TOPRIGHT", -1, -1)
    headerBg:SetHeight(26)
    headerBg:SetVertexColor(C.BG_TOOLBAR[1], C.BG_TOOLBAR[2], C.BG_TOOLBAR[3], C.BG_TOOLBAR[4] or 0.96)

    local headerDivider = PTGuiTheme.CreateDivider(listHandle, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    headerDivider:SetPoint("TOPLEFT", listHandle, "TOPLEFT", 1, -27)
    headerDivider:SetPoint("TOPRIGHT", listHandle, "TOPRIGHT", -1, -27)

    PTGuiLib.Get("text", listCard)
        :SetText("Controls")
        :SetSize(78, 26)
        :SetPoint("TOPLEFT", listHandle, "TOPLEFT", 10, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
    PTGuiLib.Get("text", listCard)
        :SetText("Button ID")
        :SetSize(110, 26)
        :SetPoint("TOPLEFT", listHandle, "TOPLEFT", 92, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
    PTGuiLib.Get("text", listCard)
        :SetText("Custom Name")
        :SetSize(175, 26)
        :SetPoint("TOPLEFT", listHandle, "TOPLEFT", 208, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])
    PTGuiLib.Get("text", listCard)
        :SetText("Show Unbound")
        :SetSize(96, 26)
        :SetPoint("TOPRIGHT", listHandle, "TOPRIGHT", -18, -1)
        :SetFontSize(11)
        :SetFontFlags("OUTLINE")
        :SetJustifyH("CENTER")
        :SetJustifyV("MIDDLE")
        :SetTextColor(C.TEXT_MUTED[1], C.TEXT_MUTED[2], C.TEXT_MUTED[3])

    local scrollFrame = PTGuiLib.Get("scroll_frame", listCard)
        :SetPoint("TOPLEFT", listHandle, "TOPLEFT", 2, -28)
        :SetPoint("BOTTOMRIGHT", listHandle, "BOTTOMRIGHT", -2, 2)
    scrollFrame:HookScript("OnSizeChanged", function()
        obj:UpdateLineWidths()
    end)
    obj:AddComponent("ScrollFrame", scrollFrame)

    local done = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOM", frame, "BOTTOM", 0, 12)
        :SetText("Done")
        :SetSize(160, 26)
        :SetButtonStyle("primary")
        :OnClick(function()
            local Buttons = PTOptions.Buttons
            local buttonInfo = PTOptions.ButtonInfo
            PTUtil.ClearTable(Buttons)
            for _, line in ipairs(obj.Lines) do
                local button = line.Button
                table.insert(Buttons, button)
                if not buttonInfo[button] then
                    buttonInfo[button] = {}
                end
                local info = buttonInfo[button]
                info.Name = line:GetCustomButtonName()
                info.ShowUnbound = line:IsUnboundShown()
            end
            PTSettingsGui.ReloadBindingLines()
            PTSettingsGui.UpdateBindingsInterface()
            Puppeteer.InitBindingDisplayCache()
            Puppeteer.InitOverrideBindingsMapping()
            obj:Dispose()
            PTSettingsGui.PopOverlayFrame()
        end)

    local addButton = PTGuiLib.Get("button", frame)
        :SetPoint("BOTTOM", done, "TOP", 0, 8)
        :SetSize(320, 46)
        :SetText("Add a Button")
        :OnClick(function(self)
            if not obj.AddMode then
                obj:SetAddMode(true)
            end
        end)

    addButton:HookScript("OnMouseUp", function(self)
        if not obj.AddMode then
            return
        end
        if not obj:ContainsButton(arg1) then
            obj:AddButtonLine(arg1, arg1)
            PlaySound("igSpellBookOpen")
        end
        obj:SetAddMode(false)
        local onClick = addButton:GetScript("OnClick")
        addButton:SetScript("OnClick", nil)
        PTUtil.RunLater(function()
            addButton:SetScript("OnClick", onClick, true)
        end)
    end)
    addButton:SetScript("OnKeyUp", function(self)
        if not obj.AddMode then
            return
        end
        if arg1 == "ESCAPE" then
            obj:SetAddMode(false)
            return
        end
        if not obj:ContainsButton(arg1) then
            if not obj:AreBindingsFull() then
                obj:AddButtonLine(arg1, arg1)
                PlaySound("igSpellBookOpen")
            else
                Puppeteer.Info("You cannot add any more non-mouse buttons!")
            end
        end
        obj:SetAddMode(false)
    end)
    addButton:SetScript("OnMouseWheel", function(self)
        if not obj.AddMode then
            return
        end
        if arg1 > 0 then
            if not obj:ContainsButton("MOUSEWHEELUP") then
                if not obj:AreBindingsFull() then
                    obj:AddButtonLine("MOUSEWHEELUP", "MOUSEWHEELUP")
                    PlaySound("igSpellBookOpen")
                else
                    Puppeteer.Info("You cannot add any more non-mouse buttons!")
                end
            end
        elseif arg1 < 0 then
            if not obj:ContainsButton("MOUSEWHEELDOWN") then
                if not obj:AreBindingsFull() then
                    obj:AddButtonLine("MOUSEWHEELDOWN", "MOUSEWHEELDOWN")
                    PlaySound("igSpellBookOpen")
                else
                    Puppeteer.Info("You cannot add any more non-mouse buttons!")
                end
            end
        end
        obj:SetAddMode(false)
    end)
    obj:AddComponent("AddButton", addButton)
    obj:SetAddMode(false)

    obj.Lines = {}
    obj.LineMap = {}
    return obj
end

function PTButtonEditor:OnAcquire()
    self.super.OnAcquire(self)
    self:SetSize(540, 440)
    self:GetScrollFrame():FixNextUpdate()
    for _, button in ipairs(PTOptions.Buttons) do
        self:AddButtonLine(button, button)
    end
    PTUtil.RunLater(function()
        self:UpdateLineWidths()
    end)
end

function PTButtonEditor:OnDispose()
    self.super.OnDispose(self)
    self:ClearButtonLines()
    self:SetAddMode(false)
end

PTButtonEditor:CreateGetter("ScrollFrame")
PTButtonEditor:CreateGetter("AddButton")

function PTButtonEditor:GetLineWidth()
    local scrollFrame = self:GetScrollFrame()
    local containerWidth = scrollFrame:GetContainer():GetWidth() or 0
    if containerWidth <= 0 then
        local sfWidth = scrollFrame:GetWidth() or 0
        if sfWidth > 0 then
            containerWidth = sfWidth - PTGuiScrollFrame.SCROLLBAR_PADDING
        end
    end
    return math.max(containerWidth - 10, 420)
end

function PTButtonEditor:UpdateLineWidths()
    local lineWidth = self:GetLineWidth()
    for _, line in ipairs(self.Lines) do
        line:SetWidth(lineWidth)
    end
end

function PTButtonEditor:SetAddMode(addMode)
    self.AddMode = addMode
    local addButton = self:GetAddButton()
    addButton:GetHandle():EnableKeyboard(self.AddMode)
    addButton:GetHandle():EnableMouseWheel(self.AddMode)
    addButton:SetButtonStyle(self.AddMode and "primary" or "default")
    addButton:SetText(self.AddMode and "Press any button, key,\nor mouse wheel to bind\nPress Esc to Cancel"
        or "Left click to start\nbinding a button")
end

function PTButtonEditor:ContainsButton(button)
    return self.LineMap[button] ~= nil
end

function PTButtonEditor:GetNumUsedBindings()
    local nonBindingButtons = util.GetAllButtonsSet()
    local used = 0
    for button, _ in pairs(self.LineMap) do
        if not nonBindingButtons[button] then
            used = used + 1
        end
    end
    return used
end

function PTButtonEditor:AreBindingsFull()
    return self:GetNumUsedBindings() >= 24
end

function PTButtonEditor:SwapIndexes(index1, index2)
    self.Lines[index1], self.Lines[index2] = self.Lines[index2], self.Lines[index1]
    self:UpdateLinePositions()
end

function PTButtonEditor:AddButtonLine(id, button)
    local line = PTGuiLib.Get("puppeteer_button_line", self:GetScrollFrame())
        :SetSize(self:GetLineWidth(), 26)
        :SetButton(button)
        :SetControlHandler(self)

    table.insert(self.Lines, line)
    if id then
        self.LineMap[id] = line
    end

    self:UpdateLinePositions()
    return line
end

function PTButtonEditor:RemoveButtonLine(line)
    for id, l in pairs(self.LineMap) do
        if line == l then
            self.LineMap[id] = nil
        end
    end
    PTUtil.RemoveElement(self.Lines, line)
    line:Dispose()

    self:UpdateLinePositions()
end

function PTButtonEditor:ClearButtonLines()
    for _, line in ipairs(self.Lines) do
        line:Dispose()
    end
    PTUtil.ClearTable(self.Lines)
    PTUtil.ClearTable(self.LineMap)
    self:GetScrollFrame():SetContentHeight(0)
end

function PTButtonEditor:UpdateLinePositions()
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

function PTButtonEditor:OnLineDelete(line)
    self:RemoveButtonLine(line)
end

function PTButtonEditor:OnLineUp(line)
    local index = PTUtil.IndexOf(self.Lines, line)
    if IsShiftKeyDown() then
        for i = index, 2, -1 do
            self:SwapIndexes(i, i - 1)
        end
    elseif index > 1 and table.getn(self.Lines) > 1 then
        self:SwapIndexes(index, index - 1)
    end
end

function PTButtonEditor:OnLineDown(line)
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

PTGuiLib.RegisterComponent(PTButtonEditor)

-- Button line component

PTButtonLine = PTGuiComponent:Extend("puppeteer_button_line")

function PTButtonLine:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName())
    obj:SetHandle(frame)

    local C = PTGuiTheme.Colors

    local hoverBg = frame:CreateTexture(nil, "BACKGROUND")
    hoverBg:SetTexture(PTGuiTheme.WHITE8X8)
    hoverBg:SetAllPoints()
    hoverBg:SetVertexColor(1, 1, 1, 0.04)
    hoverBg:Hide()
    obj.HoverBg = hoverBg

    frame:EnableMouse(true)
    frame:SetScript("OnEnter", function()
        hoverBg:Show()
    end)
    frame:SetScript("OnLeave", function()
        hoverBg:Hide()
    end)

    local delete = PTGuiLib.Get("button", frame)
        :SetPoint("LEFT", frame, "LEFT", 3, 0)
        :SetSize(20, 20)
        :ApplyTooltip("Delete this button")
        :OnClick(function()
            if obj.ControlHandler then
                obj.ControlHandler:OnLineDelete(obj)
            end
        end)
    delete.NormalTexture:SetTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    RotateTexture(delete.NormalTexture, 180, 0.7)
    delete.PushedTexture:SetTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    RotateTexture(delete.PushedTexture, 180, 0.7)
    delete:SetUseDefaultTextures(true)

    local up = PTGuiLib.Get("button", frame)
        :SetPoint("LEFT", delete, "RIGHT", 6, 0)
        :SetSize(20, 20)
        :ApplyTooltip("Move this button up", "Hold shift to move to top")
        :OnClick(function()
            if obj.ControlHandler then
                obj.ControlHandler:OnLineUp(obj)
            end
        end)
    up.NormalTexture:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    RotateTexture(up.NormalTexture, -90, 0.75)
    up.PushedTexture:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
    RotateTexture(up.PushedTexture, -90, 0.75)
    up.HighlightTexture:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
    up.HighlightTexture:SetTexCoord(0, 1, 0, 1)
    up:SetUseDefaultTextures(true)

    local down = PTGuiLib.Get("button", frame)
        :SetPoint("LEFT", up, "RIGHT", 3, 0)
        :SetSize(20, 20)
        :ApplyTooltip("Move this button down", "Hold shift to move to bottom")
        :OnClick(function()
            if obj.ControlHandler then
                obj.ControlHandler:OnLineDown(obj)
            end
        end, true)
    down.NormalTexture:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    RotateTexture(down.NormalTexture, 90, 0.75)
    down.PushedTexture:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
    RotateTexture(down.PushedTexture, 90, 0.75)
    down.HighlightTexture:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
    down.HighlightTexture:SetTexCoord(0, 1, 0, 1)
    down:SetUseDefaultTextures(true)

    local buttonNameLabel = PTGuiLib.Get("text", frame)
        :SetPoint("LEFT", frame, "LEFT", 85, 0)
        :SetText("Left")
        :SetSize(108, 24)
        :SetFontSize(11)
        :SetJustifyH("LEFT")
        :SetJustifyV("MIDDLE")
        :SetNonSpaceWrap(false)
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
    obj:AddComponent("ButtonNameLabel", buttonNameLabel)

    local showUnboundCheckbox = PTGuiLib.Get("checkbox", frame)
        :SetPoint("RIGHT", frame, "RIGHT", -28, 0)
        :SetSize(36, 18)
        :ApplyTooltip("If enabled, the binding tooltip will show this key when unbound")
    obj:AddComponent("ShowUnboundCheckbox", showUnboundCheckbox)

    local nameEditbox = PTGuiLib.Get("editbox", frame)
        :SetPoint("LEFT", frame, "LEFT", 201, 0)
        :SetPoint("RIGHT", showUnboundCheckbox, "LEFT", -28, 0)
        :SetHeight(24)
        :SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
        end)
        :ApplyTooltip("This name will be shown on the binding tooltip")
    obj:AddComponent("NameEditbox", nameEditbox)

    return obj
end

function PTButtonLine:OnAcquire()
    self.super.OnAcquire(self)
    self:SetSize(460, 26)
end

function PTButtonLine:OnDispose()
    self.super.OnDispose(self)
    if self.HoverBg then
        self.HoverBg:Hide()
    end
    self.Button = nil
end

PTButtonLine:CreateGetter("ButtonNameLabel")
PTButtonLine:CreateGetter("NameEditbox")
PTButtonLine:CreateGetter("ShowUnboundCheckbox")

function PTButtonLine:SetButton(button)
    self.Button = button
    self:GetButtonNameLabel():SetText(util.GetButtonName(button))
    local buttonInfo = PTOptions.ButtonInfo
    if not buttonInfo[button] then
        buttonInfo[button] = {Name = util.GetButtonName(button), ShowUnbound = true}
    end
    self:GetNameEditbox():SetText(buttonInfo[button].Name or util.GetButtonName(button))
    self:GetShowUnboundCheckbox():SetChecked(buttonInfo[button].ShowUnbound)
    return self
end

-- The handler is expected to have functions OnLineDelete, OnLineUp, OnLineDown
function PTButtonLine:SetControlHandler(handler)
    self.ControlHandler = handler
    return self
end

function PTButtonLine:GetCustomButtonName()
    local text = self:GetNameEditbox():GetText()
    if text == "" then
        text = util.GetButtonName(self.Button)
    end
    return text
end

function PTButtonLine:IsUnboundShown()
    return self:GetShowUnboundCheckbox():GetChecked() == 1
end

PTGuiLib.RegisterComponent(PTButtonLine)
