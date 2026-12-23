---@param typeId string
function UmbilicalReelStartHose:setConnectorTypeId(typeId)
    if self.connectorTypeId ~= typeId then
        local previousTypeId = self.connectorTypeId
        self.connectorTypeId = typeId

        if self.connectorNode == nil or not entityExists(self.connectorNode) or (previousTypeId == nil and typeId == PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR) then
            return
        end

        local connectorNode = g_pumpsAndHoses.umbilicalShapeNodePool:borrowNodeByKeyOrDefault(typeId)

        if connectorNode ~= nil then
            local previousNode = self:releaseConnectorNode()

            link(self.connectorTargetNode, connectorNode)
            self.connectorNode = connectorNode

            setTranslation(connectorNode, 0, 0, 0)
            setRotation(connectorNode, 0, 0, 0)
            setVisibility(connectorNode, self.isVisible)

            if not g_pumpsAndHoses.umbilicalShapeNodePool:returnNode(previousNode) then
                delete(previousNode)
            end
        end
    end
end

UmbilicalReelStartHose.updateGeometry = Utils.overwrittenFunction(UmbilicalReelStartHose.updateGeometry,
    ---@param self UmbilicalReelStartHose
    ---@param superFunc function
    ---@param params table
    function (self, superFunc, params)
        local scale = self.diameterScale or 1
        local saved = HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE

        HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE = HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE * scale
        superFunc(self, params)
        HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE = saved
    end
)
