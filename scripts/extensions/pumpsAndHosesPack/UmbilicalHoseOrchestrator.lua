function UmbilicalHoseOrchestrator:drainHoseLiquidLocal()
    self.liquidFillAmount = 0
    self.liquidIsDraining = false
    self.liquidTransitionActive = false
    self.liquidTransitionSpeed = 0
    self.liquidFillFrontDistance = 0
    self.liquidDrainFrontDistance = 0

    self:applyLiquidState()
    self:raiseLiquidStateDirty()
end

function UmbilicalHoseOrchestrator:drainHoseLiquid()
    self:iterateConnectedHoses(
    ---@param hose UmbilicalHoseOrchestrator
        function (hose)
            hose:drainHoseLiquidLocal()
        end
    )
end

function UmbilicalHoseOrchestrator:searchObjectConnector(root, predicate, atConnectorType, visitedHoses)
    if root == nil then
        return nil
    end
    visitedHoses = visitedHoses or {}
    if visitedHoses[self] then
        return nil
    else
        visitedHoses[self] = true
        local foundObject = nil
        local foundConnectorType = nil
        local foundConnectorId = nil
        self:iterateConnectorInfo(function (info, connectorType)
            if connectorType ~= atConnectorType and (info.object ~= nil and info.object ~= root) then
                local hose, hoseConnectorType, passThroughObject = self:getConnectedHoseThroughInfo(info)

                if hose ~= nil then
                    local object, _, id = hose:searchObjectConnector(root, predicate, hoseConnectorType, visitedHoses)
                    if object ~= nil then
                        foundObject = object
                        foundConnectorType = connectorType
                        foundConnectorId = info.objectConnectorId or id
                        return false
                    end
                elseif passThroughObject == nil then
                    if predicate == nil or predicate(info.object, connectorType, info.objectConnectorId) then
                        foundObject = info.object
                        foundConnectorType = connectorType
                        foundConnectorId = info.objectConnectorId
                        return false
                    end
                end
            end
        end)
        return foundObject, foundConnectorType, foundConnectorId
    end
end

---@param diameter number
---@param noDirty? boolean
function UmbilicalHoseOrchestrator:setHoseDiameter(diameter, noDirty)
    diameter = diameter or PumpControl.DEFAULT_HOSE_DIAMETER

    local changed = self.hoseDiameter ~= diameter
    self.hoseDiameter = diameter

    if self.hose ~= nil then
        self.hose:setDiameterScale(diameter / PumpControl.BASE_HOSE_DIAMETER)
    end

    if self.isServer and changed and not noDirty then
        self:raiseDirtyFlags(self.infoDirtyFlag)
    end
end

---@return number
---@nodiscard
function UmbilicalHoseOrchestrator:getHoseDiameter()
    return self.hoseDiameter or PumpControl.DEFAULT_HOSE_DIAMETER
end

---@param typeId string
---@param noDirty? boolean
function UmbilicalHoseOrchestrator:setHoseConnectorTypeId(typeId, noDirty)
    typeId = typeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR

    if self.hoseConnectorTypeId ~= typeId then
        self.hoseConnectorTypeId = typeId

        if self.hose ~= nil then
            self.hose:setConnectorTypeId(typeId)
        end

        if self.isServer and not noDirty then
            self:raiseDirtyFlags(self.infoDirtyFlag)
        end
    end
end

---@return string
---@nodiscard
function UmbilicalHoseOrchestrator:getHoseConnectorTypeId()
    return self.hoseConnectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end

UmbilicalHoseOrchestrator.registerSavegameXMLPaths = Utils.appendedFunction(UmbilicalHoseOrchestrator.registerSavegameXMLPaths,
    ---@param schema XMLSchema
    ---@param key string
    function (schema, key)
        schema:register(XMLValueType.FLOAT, key .. '#diameter', 'Hose diameter in inches')
        schema:register(XMLValueType.STRING, key .. '#connectorTypeId', 'Hose connector type ID')
    end
)

UmbilicalHoseOrchestrator.loadFromXMLFile = Utils.overwrittenFunction(UmbilicalHoseOrchestrator.loadFromXMLFile,
    ---@param self UmbilicalHoseOrchestrator
    ---@param superFunc function
    ---@param xmlFile XMLFile
    ---@param key string
    ---@param resetVehicles? boolean
    ---@return boolean
    function (self, superFunc, xmlFile, key, resetVehicles)
        self:setHoseDiameter(xmlFile:getValue(key .. '#diameter', PumpControl.DEFAULT_HOSE_DIAMETER), true)

        local connectorTypeId = xmlFile:getValue(key .. '#connectorTypeId', PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)

        if not g_pumpControl:isValidConnectorTypeId(connectorTypeId) then
            connectorTypeId = PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
        end

        -- g_pumpControl:debug('UmbilicalHoseOrchestrator.loadFromXMLFile()  connectorTypeId = "%*"', connectorTypeId)

        self:setHoseConnectorTypeId(connectorTypeId, true)

        return superFunc(self, xmlFile, key, resetVehicles)
    end
)

