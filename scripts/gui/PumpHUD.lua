---@class PumpHUD
---@field posX number
---@field posy number
---
---@field boxLayout BoxLayoutElement
---@field pumpElement GuiElement
---@field loadProgressBar HUDProgressBarElement
---@field loadProgressBarText TextElement
---@field inputElement GuiElement
---@field inputProgressBar HUDProgressBarElement
---@field inputHoseIcon BitmapElement
---@field outputElements GuiElement[]
---@field outputProgressBars HUDProgressBarElement[]
---@field outputHoseIcon BitmapElement
---@field pumpAnimation HUDAnimationElement
---@field pumpCirculation BitmapElement
---@field fillTypeIcon BitmapElement
---@field fillTypeText TextElement
PumpHUD = {}
PumpHUD.XML_FILENAME = g_modDirectory .. 'data/xml/PumpHUD.xml'

local PumpHUD_mt = Class(PumpHUD)

---@return PumpHUD
---@nodiscard
function PumpHUD.new()
    ---@type PumpHUD
    local self = setmetatable({}, PumpHUD_mt)

    self.posX, self.posY = 0.5, 0.5

    return self
end

function PumpHUD:load()
    ---@type XMLFile?
    local xmlFile = XMLFile.load('pumpHud', PumpHUD.XML_FILENAME)

    if xmlFile == nil then
        Logging.error('PumpHUD:load() Failed to load HUD file "%s"', PumpHUD.XML_FILENAME)
        return
    end

    self:loadFromXMLFile(xmlFile, 'HUD.BoxLayout')

    xmlFile:delete()
end

---@param xmlFile XMLFile
---@param key string
function PumpHUD:loadFromXMLFile(xmlFile, key)
    g_gui:loadProfileSet(xmlFile.handle, 'HUD.GuiProfiles', g_gui.presets)

    self.elements = {}

    self.boxLayout = BoxLayoutElement.new()
    self.boxLayout:loadFromXML(xmlFile.handle, key)

    self:loadHUDElements(xmlFile, key, self.boxLayout)

    self.boxLayout:updateAbsolutePosition()
    self.boxLayout:onGuiSetupFinished()

    self.posX, self.posY = self.boxLayout.absPosition[1], self.boxLayout.absPosition[2]
end

function PumpHUD:delete()
    if self.boxLayout ~= nil then
        self.boxLayout:delete()
        self.boxLayout = nil
    end
end

---@param xmlFile XMLFile
---@param xmlKey string
---@param parent GuiElement
function PumpHUD:loadHUDElements(xmlFile, xmlKey, parent)
    for index = 0, getXMLNumOfChildren(xmlFile.handle, xmlKey) - 1 do
        local key = string.format('%s.*(%i)', xmlKey, index)
        local typeName = getXMLElementName(xmlFile.handle, key)
        local class = Gui.CONFIGURATION_CLASS_MAPPING[typeName:upper()]

        if class == nil then
            Logging.xmlError(xmlFile, 'Invalid HUD element "%s" (%s)', tostring(class), key)
            return
        end

        ---@type GuiElement
        local element = class.new()

        element.typeName = typeName
        element.handleFocus = false
        element.soundDisabled = true

        parent:addElement(element)
        element:loadFromXML(xmlFile.handle, key)

        self:loadHUDElements(xmlFile, key, element)

        self:onCreateElement(element)
    end
end

---@param element GuiElement
function PumpHUD:onCreateElement(element)
    if element.id ~= nil then
        local index, varName = GuiElement.extractIndexAndNameFromID(element.id)

        if index ~= nil then
            if self[varName] == nil then
                self[varName] = {}
            end
            self[varName][index] = element
        else
            self[varName] = element
        end
    end
end

---@param posX any
---@param posY any
function PumpHUD:setPosition(posX, posY)
    self.boxLayout:setAbsolutePosition(posX, posY)
    self.posX, self.posY = self.boxLayout.absPosition[1], self.boxLayout.absPosition[2]
end

---@return number
---@return number
function PumpHUD:getPosition()
    return self.posX, self.posY
end

---@param vehicle Pump
function PumpHUD:updateDisplay(vehicle)
    ---@type Pump_spec
    local spec = vehicle[Pump.SPEC_NAME]

    ---@type FillTypeObject
    local fillType = g_fillTypeManager:getFillTypeByIndex(vehicle:getPumpFillType())

    if fillType ~= nil then
        self.fillTypeIcon:setVisible(true)
        self.fillTypeIcon:setImageFilename(fillType.hudOverlayFilename)
        self.fillTypeText:setText(fillType.title)
    else
        self.fillTypeIcon:setVisible(false)
    end

    local pumpLoad = vehicle:getPumpLoad()

    self.pumpElement:setDisabled(not spec.isActive)
    self.pumpAnimation:setAnimationSpeedModifier(pumpLoad)

    self.pumpCirculation:setVisible(spec.isActive and spec.isCirculating)

    self.loadProgressBar:setValue(pumpLoad)
    self.loadProgressBarText:setText(string.format('Load: %i%%', 100 * pumpLoad))

    local input = spec.input
    self:updateInputFillUnitDisplay(vehicle, input)

    local outputs = spec.outputs
    local foundValidOutput = false
    for i = 1, 4 do
        local output = outputs[i]
        if self:updateOutputFillUnitDisplay(vehicle, output, i) then
            foundValidOutput = true
        end
    end

    self.outputHoseIcon:setVisible(foundValidOutput)

    local iconRotation = spec.direction == PumpDirection.REVERSE and math.pi or 0
    self.inputHoseIcon:setImageRotation(iconRotation)
    self.outputHoseIcon:setImageRotation(iconRotation)
end

---@param vehicle Pump
---@param connector PumpConnector
function PumpHUD:updateInputFillUnitDisplay(vehicle, connector)
    local fillLevelPct = connector.isValid and connector.object:getFillUnitFillLevelPercentage(connector.fillUnit) or nil

    if connector.connectorId ~= nil then
        self.inputHoseIcon:setVisible(vehicle:getIsPumpConnectorHoseConnected(connector))
    else
        self.inputHoseIcon:setVisible(true)
    end

    self.inputElement:setDisabled(not connector.isValid)
    self.inputProgressBar:setValue(fillLevelPct or 0)
end

---@param vehicle Pump
---@param connector? PumpConnector
---@param index number
---@return boolean
function PumpHUD:updateOutputFillUnitDisplay(vehicle, connector, index)
    if connector ~= nil then
        local fillLevelPct = connector.isValid and connector.object:getFillUnitFillLevelPercentage(connector.fillUnit) or nil

        self.outputElements[index]:setDisabled(not connector.isValid)
        self.outputElements[index]:setVisible(true)
        self.outputProgressBars[index]:setValue(fillLevelPct or 0)

        if connector.connectorId ~= nil then
            return vehicle:getIsPumpConnectorHoseConnected(connector)
        end

        return true
    else
        self.outputElements[index]:setVisible(false)
        return false
    end
end

---@param vehicle Pump
function PumpHUD:draw(vehicle)
    if self.boxLayout ~= nil then
        self:updateDisplay(vehicle)
        self.boxLayout:draw()
    end
end
