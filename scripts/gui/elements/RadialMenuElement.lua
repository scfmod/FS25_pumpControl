---@class RadialMenuItem
---@field type RadialMenuItemType
---@field id string
---@field title? string
---@field text? string
---@field iconSliceId? string
---@field disabled? boolean
---@field hidden? boolean
---@field callbackFunction? function
---@field callbackTarget? table
---@field callbackArg? any

---@class RadialMenuElement : GuiElement, PlaySampleMixin
---@field superClass fun(): GuiElement
---@field maskOverlay number
---@field isMouseMode boolean
---@field inputPosX number
---@field inputPosY number
---@field selectedIndex? number
---
---@field numSegments number
---@field segmentBorderWidth number
---@field segmentBorderColor number[]
---@field segmentActiveColor number[]
---@field segmentInactiveColor number[]
---@field segmentDisabledColor number[]
---@field iconRadius [number, number]
---@field inputDeadzone number
---@field debugDisableMask boolean
---@field actionClickSample string
---@field categoryClickSample string
---@field itemSelectSample string
---
---@field menuItems RadialMenuItem[]
---@field menuElements BitmapElement[]
---@field segmentElement BitmapElement
---@field templateElement BitmapElement
---@field menuElementsBorders number[][]
RadialMenuElement = {}

---@enum RadialMenuItemType
RadialMenuElement.ITEM_TYPE = {
    ACTION = 1,
    CATEGORY = 2,
}

local RadialMenuElement_mt = Class(RadialMenuElement, GuiElement)
local MATH_TWO_PI = math.pi * 2

function RadialMenuElement.new(target)
    ---@type RadialMenuElement
    local self = GuiElement.new(target, RadialMenuElement_mt)

    self:include(PlaySampleMixin)

    self.menuItems = {}
    self.menuElements = {}
    self.menuElementsBorders = {}

    self.inputPosX = 0.5
    self.inputPosY = 0.5
    self.inputDeadzone = GuiUtils.getNormalizedValue('16px')
    self.debugDisableMask = false
    self.numSegments = 8

    self.iconRadius = GuiUtils.getNormalizedScreenValues('64px 64px')

    self.segmentBorderWidth = GuiUtils.getNormalizedValue('4px')
    self.segmentBorderColor = { 1, 1, 1, 1 }

    self.segmentActiveColor = { 1, 0.3, 0, 1 }
    self.segmentInactiveColor = { 0.2, 0.2, 0.2, 1 }
    self.segmentDisabledColor = { 0.5, 0.5, 0.5, 1 }

    self.actionClickSample = GuiSoundPlayer.SOUND_SAMPLES.CLICK
    self.categoryClickSample = GuiSoundPlayer.SOUND_SAMPLES.CLICK
    self.itemSelectSample = GuiSoundPlayer.SOUND_SAMPLES.HOVER

    return self
end

function RadialMenuElement:delete()
    delete(self.maskOverlay)

    if self.templateElement ~= nil then
        self.templateElement:delete()
    end

    RadialMenuElement:superClass().delete(self)
end

function RadialMenuElement:onGuiSetupFinished()
    RadialMenuElement:superClass().onGuiSetupFinished(self)

    self.maskOverlay = createOverlayTextureFromFile(g_modDirectory .. 'data/textures/actionMenu/mask.png')

    ---@diagnostic disable-next-line: assign-type-mismatch
    self.segmentElement = self:getDescendantByName('segment')
    ---@diagnostic disable-next-line: assign-type-mismatch
    self.templateElement = self:getDescendantByName('itemTemplate')
    self.templateElement:unlinkElement()

    self:updateSegmentElementSize()
    self:updateSegmentElement()
    self:createMenuItemElements()
end

function RadialMenuElement:reloadData()
    if self.target ~= nil then
        if self.target.getActiveMenuItems ~= nil then
            self.menuItems = self.target:getActiveMenuItems()
        else
            g_pumpControl:debug('RadialMenuElement:reloadData() self.target missing function "getActiveMenuItems"')
            self.menuItems = {}
        end
    end

    self:updateMenuItems()
end

function RadialMenuElement:updateSegmentElementSize()
    local width = self.absSize[1] * math.tan(math.pi / self.numSegments)

    self.segmentElement:setSize(width)
end

function RadialMenuElement:createMenuItemElements()
    for _ = 1, self.numSegments do
        ---@type BitmapElement
        local element = self.templateElement:clone(self)
        element:setVisible(false)
        table.insert(self.menuElements, element)
    end

    self:updateMenuElementsPositions()
end

