---@param scale number
function HoseBase:setDiameterScale(scale)
    self.diameterScale = scale or 1
    self:updateLengthShader()
end

---@return number
---@nodiscard
function HoseBase:getDiameterScale()
    return self.diameterScale or 1
end

---@param typeId string
function HoseBase:setConnectorTypeId(typeId)
    self.connectorTypeId = typeId
end

---@return string
function HoseBase:getConnectorTypeId()
    return self.connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end

---@diagnostic disable-next-line: duplicate-set-field
function HoseBase:updateLengthShader()
    if self.mesh ~= nil and self.canCompute then
        setShaderParameter(self.mesh, HoseBase.LENGTH_SHADER_PARAMETER, self.sourceMeshLength or self.length, self:getDiameterScale(), 0, 0, false)
        local radius = math.max(math.ceil(self.length), 1) * 0.5
        self:setMeshBoundingSphere(0, 0, radius, radius)
    end
end

---@diagnostic disable-next-line: duplicate-set-field
function HoseBase:getTerrainLimitedYPosition(x, y, z)
    local yOffset = HoseBase.Y_OFFSET * self:getDiameterScale()
    local terrainY = getTerrainHeightAtWorldPos(g_currentMission.terrainRootNode, x, 0, z)
    self.correctedY = -1
    raycastClosest(x, y + yOffset, z, 0, -1, 0, 5, 'groundRaycastCallback', self, CollisionFlag.TERRAIN + CollisionFlag.STATIC_OBJECT)
    return math.max(terrainY, self.correctedY) + yOffset
end
