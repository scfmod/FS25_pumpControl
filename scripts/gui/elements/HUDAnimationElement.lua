---@class HUDAnimationElement : BitmapElement
---@field superClass fun(): BitmapElement
---@field mode HUDAnimationMode
---@field animationRotation number
---@field animationSpeed number
---@field animationTimer number
---@field animationSpeedModifier number
---@field direction number
HUDAnimationElement = {}

---@enum HUDAnimationMode
HUDAnimationMode = {
    ROTATION = 1,
    UV_SHIFT = 2 -- Not implemented yet
}

local HUDAnimationElement_mt = Class(HUDAnimationElement, BitmapElement)

function HUDAnimationElement.new(target)
    ---@type HUDAnimationElement
    local self = BitmapElement.new(target, HUDAnimationElement_mt)

    self.mode = HUDAnimationMode.ROTATION

    self.direction = 1
    self.animationSpeed = -0.01
    self.animationRotation = 0
    self.animationSpeedModifier = 1

    return self
end

---@param xmlFile number
---@param key string
function HUDAnimationElement:loadFromXML(xmlFile, key)
    HUDAnimationElement:superClass().loadFromXML(self, xmlFile, key)

    self.animationSpeed = Utils.getNoNil(getXMLInt(xmlFile, key .. '#animationSpeed'), self.animationSpeed * 1000) / 1000
end

---@param profile GuiProfile
---@param applyProfile any
function HUDAnimationElement:loadProfile(profile, applyProfile)
    HUDAnimationElement:superClass().loadProfile(self, profile, applyProfile)

    self.animationSpeed = profile:getNumber('animationSpeed', self.animationSpeed * 1000) / 1000
end

---@param value number
function HUDAnimationElement:setAnimationSpeedModifier(value)
    self.animationSpeedModifier = value
end

---@param value number 1/-1
function HUDAnimationElement:setDirection(value)
    self.direction = value
end

function HUDAnimationElement:draw()
    if self.animationTimer == nil then
        self.animationTimer = g_time
    else
        local dt = g_time - self.animationTimer
        self.animationTimer = g_time
        self.animationRotation = self.animationRotation + self.animationSpeed * self.animationSpeedModifier * dt * self.direction

        self:setImageRotation(self.animationRotation)

        -- local x = self.absSize[1] * self.pivot[1]
        -- local y = self.absSize[2] * self.pivot[2]

        -- GuiOverlay.setRotation(self.overlay, self.animationRotation, x, y)
    end

    HUDAnimationElement:superClass().draw(self)
end

Gui.registerGuiElement('PCHUDAnimationElement', HUDAnimationElement)
