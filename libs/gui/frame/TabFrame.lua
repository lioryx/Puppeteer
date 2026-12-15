PTGuiTabFrame = PTGuiTabComponent:Extend("tab_frame")
PTGuiTabFrame:SetTabStyle("primary")

function PTGuiTabFrame:New()
    local obj = self.super.New(self)
    obj:SetTabStyle("primary")
    local frame = obj:GetHandle()
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetScript("OnMouseDown", function()
        local button = arg1

        if button == "LeftButton" then
            frame:StartMoving()
        end
    end)
    frame:SetScript("OnMouseUp", function()
        local button = arg1

        if button == "LeftButton" then
            frame:StopMovingOrSizing()
        end
    end)
    frame:SetScript("OnHide", function()
        PTGuiTheme.HideAllPopups()
        PTGuiComponent.HideInfoTooltip()
    end)
    return obj
end

-- Allows frame to be closed with escape
function PTGuiTabFrame:SetSpecial()
    table.insert(UISpecialFrames, self:GetName())
    return self
end

PTGuiLib.RegisterComponent(PTGuiTabFrame)
