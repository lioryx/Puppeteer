-- Horizontal slider + numeric editbox control. Recommended height: 24-28 px.

PTGuiEditBoxSlider = PTGuiComponent:Extend("editbox_slider")
PTGuiEditBoxSlider:ImportComponent("slider", true, "SetValueStep")
PTGuiEditBoxSlider:ImportComponent("slider", false, "GetMinMaxValues", "GetValue", "GetValueStep")
PTGuiEditBoxSlider:ImportComponent("editbox", true, "SetText")
PTGuiEditBoxSlider:ImportComponent("editbox", false, "GetText")

function PTGuiEditBoxSlider:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName(), nil)
    obj:SetHandle(frame)
    local slider = PTGuiLib.Get("slider", frame)
    obj:AddComponent("slider", slider)
    local editbox = PTGuiLib.Get("editbox", frame)
    obj:AddComponent("editbox", editbox)
    return obj
end

local function formatSliderValue(val)
    if val == nil then
        return ""
    end
    if val == math.floor(val) then
        return tostring(val)
    end
    return string.format("%.2f", val)
end

function PTGuiEditBoxSlider:OnAcquire()
    self.super.OnAcquire(self)

    local slider = self:GetSlider()
    local editbox = self:GetEditbox()
    self:SetPrimary()
    self.Syncing = false
    self.Enabled = true
    slider:Enable()
    editbox:SetEnabled(true)

    editbox:ClearAllPoints()
    editbox:SetSize(46, 20)
    editbox:SetPoint("RIGHT", self, "RIGHT", 0, 0)
    editbox:SetJustifyH("CENTER")

    slider:ClearAllPoints()
    slider:SetHeight(16)
    slider:SetPoint("LEFT", self, "LEFT", 0, 0)
    slider:SetPoint("RIGHT", editbox, "LEFT", -8, 0)
    slider:GetHandle():SetHitRectInsets(0, 0, -4, -4)

    slider:SetScript("OnValueChanged", function()
        if not self.Syncing and not editbox.hasFocus then
            self.Syncing = true
            editbox:SetText(formatSliderValue(slider:GetValue()))
            self.Syncing = false
        end
    end, true)
    editbox:SetText(formatSliderValue(slider:GetValue()))

    local function applyEditboxValue()
        local num = tonumber(editbox:GetText())
        if num then
            local minV, maxV = slider:GetMinMaxValues()
            if minV and num < minV then
                num = minV
            end
            if maxV and num > maxV then
                num = maxV
            end
            local step = slider:GetValueStep()
            if step and step > 0 then
                local base = minV or 0
                num = base + math.floor(((num - base) / step) + 0.5) * step
                if minV and num < minV then
                    num = minV
                end
                if maxV and num > maxV then
                    num = maxV
                end
            end
            self.Syncing = true
            slider:SetValue(num)
            self.Syncing = false
        end
    end

    editbox:SetScript("OnTextChanged", function()
        if not self.Syncing and editbox.hasFocus then
            applyEditboxValue()
        end
    end, true)

    editbox:SetScript("OnEditFocusGained", function()
        editbox.hasFocus = true
        editbox:HighlightText()
    end, true)

    editbox:SetScript("OnEditFocusLost", function()
        editbox.hasFocus = nil
        self.Syncing = true
        editbox:SetText(formatSliderValue(slider:GetValue()))
        self.Syncing = false
    end, true)

    editbox:SetScript("OnEnterPressed", function()
        applyEditboxValue()
        editbox:ClearFocus()
    end, true)
end

function PTGuiEditBoxSlider:OnDispose()
    self.Syncing = false
    local editbox = self:GetEditbox()
    if editbox then
        editbox.hasFocus = nil
    end
    self.super.OnDispose(self)
end

function PTGuiEditBoxSlider:SetMinMaxValues(minValue, maxValue)
    local slider = self:GetSlider()
    if slider then
        slider:SetMinMaxValues(minValue, maxValue)
    end
    return self
end

function PTGuiEditBoxSlider:SetValue(value)
    local slider = self:GetSlider()
    local editbox = self:GetEditbox()
    if slider then
        slider:SetValue(value)
    end
    if editbox and not editbox.hasFocus then
        self.Syncing = true
        editbox:SetText(formatSliderValue(slider and slider:GetValue() or value))
        self.Syncing = false
    end
    return self
end

function PTGuiEditBoxSlider:GetSlider()
    return self:GetComponent("slider")
end

function PTGuiEditBoxSlider:GetEditbox()
    return self:GetComponent("editbox")
end

function PTGuiEditBoxSlider:SetEnabled(enabled)
    self.Enabled = enabled and true or false
    local slider = self:GetSlider()
    local editbox = self:GetEditbox()
    if slider then
        if self.Enabled then
            slider:Enable()
        else
            slider:Disable()
        end
    end
    if editbox then
        editbox:SetEnabled(self.Enabled)
    end
    return self
end

function PTGuiEditBoxSlider:Enable()
    return self:SetEnabled(true)
end

function PTGuiEditBoxSlider:Disable()
    return self:SetEnabled(false)
end

function PTGuiEditBoxSlider:IsEnabled()
    return self.Enabled ~= false and 1 or nil
end

function PTGuiEditBoxSlider:SetEditboxPadding(padding)
    return self
end

PTGuiLib.RegisterComponent(PTGuiEditBoxSlider)
