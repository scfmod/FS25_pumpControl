---@class HUDProgressBarElement : GuiElement
---@field superClass fun(): GuiElement
---@field fillElement BitmapElement
---@field value number
---@field isHorizontal boolean
---@field clipOffsetX number
---@field clipOffsetY number
HUDProgressBarElement = {}


local HUDProgressBarElement_mt = Class(HUDProgressBarElement, GuiElement)

---@return HUDProgressBarElement
---@nodiscard
function HUDProgressBarElement.new(target)
    ---@type HUDProgressBarElement
    local self = GuiElement.new(target, HUDProgressBarElement_mt)

    self.isHorizontal = true
    self.clipOffsetY = 0
    self.clipOffsetX = 0
    self.value = 0

    return self
end

---@param xmlFile number
---@param key string
function HUDProgressBarElement:loadFromXML(xmlFile, key)
    HUDProgressBarElement:superClass().loadFromXML(self, xmlFile, key)

    self.isHorizontal = Utils.getNoNil(getXMLBool(xmlFile, key .. '#isHorizontal'), self.isHorizontal)
    self.clipOffsetY = GuiUtils.getNormalizedXValue(getXMLString(xmlFile, key .. '#clipOffsetY'), self.clipOffsetY)
    self.clipOffsetX = GuiUtils.getNormalizedYValue(getXMLString(xmlFile, key .. '#clipOffsetX'), self.clipOffsetX)
end

---@param profile GuiProfile
---@param applyProfile any
function HUDProgressBarElement:loadProfile(profile, applyProfile)
    HUDProgressBarElement:superClass().loadProfile(self, profile, applyProfile)

    self.isHorizontal = profile:getBool('isHorizontal', self.isHorizontal)
    self.clipOffsetY = GuiUtils.getNormalizedXValue(profile:getValue('clipOffsetY'), self.clipOffsetY)
    self.clipOffsetX = GuiUtils.getNormalizedYValue(profile:getValue('clipOffsetX'), self.clipOffsetX)
end

function HUDProgressBarElement:onGuiSetupFinished()
    self.fillElement = self.elements[1]
end

---@param value number
function HUDProgressBarElement:setValue(value)
    self.value = value
end

---@param color number[]
function HUDProgressBarElement:setColor(color)
    local r, g, b, a = unpack(color)
    self.fillElement:setImageColor(nil, r, g, b, a or 1)
end

function HUDProgressBarElement:draw()
    local clipOffsetX, clipOffsetY = self.clipOffsetX, self.clipOffsetY
    local clipX1, clipY1 = self.absPosition[1] + clipOffsetX, self.absPosition[2] + clipOffsetY
    local clipX2, clipY2

    if self.isHorizontal then
        clipX2, clipY2 = self.absPosition[1] + (self.absSize[1] - clipOffsetX * 2) * self.value + clipOffsetX, self.absPosition[2] + self.absSize[2] - clipOffsetY
    else
        clipX2, clipY2 = self.absPosition[1] + self.absSize[1] - clipOffsetX, self.absPosition[2] + (self.absSize[2] - clipOffsetY * 2) * self.value + clipOffsetY
    end

    self.fillElement:draw(clipX1, clipY1, clipX2, clipY2)
end

Gui.registerGuiElement('PCHUDProgressBarElement', HUDProgressBarElement)