function RadialMenuElement:updateMenuElementsPositions()
    local numSegments = self.numSegments
    local step = math.pi * 2 / numSegments
    local cx, cy = self:getCenter()
    local iconRadiusX, iconRadiusY = self.iconRadius[1], self.iconRadius[2]

    for i = 0, numSegments - 1 do
        local element = self.menuElements[i + 1]

        if element ~= nil then
            local angle = i * step

            angle = MATH_TWO_PI - (angle - MATH_TWO_PI * 0.25)
            angle = angle % MATH_TWO_PI

            local x = cx + math.cos(angle) * iconRadiusX
            local y = cy + math.sin(angle) * iconRadiusY

            x = x - (element.absSize[1] / 2)
            y = y - (element.absSize[2] / 2)

            element:setAbsolutePosition(x, y)
        end
    end

    self:updateMenuElementsBorders()
end

function RadialMenuElement:updateMenuElementsBorders()
    local cx, cy = self:getCenter()
    local radiusX, radiusY = self.absSize[1], self.absSize[2]

    local numSegments = self.numSegments
    local step = MATH_TWO_PI / numSegments

    self.menuElementsBorders = {}

    for i = 0, numSegments - 1 do
        local selAngle = (i + 0.5) * step
        local angle = (MATH_TWO_PI * 0.25 - selAngle) % MATH_TWO_PI

        local x = cx + math.cos(angle) * radiusX
        local y = cy + math.sin(angle) * radiusY

        table.insert(self.menuElementsBorders, { x, y })
    end
end

function RadialMenuElement:updateSegmentElement()
    local element = self.segmentElement
    local selectedIndex = self.selectedIndex

    if selectedIndex ~= nil then
        local overlay = element.overlay
        local rotation = -(selectedIndex - 1) * (360 / self.numSegments)
        GuiOverlay.setRotation(overlay, math.rad(rotation), element.absSize[1] / 2, 0)

        local selectedItem = self.menuItems[selectedIndex]
        local color = self.segmentInactiveColor

        if selectedItem ~= nil then
            if selectedItem.disabled then
                color = self.segmentDisabledColor
            else
                color = self.segmentActiveColor
            end
        end

        element:setImageColor(nil, color[1], color[2], color[3], color[4])
        element:setVisible(true)
    else
        element:setVisible(false)
    end
end

function RadialMenuElement:updateMenuItems()
    for i = 1, self.numSegments do
        local element = self.menuElements[i]
        local item = self.menuItems[i]

        if element ~= nil then
            if item ~= nil then
                element:setImageSlice(nil, item.iconSliceId)
                element:setDisabled(item.disabled)
                element:setVisible(not item.hidden)
            else
                element:setVisible(false)
            end
        end
    end
end

function RadialMenuElement:clearMenuItems()
    self.menuItems = {}
end

---@return RadialMenuItem
function RadialMenuElement:getSelectedMenuItem()
    return self.menuItems[self.selectedIndex]
end

---@param index? number
---@param suppressSound? boolean
---@param suppressCallback? boolean
function RadialMenuElement:setSelectedIndex(index, suppressSound, suppressCallback)
    if self.selectedIndex ~= index then
        local previousIndex = self.selectedIndex

        self.selectedIndex = index

        local previousElement = self.menuElements[previousIndex]

        if previousElement ~= nil then
            previousElement:setSelected(false)
        end

        local selectedElement = self.menuElements[index]

        if selectedElement ~= nil then
            selectedElement:setSelected(true)
        end

        self:updateSegmentElement()

        local selectedItem = self.menuItems[index]

        if not suppressCallback and self.menuItems[previousIndex] ~= selectedItem then
            if not suppressSound and self:getIsValidMenuItem(selectedItem) then
                self:playSample(self.itemSelectSample)
            end
            self:raiseCallback('onSelectionChangeCallback', selectedItem, index)
        end
    end
end

---@param item? RadialMenuItem
function RadialMenuElement:getIsValidMenuItem(item)
    return item ~= nil and not item.disabled and not item.hidden
end

---@return number
---@return number
---@return number length
function RadialMenuElement:getInputPositionDistance()
    local cx, cy = self:getCenter()
    local dx = self.inputPosX - cx
    local dy = (self.inputPosY - cy) / g_screenAspectRatio
    local distance = math.sqrt(dx * dx + dy * dy)

    return dx, dy, distance
end

---@return number?
function RadialMenuElement:getInputSegmentIndex()
    local dx, dy, length = self:getInputPositionDistance()

    if length < self.inputDeadzone then
        return
    end

    local angle = math.atan2(dy, dx)

    if angle < 0 then
        angle = angle + MATH_TWO_PI
    end

    angle = (MATH_TWO_PI * 0.25 - angle) % MATH_TWO_PI

    local segAngle = MATH_TWO_PI / self.numSegments
    local index = math.floor((angle + segAngle * 0.5) / segAngle) % self.numSegments

    return index + 1
