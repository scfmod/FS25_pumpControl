---@class GestureShape
---@field node number
---@field index number
---@field visible boolean
---@field scale number
---@field color number[]
GestureShape = {}

GestureShape.SHAPES_FILENAME = g_modDirectory .. 'data/assets/helperShapes/helperShapes.i3d'

GestureShape.COLOR = {
    DEFAULT = { 0.33716, 0.55834, 0.0003, 1 },
    -- INFO = { 0.7, 0.7, 0.7, 1 },
    INFO = { 0.33716, 0.55834, 0.0003, 1 },
    NOT_ALLOWED = { 1, 0, 0, 1 }
}

---@type table<UmbilicalWrenchAction, number>
GestureShape.ACTION_TYPE_TO_INDEX = {
    [UmbilicalWrenchAction.HOSE_ATTACH_CONNECTOR] = 1,
    [UmbilicalWrenchAction.HOSE_DETACH_CONNECTOR] = 1,
    [UmbilicalWrenchAction.CONNECTOR_INFO] = 1,
}

local GestureShape_mt = Class(GestureShape)

---@return GestureShape
---@nodiscard
function GestureShape.new()
    ---@type GestureShape
    local self = setmetatable({}, GestureShape_mt)

    self.visible = false
    self.index = 0
    self.scale = 1
    self.color = GestureShape.COLOR.DEFAULT

    addConsoleCommand('pcSetActionColor', '', 'consoleSetActionColor', self, 'name; r [0..1]; g [0..1]; b [0..1]; [intensity [0..2]]')

    self:loadShapes()

    return self
end

---@param name? string
---@param r? string
---@param g? string
---@param b? string
---@param intensity? string
function GestureShape:consoleSetActionColor(name, r, g, b, intensity)
    local color = GestureShape.COLOR[name]

    if color ~= nil then
        color[1] = tonumber(r) or color[1]
        color[2] = tonumber(g) or color[2]
        color[3] = tonumber(b) or color[3]
        color[4] = tonumber(intensity) or color[4]

        self:updateColor()
    else
        return string.format('Unknown entry "%*" (DEFAULT, INFO, NOT_ALLOWED)', name)
    end
end

function GestureShape:loadShapes()
    local node = g_i3DManager:loadSharedI3DFile(GestureShape.SHAPES_FILENAME, false, false)

    if node ~= nil then
        link(getRootNode(), node)
        self.node = node
        setVisibility(node, false)

        for i = 0, getNumOfChildren(self.node) - 1 do
            if i ~= self.index then
                setVisibility(getChildAt(self.node, i), false)
            end
        end

        self:updateColor()
        -- self:setColor(GestureShape.COLOR.DEFAULT)
    end
end

---@param index number
function GestureShape:setShapeByIndex(index)
    if index ~= self.index then
        local childNode = getChildAt(self.node, index)

        if childNode ~= nil then
            setVisibility(getChildAt(self.node, self.index), false)
            self.index = index
            setVisibility(childNode, true)
        end
    end
end

---@param isVisible boolean
function GestureShape:setIsVisible(isVisible)
    setVisibility(self.node, isVisible)
end

---@param queryData UmbilicalWrenchQueryData
function GestureShape:setColorByQueryData(queryData)
    if queryData.action == UmbilicalWrenchAction.CONNECTOR_INFO then
        self:setColor(GestureShape.COLOR.INFO)
    elseif not queryData.isAllowed then
        self:setColor(GestureShape.COLOR.NOT_ALLOWED)
    else
        self:setColor(GestureShape.COLOR.DEFAULT)
    end
end

---@param queryData UmbilicalWrenchQueryData
function GestureShape:setShapeTypeByQueryData(queryData)
    local index = GestureShape.ACTION_TYPE_TO_INDEX[queryData.action] or 0
    self:setShapeByIndex(index)
end

---@param node number
function GestureShape:setPositionAndRotation(node)
    local x, y, z = getWorldTranslation(node)
    local rx, ry, rz = getWorldRotation(node)

    setWorldTranslation(self.node, x, y, z)
    setWorldRotation(self.node, rx, ry, rz)
end

---@param x number
---@param y number
---@param z number
---@deprecated
function GestureShape:setPosition(x, y, z)
    setWorldTranslation(self.node, x, y, z)
end

---@param scale number
function GestureShape:setScale(scale)
    scale = scale or 1

    if self.scale ~= scale then
        self.scale = scale

        setScale(self.node, scale, scale, scale)
    end
end

---@param color number[]
function GestureShape:setColor(color)
    if self.color ~= color then
        self.color = color

        local childNode = getChildAt(self.node, self.index)

        setShaderParameter(childNode, 'colorScale', color[1], color[2], color[3], 0, true)
        setShaderParameter(childNode, 'lightControl', color[4] or 1, 0, 0, 0, true)
    end
end

function GestureShape:updateColor()
    local color = self.color
    local childNode = getChildAt(self.node, self.index)

    setShaderParameter(childNode, 'colorScale', color[1], color[2], color[3], 0, true)
    setShaderParameter(childNode, 'lightControl', color[4] or 1, 0, 0, 0, true)
end
