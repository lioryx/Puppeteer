PTGuiComponent = {}
PTUtil.SetEnvironment(PTGuiComponent)
local _G = getfenv(0)
PTGuiComponent.__index = PTGuiComponent

-- A static flag to verify if this is a gui component
PTGuiComponent.IsPuppeteerGui = true

PTGuiComponent.TypeName = "BASE_COMPONENT"

-- The primary frame associated with the set of components
PTGuiComponent.Primary = nil
-- The raw frame associated with the component
PTGuiComponent.Frame = nil
-- All gui component instances associated with the component, including itself(named "Frame")
PTGuiComponent.Components = {}

-- Permanent frames cannot be recycled
PTGuiComponent.Permanent = false

PTGuiComponent.FrameCount = 0

function PTGuiComponent:Extend(typeName)
    local obj = {}
    setmetatable(obj, self)
    obj.TypeName = typeName
    obj.super = self
    obj.__index = obj
    return obj
end

-- Called when a component is acquired
function PTGuiComponent:OnAcquire()
    self:Show()
end

-- Responsible for cleaning up a component, putting it in a default state
function PTGuiComponent:OnDispose()
    self:Hide()
    self:ClearAllPoints()
    self:SetSize(0, 0)
    self:SetParent(nil)
    if self.HasScript and self:HasScript("OnClick") then
        self:OnClick(nil)
    end
    for _, component in pairs(self:GetComponents()) do
        local frame = component:GetHandle()
        if frame then
            frame._ptTooltipTexts = nil
            frame._ptTooltipPrimary = nil
        end
    end

    if self.DisposeHandler then
        self:DisposeHandler()
        self.DisposeHandler = nil
    end
end

function PTGuiComponent:Dispose()
    if not self:IsPermanent() then -- Permanent components aren't recycled, but can try to hide themselves
        PTGuiLib.Recycle(self)
    end

    self:OnDispose()
end

-- Set a special handler that is called when this component is being disposed.
-- Should be used for cleaning up things components don't normally clean up.
function PTGuiComponent:SetDisposeHandler(handler)
    self.DisposeHandler = handler
    return self
end

function PTGuiComponent:SetPermanent()
    self.Permanent = true
    return self
end

function PTGuiComponent:IsPermanent()
    return self.Permanent
end

function PTGuiComponent:Type()
    return self.TypeName
end

function PTGuiComponent:GenerateName()
    self.FrameCount = self.FrameCount + 1
    return "PTGui_"..self:Type()..self.FrameCount
end

function PTGuiComponent:SetHandle(frame)
    self.Frame = frame
    self:AddComponent("Frame", self)
    frame.GuiInstance = self
    self:SetPrimary()
    return self
end

function PTGuiComponent:GetHandle()
    return self.Frame
end

function PTGuiComponent:IsInstance()
    return self.Frame ~= nil
end

function PTGuiComponent:IsPrimary()
    return self.Primary == self.Frame
end

function PTGuiComponent:GetPrimary()
    return self.Primary
end

-- Sets this component as the primary for all associated components
function PTGuiComponent:SetPrimary()
    for _, component in pairs(self.Components) do
        component.Primary = self
    end
end

function PTGuiComponent:Import(returnSelf, ...)
    self:ImportComponent(nil, returnSelf, arg)
end

function PTGuiComponent:ImportComponent(frameName, returnSelf, ...)
    frameName = frameName or "Frame"
    for _, import in ipairs(arg) do
        if type(import) == "table" then
            for _, import in ipairs(import) do
                self:DoImport(frameName, returnSelf, import)
            end
        else
            self:DoImport(frameName, returnSelf, import)
        end
    end
end

-- Instance imports are faster and static imports consume less memory.
-- Instance importing must be done after the component is added.
function PTGuiComponent:DoImport(frameName, returnSelf, import)
    if self:IsInstance() then -- Prefer an instance import
        local frame = self:GetComponent(frameName):GetHandle()
        local func = frame[import]
        if returnSelf then
            self[import] = function(self, a1, a2, a3, a4, a5)
                func(frame, a1, a2, a3, a4, a5)
                return self
            end
        else
            self[import] = function(self, a1, a2, a3, a4, a5)
                return func(frame, a1, a2, a3, a4, a5)
            end
        end
    elseif frameName == "Frame" then -- Optimized static import for the handle
        if returnSelf then
            self[import] = function(self, a1, a2, a3, a4, a5)
                local frame = self.Frame
                frame[import](frame, a1, a2, a3, a4, a5)
                return self
            end
        else
            self[import] = function(self, a1, a2, a3, a4, a5)
                local frame = self.Frame
                return frame[import](frame, a1, a2, a3, a4, a5)
            end
        end
    else -- Static import for other components
        if returnSelf then
            self[import] = function(self, a1, a2, a3, a4, a5)
                local frame = self.Components[frameName]:GetHandle()
                frame[import](frame, a1, a2, a3, a4, a5)
                return self
            end
        else
            self[import] = function(self, a1, a2, a3, a4, a5)
                local frame = self.Components[frameName]:GetHandle()
                return frame[import](frame, a1, a2, a3, a4, a5)
            end
        end
    end
