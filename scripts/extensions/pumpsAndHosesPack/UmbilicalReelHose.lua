---@param diameter number
function UmbilicalReelHose:setHoseDiameter(diameter)
    self.hoseDiameter = diameter or PumpControl.DEFAULT_HOSE_DIAMETER
end

---@return number
---@nodiscard
function UmbilicalReelHose:getHoseDiameter()
    return self.hoseDiameter or PumpControl.DEFAULT_HOSE_DIAMETER
end

---@param typeId string
function UmbilicalReelHose:setHoseConnectorTypeId(typeId)
    self.hoseConnectorTypeId = typeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end

---@return string
---@nodiscard
function UmbilicalReelHose:getHoseConnectorTypeId()
    return self.hoseConnectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end
