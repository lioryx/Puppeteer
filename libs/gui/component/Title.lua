PTGuiTitle = PTGuiComponent:Extend("title")
PTGuiTitle:ImportComponent("text", true, "SetText", "SetFont", "SetNonSpaceWrap", "SetJustifyH", "SetJustifyV", "SetTextColor")
PTGuiTitle:ImportComponent("text", false, "GetText", "GetFont", "GetStringWidth", "CanNonSpaceWrap", "GetJustifyH", "GetJustifyV", "GetTextColor")

function PTGuiTitle:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName(), nil)
    obj:SetHandle(frame)

    local C = PTGuiTheme.Colors
    local divider = PTGuiTheme.CreateDivider(frame, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    divider:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    divider:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    obj.Divider = divider

    local text = PTGuiLib.Get("text", frame)
    text:SetFont(PTGuiTheme.GetFont(), 13, "OUTLINE")
    text:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    text:SetPoint("CENTER", frame, "CENTER", 0, 1)
    obj:AddComponent("text", text)
    obj:SetPrimary()
    return obj
end

-- Route SetText through the text subcomponent so the title is localized by PTGuiText:SetText.
function PTGuiTitle:SetText(text)
    self:GetComponent("text"):SetText(text)
    return self
end

PTGuiLib.RegisterComponent(PTGuiTitle)