end

function PTGuiComponent:CreateGetter(componentName, funcName)
    self[funcName or ("Get"..componentName)] = function(self)
        return self:GetComponent(componentName)
    end
end

function PTGuiComponent:GetContainer()
    return self.Frame
end

function PTGuiComponent:GetAnchor()
    return self.Frame
end

function PTGuiComponent:AddComponent(name, component)
    if self.Components == PTGuiComponent.Components then
        self.Components = {}
    end
    self.Components[name] = component
end

function PTGuiComponent:GetComponent(name)
    return self.Components[name]
end

function PTGuiComponent:GetComponents()
    return self.Components
end

function PTGuiComponent:SetParent(obj)
    if obj and obj.IsPuppeteerGui then
        obj = obj:GetContainer()
    end
    self:GetHandle():SetParent(obj)
    PTUtil.FixFrameLevels(self:GetHandle())
    return self
end

function PTGuiComponent:SetSize(width, height)
    self:SetWidth(width)
    self:SetHeight(height)
    return self
end

function PTGuiComponent:SetScript(scriptName, script, noSelf)
    self:GetHandle():SetScript(scriptName, script and (noSelf and script or function() script(self) end) or nil)
    return self
end

function PTGuiComponent:HookScript(scriptName, script)
    local prevScript = self:GetScript(scriptName)
    self:GetHandle():SetScript(scriptName, function()
        if prevScript then
            prevScript(self)
        end
        script(self)
    end)
    return self
end

function PTGuiComponent:OnClick(script, noSelf)
    return self:SetScript("OnClick", script, noSelf)
end

function PTGuiComponent:SetPoint(point, relativeFrame, relativePoint, xOffset, yOffset)
    if type(relativeFrame) == "table" and relativeFrame.IsPuppeteerGui then
        relativeFrame = relativeFrame:GetAnchor()
    end
    self:GetHandle():SetPoint(point, relativeFrame, relativePoint, xOffset, yOffset)
    return self
end

PTGuiComponent.BACKGROUND_TOOLTIP = 1
PTGuiComponent.BACKGROUND_DIALOG = 2
PTGuiComponent.BACKGROUND_TOOLBAR = 3
function PTGuiComponent:SetSimpleBackground(type, diff)
    type = type or PTGuiComponent.BACKGROUND_TOOLTIP
    local C = PTGuiTheme.Colors
    local background
    if type == PTGuiComponent.BACKGROUND_TOOLTIP then
        background = {
            frameBackdrop = PTGuiTheme.FLAT_BACKDROP,
            frameBackdropColor = C.BG_CARD,
            frameBorderColor = C.BORDER_SUBTLE
        }
    elseif type == PTGuiComponent.BACKGROUND_DIALOG then
        background = {
            frameBackdrop = PTGuiTheme.FLAT_BACKDROP,
            frameBackdropColor = C.BG_WINDOW,
            frameBorderColor = C.BORDER_DEFAULT
        }
    elseif type == PTGuiComponent.BACKGROUND_TOOLBAR then
        background = {
            frameBackdrop = PTGuiTheme.FLAT_BACKDROP,
            frameBackdropColor = C.BG_TOOLBAR,
            frameBorderColor = C.BORDER_SUBTLE
        }
    end
    if diff then
        for k, v in pairs(diff) do
            background[k] = v
        end
    end
    return self:SetBackground(background)
end

function PTGuiComponent:SetBackground(params)
    local frame = self:GetHandle()

    frame:SetBackdrop(nil)
    frame:SetBackdropColor()
    frame:SetBackdropBorderColor()
    if frame.guiBorder then
        frame.guiBorder:Hide()
        frame.guiBorder:SetBackdrop(nil)
        frame.guiBorder:SetBackdropColor()
        frame.guiBorder:SetBackdropBorderColor()
    end

    if not params then
        return self
    end

    if params.frameBackdrop then
        frame:SetBackdrop(params.frameBackdrop)
        if params.frameBackdropColor then
            frame:SetBackdropColor(unpack(params.frameBackdropColor))
        end
        if params.frameBorderColor then
            frame:SetBackdropBorderColor(unpack(params.frameBorderColor))
        end
    end

    if params.borderBackdrop then
        local border = frame.guiBorder or CreateFrame("Frame", nil, frame)
        frame.guiBorder = border
        frame.guiBorder:Show()
        local padding = params.borderPadding or 0
        border:SetPoint("TOPLEFT", frame, "TOPLEFT", -padding, padding)
        border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", padding, -padding)
        border:SetBackdrop(params.borderBackdrop)
        border:SetFrameLevel(frame:GetFrameLevel())
        if params.borderBackdropColor then
            border:SetBackdropColor(unpack(params.borderBackdropColor))
        end
        if params.borderBorderColor then
            border:SetBackdropBorderColor(unpack(params.borderBorderColor))
        end
    end
    return self
