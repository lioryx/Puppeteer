PTGuiTabPanel = PTGuiTabComponent:Extend("tab_panel")
PTGuiTabPanel:SetTabStyle("sub")

function PTGuiTabPanel:New()
    local obj = self.super.New(self)
    obj:SetTabStyle("sub")
    return obj
end

function PTGuiTabPanel:PlayTabSound()
    PlaySound("GAMESPELLBUTTONMOUSEDOWN")
end

PTGuiLib.RegisterComponent(PTGuiTabPanel)