UmbilicalHoseOrchestrator.saveToXMLFile = Utils.appendedFunction(UmbilicalHoseOrchestrator.saveToXMLFile,
    ---@param self UmbilicalHoseOrchestrator
    ---@param xmlFile XMLFile
    ---@param key string
    function (self, xmlFile, key)
        xmlFile:setValue(key .. '#diameter', self:getHoseDiameter())
        xmlFile:setValue(key .. '#connectorTypeId', self:getHoseConnectorTypeId())
    end
)

UmbilicalHoseOrchestrator.writeStream = Utils.appendedFunction(UmbilicalHoseOrchestrator.writeStream,
    ---@param self UmbilicalHoseOrchestrator
    ---@param streamId number
    ---@param connection Connection
    function (self, streamId, connection)
        if not connection:getIsServer() then
            streamWriteFloat32(streamId, self:getHoseDiameter())
            streamWriteString(streamId, self:getHoseConnectorTypeId())
        end
    end
)

UmbilicalHoseOrchestrator.readStream = Utils.appendedFunction(UmbilicalHoseOrchestrator.readStream,
    ---@param self UmbilicalHoseOrchestrator
    ---@param streamId number
    ---@param connection Connection
    function (self, streamId, connection)
        if connection:getIsServer() then
            self:setHoseDiameter(streamReadFloat32(streamId), true)
            self:setHoseConnectorTypeId(streamReadString(streamId), true)
        end
    end
)

UmbilicalHoseOrchestrator.writeUpdateStream = Utils.appendedFunction(UmbilicalHoseOrchestrator.writeUpdateStream,
    ---@param self UmbilicalHoseOrchestrator
    ---@param streamId number
    ---@param connection Connection
    ---@param dirtyMask number
    function (self, streamId, connection, dirtyMask)
        if not connection:getIsServer() then
            if streamWriteBool(streamId, bit32.band(dirtyMask, self.infoDirtyFlag or 0) ~= 0) then
                streamWriteFloat32(streamId, self:getHoseDiameter())
                streamWriteString(streamId, self:getHoseConnectorTypeId())
            end
        end
    end
)

UmbilicalHoseOrchestrator.readUpdateStream = Utils.appendedFunction(UmbilicalHoseOrchestrator.readUpdateStream,
    ---@param self UmbilicalHoseOrchestrator
    ---@param streamId number
    ---@param timestamp number
    ---@param connection Connection
    function (self, streamId, timestamp, connection)
        if connection:getIsServer() and streamReadBool(streamId) then
            self:setHoseDiameter(streamReadFloat32(streamId), true)
            self:setHoseConnectorTypeId(streamReadString(streamId), true)
        end
    end
)


UmbilicalHoseOrchestrator.attachUmbilicalHose = Utils.overwrittenFunction(UmbilicalHoseOrchestrator.attachUmbilicalHose,
    ---@param self UmbilicalHoseOrchestrator
    ---@param superFunc function
    ---@param toUmbilicalHose UmbilicalHoseOrchestrator
    ---@param fromConnectorType UmbilicalEndpointType
    ---@param toConnectorType UmbilicalEndpointType
    ---@param createGuide? boolean
    ---@param noEventSend? boolean
    ---@param isFromSavegame? boolean
    function (self, superFunc, toUmbilicalHose, fromConnectorType, toConnectorType, createGuide, noEventSend, isFromSavegame)
        if not ModUtils.isDiametersCompatible(self:getHoseDiameter(), toUmbilicalHose:getHoseDiameter()) then
            if isFromSavegame then
                g_pumpControl:debug('UmbilicalHoseOrchestrator.attachUmbilicalHose() Trying to restore incompatible hose diameters')
            end
            return
        end

        superFunc(self, toUmbilicalHose, fromConnectorType, toConnectorType, createGuide, noEventSend, isFromSavegame)
    end
)

---@param connectorType UmbilicalEndpointType
---@return number?
function UmbilicalHoseOrchestrator:getConnectorNodeByType(connectorType)
    local point = connectorType == UmbilicalEndpointType.HEAD and self.hose:getHead() or self.hose:getTail()

    if point ~= nil then
        return point.connectorNode or point.node
    end
end