end

function RadialMenuElement:update(dt)
    RadialMenuElement:superClass().update(self, dt)

    if self.isActive then
        self:setSelectedIndex(self:getInputSegmentIndex())
    end
end

function RadialMenuElement:draw(clipX1, clipY1, clipX2, clipY2)
    if not self.debugDisableMask then
        set2DMaskFromTexture(self.maskOverlay, true, self.absPosition[1], self.absPosition[2], self.absSize[1], self.absSize[2])
    end

    RadialMenuElement:superClass().draw(self, clipX1, clipY1, clipX2, clipY2)

    self:drawSegmentBorders()

    if not self.debugDisableMask then
        set2DMaskFromTexture(0, true, 0, 0, 0, 0)
    end
end

function RadialMenuElement:drawSegmentBorders()
    local cx, cy = self:getCenter()
    local borderWidth = self.segmentBorderWidth
    local borderColor = self.segmentBorderColor

    for _, pos in ipairs(self.menuElementsBorders) do
        drawLine2D(
            cx, cy,
            pos[1], pos[2],
            borderWidth,
            borderColor[1], borderColor[2], borderColor[3], borderColor[4]
        )
    end
end

---@param posX number
---@param posY number
function RadialMenuElement:mouseEvent(posX, posY)
    if self.isMouseMode then
        self.inputPosX = posX
        self.inputPosY = posY
    end
end

---@param value number
---@param isAnalog boolean
---@param isMouse boolean
function RadialMenuElement:onForwardAxisValueChanged(_, value, _, isAnalog, isMouse)
    if not self.isMouseMode and isAnalog and not isMouse then
        self.inputPosY = 0.5 + value * -0.5
    end
end

---@param value number
---@param isAnalog boolean
---@param isMouse boolean
function RadialMenuElement:onSideAxisValueChanged(_, value, _, isAnalog, isMouse)
    if not self.isMouseMode and isAnalog and not isMouse then
        self.inputPosX = 0.5 + value * 0.5
    end
end

function RadialMenuElement:onButtonPrimary()
    local selectedItem = self:getSelectedMenuItem()

    if self:getIsValidMenuItem(selectedItem) then
        if selectedItem.type == RadialMenuElement.ITEM_TYPE.CATEGORY then
            self:playSample(self.categoryClickSample)
        else
            self:playSample(self.actionClickSample)
        end
    end

    self:raiseCallback('onClickCallback', selectedItem, self.selectedIndex)
end

---@param inputMode table
function RadialMenuElement:onInputModeChanged(inputMode)
    self.isMouseMode = inputMode[1] == GS_INPUT_HELP_MODE_KEYBOARD

    self.inputPosX = 0.5
    self.inputPosY = 0.5

    g_inputBinding:setShowMouseCursor(self.isMouseMode)
end

function RadialMenuElement:activate()
    self:setSoundSuppressed(true)

    self:onInputModeChanged({ g_inputBinding:getLastInputMode() })

    g_messageCenter:subscribe(MessageType.INPUT_MODE_CHANGED, self.onInputModeChanged, self)

    self:registerActionEvents()

    if self.isMouseMode then
        wrapMousePosition(0.5, 0.5)
    end

    self:setSoundSuppressed(false)

    self.isActive = true
end

function RadialMenuElement:registerActionEvents()
    g_inputBinding:registerActionEvent(InputAction.CONSTRUCTION_ACTION_PRIMARY, self, self.onButtonPrimary, true, false, false, true)
    g_inputBinding:registerActionEvent(InputAction.AXIS_MOVE_SIDE_PLAYER, self, self.onSideAxisValueChanged, false, false, true, true)
    g_inputBinding:registerActionEvent(InputAction.AXIS_MOVE_FORWARD_PLAYER, self, self.onForwardAxisValueChanged, false, false, true, true)
end

function RadialMenuElement:deactivate()
    self.isActive = false

    g_inputBinding:removeActionEventsByTarget(self)
    g_messageCenter:unsubscribeAll(self)

    self:setSelectedIndex(nil, true, true)
end

