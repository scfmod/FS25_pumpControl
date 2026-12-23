---@param typeId string
function UmbilicalReelEndHose:setConnectorTypeId(typeId)
    if self.connectorTypeId ~= typeId then
        local previousTypeId = self.connectorTypeId
        self.connectorTypeId = typeId

        if self.connectorNode == nil or not entityExists(self.connectorNode) or (previousTypeId == nil and typeId == PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR) then
            return
        end

        local connectorNode = g_pumpsAndHoses.umbilicalShapeNodePool:borrowNodeByKeyOrDefault(typeId)

        if connectorNode ~= nil then
            local previousNode = self:releaseConnectorNode()

            link(self.targetNode, connectorNode)
            self.connectorNode = connectorNode

            self:updateConnectorVisual()
            setRotation(connectorNode, 0, 0, 0)
            setVisibility(connectorNode, self.isVisible)

            if not g_pumpsAndHoses.umbilicalShapeNodePool:returnNode(previousNode) then
                delete(previousNode)
            end
        end
    end
end
