PTGuiSimpleDialog = PTGuiComponent:Extend("simple_dialog")
local getn = table.getn

function PTGuiSimpleDialog:New()
    local obj = setmetatable({}, self)
    local frame = CreateFrame("Frame", self:GenerateName())
    frame:SetWidth(300)
    frame:SetHeight(200)
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    obj:SetHandle(frame)
    obj:SetSimpleBackground(PTGuiComponent.BACKGROUND_DIALOG)

    local title = PTGuiLib.Get("title", frame)
        :SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        :SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        :SetHeight(30)
    obj:AddComponent("title", title)

    local C = PTGuiTheme.Colors
    local text = PTGuiLib.Get("text", frame)
        :SetPoint("TOPLEFT", title, "BOTTOMLEFT", 14, -12)
        :SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", -14, -12)
        :SetJustifyH("CENTER")
        :SetNonSpaceWrap(true)
        :SetTextColor(C.TEXT_PRIMARY[1], C.TEXT_PRIMARY[2], C.TEXT_PRIMARY[3])
    obj:AddComponent("text", text)
    obj.Buttons = {}
    return obj
end

function PTGuiSimpleDialog:OnAcquire()
    self.super.OnAcquire(self)
    self:SetWidth(300)
    self:SetHeight(200)
end

function PTGuiSimpleDialog:OnDispose()
    self.super.OnDispose(self)

    for _, button in ipairs(self.Buttons) do
        button:Dispose()
    end
    PTUtil.ClearTable(self.Buttons)
    self:SetMovable(false)
end

function PTGuiSimpleDialog:SetMovable(movable)
    self:GetHandle():SetMovable(movable)
    self:GetHandle():SetScript("OnMouseDown", movable and function()
        if arg1 == "LeftButton" then
            self:GetHandle():StartMoving()
        end
    end or nil)
    self:GetHandle():SetScript("OnMouseUp", movable and function()
        if arg1 == "LeftButton" then
            self:GetHandle():StopMovingOrSizing()
        end
    end or nil)
    return self
end

function PTGuiSimpleDialog:PlayOpenSound()
    PlaySound("igMainMenuOpen")
    return self
end

function PTGuiSimpleDialog:UpdateHeight()
    self:SetScript("OnUpdate", function()
        self:SetScript("OnUpdate", nil)
        local handle = self:GetHandle()
        local top = handle:GetTop()
        if not top then
            return
        end
        if getn(self.Buttons) > 0 then
            local lastButtonBottom = self.Buttons[getn(self.Buttons)]:GetHandle():GetBottom()
            if not lastButtonBottom then
                return
            end
            handle:SetHeight(top - lastButtonBottom + 14)
        else
            local textBottom = self:GetComponent("text"):GetHandle():GetBottom()
            if textBottom then
                handle:SetHeight(top - textBottom + 16)
            end
        end
    end, true)
    return self
end

function PTGuiSimpleDialog:SetTitle(text)
    self:GetComponent("title"):SetText(text)
    return self
end

function PTGuiSimpleDialog:SetText(text)
    self:GetComponent("text"):SetText(text)
    return self
end

function PTGuiSimpleDialog:AddButton(text, onClick)
    local isFirst = getn(self.Buttons) == 0
    local anchor = isFirst and self:GetComponent("text") or self.Buttons[getn(self.Buttons)]
    local buttonWidth = math.max(120, (self:GetWidth() or 300) - 48)
    local button = PTGuiLib.Get("button", self)
        :SetText(text)
        :SetSize(buttonWidth, 24)
        :SetPoint("TOP", anchor, "BOTTOM", 0, isFirst and -14 or -6)
        :OnClick(onClick)
        :SetClickSound(PlaySound, "igMainMenuClose")
    table.insert(self.Buttons, button)
    self:UpdateHeight()
    return self, button
end

PTGuiLib.RegisterComponent(PTGuiSimpleDialog)