end

local infoTooltip = CreateFrame("GameTooltip", "PTGuiInfoTooltip", UIParent, "GameTooltipTemplate")
infoTooltip:SetFrameStrata("TOOLTIP")
infoTooltip:SetClampedToScreen(true)

local singleTextArray = {}
local function ShowTooltip(attachTo, texts, anchor)
    if not attachTo or not texts then
        return
    end
    if type(texts) == "string" then
        if texts == "" then
            return
        end
        singleTextArray[1] = texts
        texts = singleTextArray
    end

    local hasContent = false
    for _, text in ipairs(texts) do
        if type(text) == "string" and text ~= "" then
            hasContent = true
            break
        end
    end
    if not hasContent then
        return
    end

    local C = PTGuiTheme.Colors
    infoTooltip:ClearLines()
    infoTooltip:SetOwner(attachTo, anchor or "ANCHOR_RIGHT")
    PTGuiTheme.ApplyFlatBackdrop(infoTooltip, C.BG_MENU, C.BORDER_DEFAULT)

    local font = PTGuiTheme.GetFont()
    local lineIndex = 0
    for _, text in ipairs(texts) do
        if type(text) == "string" and text ~= "" then
            lineIndex = lineIndex + 1
            text = PTLocale.TranslateText(text)
            if lineIndex == 1 then
                infoTooltip:AddLine(text, 1, 1, 1, 1)
            else
                infoTooltip:AddLine(text, 0.82, 0.82, 0.82, 1)
            end
            local fs = _G["PTGuiInfoTooltipTextLeft"..lineIndex]
            if fs then
                fs:SetFont(font, lineIndex == 1 and 13 or 11, "OUTLINE")
            end
        end
    end

    infoTooltip:Show()
end

function PTGuiComponent.ShowInfoTooltip(attachTo, texts, anchor)
    ShowTooltip(attachTo, texts, anchor)
end

function PTGuiComponent.HideInfoTooltip()
    infoTooltip:Hide()
end

local function attachTooltipToFrame(frame, primary, texts)
    if type(texts) == "string" and texts == "" then
        texts = nil
    elseif type(texts) == "table" and table.getn(texts) == 0 then
        texts = nil
    end

    frame._ptTooltipTexts = texts
    frame._ptTooltipPrimary = primary
    if texts then
        frame:EnableMouse(true)
    end
    if not frame._ptTooltipHooked then
        frame._ptTooltipHooked = true
        local prevEnter = frame:GetScript("OnEnter")
        local prevLeave = frame:GetScript("OnLeave")
        frame:SetScript("OnEnter", function()
            if prevEnter then
                prevEnter()
            end
            if this._ptTooltipTexts then
                ShowTooltip(this._ptTooltipPrimary or this, this._ptTooltipTexts)
            end
        end)
        frame:SetScript("OnLeave", function()
            if prevLeave then
                prevLeave()
            end
            infoTooltip:Hide()
        end)
    end
end

function PTGuiComponent:ApplyTooltip(...)
    self:ApplyTooltipToAll(arg)
    return self
end

function PTGuiComponent:ApplyTooltipTo(component, texts)
    local primary = component:GetPrimary():GetHandle()
    if primary and not (primary.EnableMouse and primary.HasScript) then
        primary = nil
    end
    local frame = component:GetHandle()
    attachTooltipToFrame(frame, primary, texts)
end

local function flattenTexts(element, t)
    if type(element) == "table" then
        for _, e in ipairs(element) do
            flattenTexts(e, t)
        end
    elseif type(element) == "string" and element ~= "" then
        table.insert(t, element)
    end
    return t
end

function PTGuiComponent:ApplyTooltipToAll(texts)
    local primary = self:GetPrimary():GetHandle()
    if primary and not (primary.EnableMouse and primary.HasScript) then
        primary = nil
    end
    local flattened = flattenTexts(texts, {})
    if table.getn(flattened) == 0 then
        flattened = nil
    end
    for _, component in pairs(self:GetComponents()) do
        local frame = component:GetHandle()
        if frame.EnableMouse and frame.HasScript and frame:HasScript("OnEnter") then
            attachTooltipToFrame(frame, primary, flattened)
        end
    end
end


PTGuiComponent:Import(true, "ClearAllPoints", "SetAllPoints", "SetWidth", "SetHeight", "Show", "Hide", "SetFrameLevel")
PTGuiComponent:Import(false, "GetWidth", "GetHeight", "GetName", "HasScript", "GetScript", "GetParent", "GetFrameLevel", "IsVisible", "IsShown")