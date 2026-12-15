PTLoadScriptEditor = PTGuiComponent:Extend("puppeteer_load_script_editor")
local colorize = PTUtil.Colorize

function PTLoadScriptEditor:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName())
    frame:EnableMouse(true)
    obj:SetHandle(frame)
    obj:SetSimpleBackground(PTGuiComponent.BACKGROUND_DIALOG)

    local title = PTGuiLib.Get("title", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
        :SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
        :SetHeight(32)
        :SetText("Edit Script")
    obj:AddComponent("Title", title)

    local editbox = PTGuiLib.Get("multi_line_editbox", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -42)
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
            obj.Callback(true, editbox:GetText())
        end, true)
    return obj
end

function PTLoadScriptEditor:OnAcquire()
    self.super.OnAcquire(self)
    self:GetEditbox():SetText("")
    self:GetEditbox():GetScrollFrame():FixNextUpdate()
    self:SetSize(540, 380)
end

PTLoadScriptEditor:CreateGetter("Editbox")

function PTLoadScriptEditor:SetCallback(func)
    self.Callback = func
    return self
end

function PTLoadScriptEditor:SetTitle(title)
    self:GetComponent("Title"):SetText(title)
    return self
end

PTGuiLib.RegisterComponent(PTLoadScriptEditor)