---@param xmlFile number
---@param key string
function RadialMenuElement:loadFromXML(xmlFile, key)
    RadialMenuElement:superClass().loadFromXML(self, xmlFile, key)

    self:addCallback(xmlFile, key .. '#onClick', 'onClickCallback')
    self:addCallback(xmlFile, key .. '#onSelectionChange', 'onSelectionChangeCallback')

    self.numSegments = math.max(3, Utils.getNoNil(getXMLInt(xmlFile, key .. '#numSegments'), self.numSegments))
    local radius = getXMLString(xmlFile, key .. '#iconRadius')

    if radius ~= nil then
        self.iconRadius[1] = GuiUtils.getNormalizedXValue(radius, self.iconRadius[1])
        self.iconRadius[2] = GuiUtils.getNormalizedYValue(radius, self.iconRadius[2])
    end

    self.inputDeadzone = GuiUtils.getNormalizedValue(getXMLString(xmlFile, key .. '#inputDeadzone'), nil, self.inputDeadzone)

    self.itemSelectSample = Utils.getNoNil(GuiSoundPlayer.SOUND_SAMPLES[getXMLString(xmlFile, key .. '#selectItemSound')], self.itemSelectSample)
    self.actionClickSample = Utils.getNoNil(GuiSoundPlayer.SOUND_SAMPLES[getXMLString(xmlFile, key .. '#actionSound')], self.actionClickSample)
    self.categoryClickSample = Utils.getNoNil(GuiSoundPlayer.SOUND_SAMPLES[getXMLString(xmlFile, key .. '#categorySound')], self.categoryClickSample)

    self.segmentActiveColor = GuiUtils.getColorArray(getXMLString(xmlFile, key .. '#segmentActiveColor'), self.segmentActiveColor)
    self.segmentInactiveColor = GuiUtils.getColorArray(getXMLString(xmlFile, key .. '#segmentInactiveColor'), self.segmentInactiveColor)
    self.segmentDisabledColor = GuiUtils.getColorArray(getXMLString(xmlFile, key .. '#segmentDisabledColor'), self.segmentDisabledColor)

    self.segmentBorderColor = GuiUtils.getColorArray(getXMLString(xmlFile, key .. '#segmentBorderColor'), self.segmentBorderColor)
    self.segmentBorderWidth = GuiUtils.getNormalizedValue(getXMLString(xmlFile, key .. '#segmentBorderWidth'), nil, self.segmentBorderWidth)

    self.debugDisableMask = Utils.getNoNil(getXMLBool(xmlFile, key .. '#debugDisableMask'), self.debugDisableMask)
end

---@param profile GuiProfile
---@param applyProfile? boolean
function RadialMenuElement:loadProfile(profile, applyProfile)
    RadialMenuElement:superClass().loadProfile(self, profile, applyProfile)

    self.numSegments = math.max(3, Utils.getNoNil(profile:getNumber('numSegments'), self.numSegments))
    local radius = profile:getValue('iconRadius')

    if radius ~= nil then
        self.iconRadius[1] = GuiUtils.getNormalizedXValue(radius, self.iconRadius[1])
        self.iconRadius[2] = GuiUtils.getNormalizedYValue(radius, self.iconRadius[2])
    end

    self.inputDeadzone = GuiUtils.getNormalizedValue(profile:getValue('inputDeadzone'), nil, self.inputDeadzone)

    self.itemSelectSample = Utils.getNoNil(GuiSoundPlayer.SOUND_SAMPLES[profile:getValue('selectItemSound')], self.itemSelectSample)
    self.actionClickSample = Utils.getNoNil(GuiSoundPlayer.SOUND_SAMPLES[profile:getValue('actionSound')], self.actionClickSample)
    self.categoryClickSample = Utils.getNoNil(GuiSoundPlayer.SOUND_SAMPLES[profile:getValue('categorySound')], self.categoryClickSample)

    self.segmentActiveColor = GuiUtils.getColorArray(profile:getValue('segmentActiveColor'), self.segmentActiveColor)
    self.segmentInactiveColor = GuiUtils.getColorArray(profile:getValue('segmentInactiveColor'), self.segmentInactiveColor)
    self.segmentDisabledColor = GuiUtils.getColorArray(profile:getValue('segmentDisabledColor'), self.segmentDisabledColor)

    self.segmentBorderColor = GuiUtils.getColorArray(profile:getValue('segmentBorderColor'), self.segmentBorderColor)
    self.segmentBorderWidth = GuiUtils.getNormalizedValue(profile:getValue('segmentBorderWidth'), nil, self.segmentBorderWidth)

    self.debugDisableMask = Utils.getNoNil(profile:getBool('debugDisableMask'), self.debugDisableMask)
end

Gui.registerGuiElement('PCRadialMenu', RadialMenuElement)
Gui.registerGuiElementProcFunction("PCRadialMenu", Gui.assignPlaySampleCallback)
