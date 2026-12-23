UmbilicalHose.alignConnector = Utils.overwrittenFunction(UmbilicalHose.alignConnector,
    ---@param connectorPoint? UmbilicalHosePoint
    ---@param superFunc function
    ---@param directionPoint? UmbilicalHosePoint
    ---@param positionPoint? UmbilicalHosePoint
    function (connectorPoint, superFunc, directionPoint, positionPoint)
        superFunc(connectorPoint, directionPoint, positionPoint)

        -- Make sure we don't scale it when another connector is linked
        if connectorPoint ~= nil and connectorPoint.connectorNode ~= nil and connectorPoint.connectorVisualParentPoint == nil then
            ModUtils.scaleConnectorNode(connectorPoint.connectorNode, connectorPoint:getDiameterScale())
        end
    end
)

---@param scale number
function UmbilicalHose:setDiameterScale(scale)
    self.diameterScale = scale or 1
    self.groundYOffset = math.max(UmbilicalHosePBDSkeleton.GROUND_Y_OFFSET * self.diameterScale, UmbilicalHosePBDSkeleton.GROUND_Y_OFFSET)

    ---@param point UmbilicalHosePoint
    local function fn(point)
        point:setDiameterScale(self.diameterScale)
    end

    self:iteratePoints(fn)
end

---@return number
---@nodiscard
function UmbilicalHose:getDiameterScale()
    return self.diameterScale or 1
end

---@param typeId string
function UmbilicalHose:setConnectorTypeId(typeId)
    self.connectorTypeId = typeId

    ---@param point UmbilicalHosePoint
    local function fn(point)
        point:setConnectorTypeId(typeId)
    end

    self:iteratePoints(fn)
end

---@return string
---@nodiscard
function UmbilicalHose:getConnectorTypeId()
    return self.connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end

-- Called by UmbilicalHose:addPointByNode()
UmbilicalHose.initializePointVisuals = Utils.overwrittenFunction(UmbilicalHose.initializePointVisuals,
    ---@param self UmbilicalHose
    ---@param superFunc function
    ---@param point? UmbilicalHosePoint
    ---@param ... any
    function (self, superFunc, point, ...)
        if point ~= nil then
            point.diameterScale = self:getDiameterScale()
            point.connectorTypeId = self:getConnectorTypeId()
        end

        superFunc(self, point, ...)
    end
)

-- Called by UmbilicalHose:setEndpointConnectorVisualConnectionOffset()
---@param atTail boolean
---@param offset? number
---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalHose:setEndpointConnectorVisualOffset(atTail, offset)
    offset = offset or 0

    ---@type UmbilicalHosePoint?
    local point = self:getControlListNode(atTail)

    if point ~= nil then
        return point:setConnectorVisualOffset(offset * self:getDiameterScale())
    end

    return false
end
