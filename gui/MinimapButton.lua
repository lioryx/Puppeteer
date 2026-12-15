PTMinimapButton = {}

local buttonFrame

local function ensureSettings()
    if not PTOptions then
        return {Enabled = true, Position = 225}
    end
    if not PTOptions.MinimapButton then
        PTOptions.MinimapButton = {
            Enabled = true,
            Position = 225
        }
    end
    if PTOptions.MinimapButton.Enabled == nil then
        PTOptions.MinimapButton.Enabled = true
    end
    if PTOptions.MinimapButton.Position == nil then
        PTOptions.MinimapButton.Position = 225
    end
    return PTOptions.MinimapButton
end

function PTMinimapButton.UpdatePosition()
    if not buttonFrame then
        return
    end
    local settings = ensureSettings()
    local angle = math.rad(settings.Position or 225)
    local radius = 80
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    buttonFrame:ClearAllPoints()
    if Minimap then
        buttonFrame:SetPoint("CENTER", Minimap, "CENTER", x, y)
    else
        buttonFrame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -20)
    end
end

function PTMinimapButton.UpdateVisibility()
    if not buttonFrame then
        return
    end
    local settings = ensureSettings()
    if settings.Enabled then
        PTMinimapButton.UpdatePosition()
        buttonFrame:Show()
    else
        buttonFrame:Hide()
    end
end

local function showTooltip(frame)
    local isTestMode = Puppeteer and Puppeteer.IsTestMode and Puppeteer.IsTestMode()
    PTGuiComponent.ShowInfoTooltip(frame, {
        "|cffFF9000Puppeteer|r",
        isTestMode and "Test Mode: ON" or "Test Mode: OFF",
        "Left-click: Open Settings",
        "Right-click: Toggle Test Mode",
        "Drag: Move minimap button"
    }, "ANCHOR_LEFT")
end

function PTMinimapButton.UpdateTestModeState()
    if not buttonFrame then
        return
    end
    local isTestMode = Puppeteer and Puppeteer.IsTestMode and Puppeteer.IsTestMode()
    local active = isTestMode or buttonFrame.isHovered
    local C = PTGuiTheme.Colors
    local bd = active and C.BORDER_FOCUS or C.BORDER_DEFAULT
    buttonFrame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or (active and 1 or 0.9))
    if buttonFrame.isHovered then
        showTooltip(buttonFrame)
    end
end

function PTMinimapButton.GetFrame()
    return buttonFrame
end

function PTMinimapButton.Init()
    if buttonFrame then
        PTMinimapButton.UpdateVisibility()
        PTMinimapButton.UpdateTestModeState()
        return buttonFrame
    end

    local C = PTGuiTheme.Colors
    local parent = Minimap or UIParent
    local frame = CreateFrame("Button", "PuppeteerMinimapButton", parent)
    frame:SetWidth(28)
    frame:SetHeight(28)
    frame:SetFrameStrata("LOW")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    frame:RegisterForDrag("LeftButton")
    PTGuiTheme.ApplyFlatBackdrop(frame, C.BG_WINDOW, C.BORDER_DEFAULT)

    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\Spell_Holy_FlashHeal")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    frame.icon = icon

    local hover = frame:CreateTexture(nil, "HIGHLIGHT")
    hover:SetTexture(PTGuiTheme.WHITE8X8)
    hover:SetVertexColor(1, 0.72, 0.25, 0.16)
    hover:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    hover:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

    local function onDragUpdate()
        if not Minimap or not GetCursorPosition then
            return
        end
        local cx, cy = GetCursorPosition()
        local scale = (UIParent and UIParent:GetScale()) or 1
        cx = cx / scale
        cy = cy / scale
        local mx, my = Minimap:GetCenter()
        if not mx or not my then
            return
        end
        local angle = math.deg(math.atan2(cy - my, cx - mx))
        local settings = ensureSettings()
        settings.Position = angle
        PTMinimapButton.UpdatePosition()
    end

    frame:SetScript("OnMouseDown", function()
        icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -3)
        icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    end)

    frame:SetScript("OnMouseUp", function()
        icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    end)

    frame:SetScript("OnDragStart", function()
        frame.isDragging = true
        frame:SetScript("OnUpdate", onDragUpdate)
    end)

    frame:SetScript("OnDragStop", function()
        frame.isDragging = nil
        frame:SetScript("OnUpdate", nil)
    end)

    frame:SetScript("OnEnter", function()
        frame.isHovered = true
        PTMinimapButton.UpdateTestModeState()
    end)

    frame:SetScript("OnLeave", function()
        frame.isHovered = nil
        PTMinimapButton.UpdateTestModeState()
        PTGuiComponent.HideInfoTooltip()
    end)

    frame:SetScript("OnClick", function()
        if frame.isDragging then
            return
        end
        if arg1 == "RightButton" then
            if Puppeteer and Puppeteer.ToggleTestMode then
                Puppeteer.ToggleTestMode()
            elseif SlashCmdList and SlashCmdList["PUPPETEER"] then
                SlashCmdList["PUPPETEER"]("test")
            end
        else
            if PTSettingsGui and PTSettingsGui.TabFrame then
                if PTSettingsGui.TabFrame:IsShown() then
                    PTSettingsGui.TabFrame:Hide()
                    PlaySound("igMainMenuClose")
                else
                    PTSettingsGui.TabFrame:Show()
                    PlaySound("igMainMenuOpen")
                end
            end
        end
    end)

    buttonFrame = frame
    PTMinimapButton.UpdateVisibility()
    PTMinimapButton.UpdateTestModeState()
    return buttonFrame
end
