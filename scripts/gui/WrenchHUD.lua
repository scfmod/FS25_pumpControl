---@class WrenchHUD
---@field container GuiElement
---@field boxLayout BoxLayoutElement
---@field textItem BitmapElement
---@field text TextElement
---@field titleItem BitmapElement
---@field title TextElement
---@field diameterItem BitmapElement
---@field diameter TextElement
---@field iconArrow BitmapElement
---@field paddingX number
---@field offsetY number
---@field marginX number
---
---@field disabled boolean
WrenchHUD = {}
WrenchHUD.XML_FILENAME = g_modDirectory .. 'data/xml/WrenchHUD.xml'

local WrenchHUD_mt = Class(WrenchHUD)

---@return WrenchHUD
---@nodiscard
function WrenchHUD.new()
    ---@type WrenchHUD
    local self = setmetatable({}, WrenchHUD_mt)

    self.paddingX = 0
    self.offsetY = 0
    self.disabled = false
    self.marginX = GuiUtils.getNormalizedXValue('32px', 0)

    return self
end

function WrenchHUD:delete()
    if self.container ~= nil then
        self.container:delete()
        self.container = nil
    end
end

function WrenchHUD:load()
    ---@type XMLFile?
    local xmlFile = XMLFile.load('wrenchHUD', WrenchHUD.XML_FILENAME)

    if xmlFile == nil then
        Logging.error('WrenchHUD:load() Failed to load HUD file "%s"', WrenchHUD.XML_FILENAME)
        return
    end

    self:loadFromXMLFile(xmlFile, 'HUD.GuiElement')

    xmlFile:delete()
end

---@param xmlFile XMLFile
---@param key string
function WrenchHUD:loadFromXMLFile(xmlFile, key)
    g_gui:loadProfileSet(xmlFile.handle, 'HUD.GuiProfiles', g_gui.presets)

    self.offsetY = GuiUtils.getNormalizedYValue(xmlFile:getString('HUD#offsetY'), 0)
    self.paddingX = GuiUtils.getNormalizedXValue(xmlFile:getString('HUD#paddingX'), 0)

    self.elements = {}

    self.container = GuiElement.new()
    self.container:loadFromXML(xmlFile.handle, key)

    self:loadHUDElements(xmlFile, key, self.container)

    self.container:updateAbsolutePosition()
    self.container:onGuiSetupFinished()
end

---@param xmlFile XMLFile
---@param xmlKey string
---@param parent GuiElement
function WrenchHUD:loadHUDElements(xmlFile, xmlKey, parent)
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
function WrenchHUD:onCreateElement(element)
    if element.id ~= nil then
        self[element.id] = element
    end
end

---@param x number
---@param y number
---@param z number
---@return number x
---@return number y
function WrenchHUD:getScreenPosition(x, y, z)
    local sx, sy, sz = project(x, y, z)

    if (sx < 0 or sx > 1) and (sy < 0 or sy > 1) then
        return 0.5, 0
    end

    return math.clamp(sx, 0, 1), math.clamp(sy, 0, 1)
end

---@param disabled boolean
function WrenchHUD:setDisabled(disabled)
    if self.disabled ~= disabled then
        self.disabled = disabled

        self.boxLayout:setDisabled(disabled)
    end
end

---@param diameter? number
function WrenchHUD:setDiameter(diameter)
    if diameter ~= nil then
        self.diameter:setText(string.format('%d"', diameter))
        self.diameterItem:setVisible(true)
    else
        self.diameterItem:setVisible(false)
    end
end

---@param title string
function WrenchHUD:setTitle(title)
    self.title:setText(title)
end

---@param text? string
function WrenchHUD:setText(text)
    if text ~= nil then
        self.textItem:setVisible(true)
        self.text:setText(text)
    else
        self.textItem:setVisible(false)
    end
end

---@param queryData UmbilicalWrenchQueryData
function WrenchHUD:updateTexts(queryData)
    local title = UmbilicalHoseWrenchExtension.L10N_ACTION_STRING[queryData.action] or 'N/A'

    self:setDiameter(queryData.diameter)
    self:setTitle(title)
    self:setText(queryData.name)

    local width = self.title:getTextWidth()

    if queryData.name ~= nil then
        width = math.max(width, self.text:getTextWidth())
    end

    width = width + self.paddingX * 2


    self.boxLayout:setSize(width, nil, true)
    self.textItem:setSize(width)
    self.titleItem:setSize(width)
    self.text:setSize(width)
    self.boxLayout:invalidateLayout()

    self.container:setSize(self.boxLayout.absSize[1], self.boxLayout.absSize[2], true)

    return width
end

---@param queryData UmbilicalWrenchQueryData
function WrenchHUD:draw(queryData)
    if queryData.node ~= nil and entityExists(queryData.node) then
        self:setDisabled(not queryData.isAllowed)
        local width = self:updateTexts(queryData)

        local halfWidth = width / 2

        local worldPosX, worldPosY, worldPosZ = getWorldTranslation(queryData.node)
        local x, y = self:getScreenPosition(worldPosX, worldPosY, worldPosZ)
        x = math.clamp(x, halfWidth + self.marginX, 1 - halfWidth - self.marginX)

        self.container:setPosition(x - halfWidth, y + self.offsetY)
        self.container:draw()
    end
end
