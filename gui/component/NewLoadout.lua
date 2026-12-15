PTNewLoadout = PTGuiComponent:Extend("puppeteer_new_loadout")
local T = PTLocale.T

function PTNewLoadout:New()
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
        :SetText("New Bindings Loadout")
    obj:AddComponent("Title", title)

    local padX = 18
    local yPos = -58

    local inheritLabel = PTGuiLib.GetText(frame, "Copy From", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
    local inheritDropdown = PTGuiLib.Get("dropdown", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetWidth(185)
        :SetDynamicOptions(function(addOption, level, args)
            addOption("text", "<Blank>",
                "dropdownText", "<Blank>",
                "initFunc", args.initFunc)
            for _, name in ipairs(Puppeteer.GetBindingLoadoutNames()) do
                addOption("text", name,
                    "dropdownText", name,
                    "initFunc", args.initFunc)
            end
        end, {
            initFunc = function(self, gui)
                self.checked = self.text == gui:GetText()
            end
        })
        :SetText("<Blank>")
    obj:AddComponent("InheritDropdown", inheritDropdown)

    yPos = yPos - 38

    local nameLabel = PTGuiLib.GetText(frame, "Loadout Name", 11)
        :SetJustifyH("LEFT")
        :SetTextColor(C.TEXT_LABEL[1], C.TEXT_LABEL[2], C.TEXT_LABEL[3])
        :SetPoint("LEFT", frame, "TOPLEFT", padX, yPos)
    local nameEditbox = PTGuiLib.Get("editbox", frame)
        :SetPoint("RIGHT", frame, "TOPRIGHT", -padX, yPos)
        :SetSize(185, 24)
        :SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
        end)
    obj:AddComponent("NameEditbox", nameEditbox)

    local footerDivider = PTGuiTheme.CreateDivider(frame, "HORIZONTAL", 1, C.BORDER_SUBTLE)
    footerDivider:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 48)
    footerDivider:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 48)

    local cancelButton = PTGuiLib.Get("button", frame)
        :SetText("Cancel")
        :SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 12)
        :SetSize(145, 26)
        :OnClick(function()
            PTSettingsGui.PopOverlayFrame()
            obj:Dispose()
        end)
    cancelButton:SetClickSound(PlaySound, "igMainMenuClose")

    local createLoadoutButton = PTGuiLib.Get("button", frame)
        :SetText("Create Loadout")
        :SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 12)
        :SetSize(155, 26)
        :SetButtonStyle("primary")
        :OnClick(function()
            local inheritFrom = inheritDropdown:GetText()
            local name = nameEditbox:GetText()
            if name == "" or name == "<Blank>" then
                return
            end
            local loadouts = Puppeteer.GetBindingLoadouts()
            if loadouts[name] then
                DEFAULT_CHAT_FRAME:AddMessage(T("Loadout with that name already exists!"))
                return
            end
            local loadout = Puppeteer.NewBindingsLoadout(name, loadouts[inheritFrom])
            Puppeteer.SetSelectedBindingsLoadout(name)
            PTSettingsGui.PopOverlayFrame()
            obj:Dispose()
        end)
    createLoadoutButton:SetClickSound(PlaySound, "igMainMenuClose")

    return obj
end

function PTNewLoadout:OnAcquire()
    self.super.OnAcquire(self)
    self:SetSize(360, 185)
    self:GetInheritDropdown():SetText("<Blank>")
    self:GetNameEditbox():SetText("")
end

function PTNewLoadout:OnDispose()
    self.super.OnDispose(self)
end

PTNewLoadout:CreateGetter("InheritDropdown")
PTNewLoadout:CreateGetter("NameEditbox")

PTGuiLib.RegisterComponent(PTNewLoadout)
