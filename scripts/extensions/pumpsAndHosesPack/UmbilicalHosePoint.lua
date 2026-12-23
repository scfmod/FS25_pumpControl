---@param scale number
function UmbilicalHosePoint:setDiameterScale(scale)
    self.diameterScale = scale or 1

    if self.hose ~= nil then
        self.hose:setDiameterScale(self.diameterScale)
    end

    -- Make sure we don't scale it when another connector is linked
    if self.connectorNode ~= nil and self.connectorVisualParentPoint == nil then
        ModUtils.scaleConnectorNode(self.connectorNode, self.diameterScale)
    end
end

---@return number
---@nodiscard
function UmbilicalHosePoint:getDiameterScale()
    return self.diameterScale or 1
end

---@param typeId string
function UmbilicalHosePoint:setConnectorTypeId(typeId)
    if self.connectorTypeId ~= typeId then
        self.connectorTypeId = typeId

        if self.hose ~= nil then
            self.hose:setConnectorTypeId(typeId)
        end

        if self.isClient and self.connectorNode ~= nil then
            local connectorVisualParentPoint = self.connectorVisualParentPoint

            if entityExists(self.connectorNode) then
                local tx, ty, tz = getTranslation(self.connectorNode)
                local rx, ry, rz = getRotation(self.connectorNode)
                local visible = getVisibility(self.connectorNode)

                self:deleteConnector()
                self:createConnector()

                if self.connectorNode ~= nil and entityExists(self.connectorNode) then
                    setTranslation(self.connectorNode, tx, ty, tz)
                    setRotation(self.connectorNode, rx, ry, rz)
                    setVisibility(self.connectorNode, visible)
                end
            else
                self:deleteConnector()
                self:createConnector()
            end


            if connectorVisualParentPoint ~= nil and connectorVisualParentPoint.node ~= nil and entityExists(connectorVisualParentPoint.node) then
                self:linkConnectorVisualTo(connectorVisualParentPoint, UmbilicalHose.CONNECTED_CONNECTOR_PIVOT_DISTANCE)
            end
        end
    end
end

---@return string
---@nodiscard
function UmbilicalHosePoint:getConnectorTypeId()
    return self.connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end

UmbilicalHosePoint.createHose = Utils.overwrittenFunction(UmbilicalHosePoint.createHose,
    ---@param self UmbilicalHosePoint
    ---@param superFunc function
    ---@param type? string
    ---@param linkNode? number
    function (self, superFunc, type, linkNode)
        superFunc(self, type, linkNode)
        if self.hose ~= nil then
            if self.diameterScale ~= nil then
                self.hose:setDiameterScale(self.diameterScale)
            end

            if self.connectorTypeId ~= nil then
                self.hose:setConnectorTypeId(self.connectorTypeId)
            end
        end
    end
)

UmbilicalHosePoint.createConnector = Utils.overwrittenFunction(UmbilicalHosePoint.createConnector,
    ---@param self UmbilicalHosePoint
    ---@param superFunc function
    function (self, superFunc)
        if not self.isClient then
            return
        end

        if self.connectorNode == nil and self.shapeNodePool ~= nil then
            local connectorTypeId = self:getConnectorTypeId()
            local connectorNode = self.shapeNodePool:borrowNodeByKeyOrDefault(connectorTypeId)

            if connectorNode ~= nil then
                self.connectorNode = connectorNode
                link(self.node, self.connectorNode)

                -- Make sure we don't scale it when another connector is linked
                if self.connectorVisualParentPoint == nil then
                    ModUtils.scaleConnectorNode(connectorNode, self:getDiameterScale())
                end
            end
        end
    end
)

UmbilicalHosePoint.linkConnectorVisualTo = Utils.overwrittenFunction(UmbilicalHosePoint.linkConnectorVisualTo,
    ---@param self UmbilicalHosePoint
    ---@param superFunc function
    ---@param parentPoint? UmbilicalHosePoint
    ---@param distance? number
    ---@return boolean
    function (self, superFunc, parentPoint, distance)
        local linked = superFunc(self, parentPoint, distance)

        -- If superFunc() returns true, self.connectorNode is valid
        if linked then
            setScale(self.connectorNode, 1, 1, 1)
        end

        return linked
    end
)

UmbilicalHosePoint.unlinkConnectorVisual = Utils.overwrittenFunction(UmbilicalHosePoint.unlinkConnectorVisual,
    ---@param self UmbilicalHosePoint
    ---@param superFunc function
    ---@return boolean
    function (self, superFunc)
        local changed = superFunc(self)

        -- Make sure we don't scale it when another connector is linked
        if self.connectorNode ~= nil and self.connectorVisualParentPoint == nil and entityExists(self.connectorNode) then
            ModUtils.scaleConnectorNode(self.connectorNode, self:getDiameterScale())
        end

        return changed
    end
)
