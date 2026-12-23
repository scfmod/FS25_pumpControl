UmbilicalHoseConnector.SPEC_NAME = 'spec_pdlc_pumpsAndHosesPack.umbilicalHoseConnector'

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalHoseConnector.initSpecialization()
    g_vehicleConfigurationManager:addConfigurationType('umbilicalHoseConnector', g_i18n:getText('configuration_connector'), nil, VehicleConfigurationItem)

    local schema = Vehicle.xmlSchema

    schema:setXMLSpecializationType('UmbilicalHoseConnector')
    UmbilicalHoseConnector.registerConnectorXMLPaths(schema, 'vehicle.umbilicalHoseConnector')
    UmbilicalHoseConnector.registerConnectorXMLPaths(schema, 'vehicle.umbilicalHoseConnector.connector(?)')
    UmbilicalHoseConnector.registerConnectorXMLPaths(schema, 'vehicle.umbilicalHoseConnectorConfigurations.umbilicalHoseConnectorConfiguration(?).connector(?)')
    schema:setXMLSpecializationType()
end

UmbilicalHoseConnector.registerConnectorXMLPaths = Utils.appendedFunction(UmbilicalHoseConnector.registerConnectorXMLPaths,
    ---@param schema XMLSchema
    ---@param key string
    function (schema, key)
        schema:register(XMLValueType.L10N_STRING, key .. '#name', 'Optional display name for connector', nil, false)
        schema:register(XMLValueType.FLOAT, key .. '#diameter', 'Fitting diameter in inches', PumpControl.DEFAULT_HOSE_DIAMETER, false)
        schema:register(XMLValueType.BOOL, key .. '#autoFillUnit', 'Automatically find suitable fillUnit, disabled when fillUnits attribute is set', true, false)
        schema:register(XMLValueType.VECTOR_N, key .. '#fillUnits', 'Link connector to specific fill unit(s), space separated', nil, false)
        schema:register(XMLValueType.BOOL, key .. '#linkAttachNodeVisbility', 'Disable connector searchability (getAttachNode) when not visible', false)

        ObjectChangeUtil.registerObjectChangeXMLPaths(schema, key)
    end
)

UmbilicalHoseConnector.registerFunctions = Utils.appendedFunction(UmbilicalHoseConnector.registerFunctions,
    function (vehicleType)
        SpecializationUtil.registerFunction(vehicleType, 'loadUmbilicalHoseConnectorsFromXML', UmbilicalHoseConnector.loadUmbilicalHoseConnectorsFromXML)

        SpecializationUtil.registerFunction(vehicleType, 'getIsUmbilicalHoseConnected', UmbilicalHoseConnector.getIsUmbilicalHoseConnected)
        SpecializationUtil.registerFunction(vehicleType, 'setIsUmbilicalHoseConnected', UmbilicalHoseConnector.setIsUmbilicalHoseConnected)

        SpecializationUtil.registerFunction(vehicleType, 'getUmbilicalHoseConnectorDiameter', UmbilicalHoseConnector.getUmbilicalHoseConnectorDiameter)
        SpecializationUtil.registerFunction(vehicleType, 'getUmbilicalHoseConnectorAcceptsDiameter', UmbilicalHoseConnector.getUmbilicalHoseConnectorAcceptsDiameter)

        SpecializationUtil.registerFunction(vehicleType, 'getIsUmbilicalHoseIsConnected', UmbilicalHoseConnector.getUmbilicalHoseConnectorName)
        SpecializationUtil.registerFunction(vehicleType, 'getUmbilicalHoseConnectorName', UmbilicalHoseConnector.getUmbilicalHoseConnectorName)
        SpecializationUtil.registerFunction(vehicleType, 'getUmbilicalHoseConnectorFillUnits', UmbilicalHoseConnector.getUmbilicalHoseConnectorFillUnits)
        SpecializationUtil.registerFunction(vehicleType, 'getUmbilicalHoseConnectorTargetFillUnit', UmbilicalHoseConnector.getUmbilicalHoseConnectorTargetFillUnit)
    end
)

UmbilicalHoseConnector.loadUmbilicalHoseConnectorFromXML = Utils.overwrittenFunction(UmbilicalHoseConnector.loadUmbilicalHoseConnectorFromXML,
    ---@param self UmbilicalHoseConnector
    ---@param superFunc fun(self, connectorId: number, key: string): UmbilicalHoseConnectorData?
    ---@param connectorId number
    ---@param key string
    ---@return UmbilicalHoseConnectorData?
    function (self, superFunc, connectorId, key)
        local connector = superFunc(self, connectorId, key)

        if connector ~= nil then
            connector.isConnected = false
            connector.name = self.xmlFile:getValue(key .. '#name', nil, self.customEnvironment, false)
            connector.diameter = self.xmlFile:getValue(key .. '#diameter', PumpControl.DEFAULT_HOSE_DIAMETER)
            connector.autoFillUnit = self.xmlFile:getValue(key .. '#autoFillUnit', true)
            connector.fillUnits = self.xmlFile:getValue(key .. '#fillUnits', nil, true)
            connector.linkAttachNodeVisbility = self.xmlFile:getValue(key .. '#linkAttachNodeVisbility', false)

            if connector.fillUnits ~= nil then
                connector.autoFillUnit = false
            end

            connector.connectedObjectChanges = {}
            ObjectChangeUtil.loadObjectChangeFromXML(self.xmlFile, key, connector.connectedObjectChanges, self.components, self)

            if #connector.connectedObjectChanges == 0 then
                connector.connectedObjectChanges = nil
            else
                ObjectChangeUtil.setObjectChanges(connector.connectedObjectChanges, false)
            end
        end

        return connector
    end
)

---@param key string
function UmbilicalHoseConnector:loadUmbilicalHoseConnectorsFromXML(key)
    self.xmlFile:iterate(key, function (id, connectorKey)
        self:loadUmbilicalHoseConnectorFromXML(id, connectorKey)
    end)
end

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalHoseConnector:onLoad()
    self.spec_umbilicalHoseConnector = self[UmbilicalHoseConnector.SPEC_NAME]
    local spec = self.spec_umbilicalHoseConnector

    spec.dirtyFlag = self:getNextDirtyFlag()
    spec.actionEvents = {}
    spec.connectors = {}
    spec.connectorsByNode = {}
    spec.connectorDataToLoad = nil
    spec.umbilicalHoseQueryInfo = {}
    spec.umbilicalHoseBufferQuery = {}

    local configurationId = self.configurations ~= nil and Utils.getNoNil(self.configurations.umbilicalHoseConnector, 1) or 1
    local configurationBaseKey = string.format('vehicle.umbilicalHoseConnectorConfigurations.umbilicalHoseConnectorConfiguration(%d)', configurationId - 1)

    if self.xmlFile:hasProperty(configurationBaseKey) then
        ObjectChangeUtil.updateObjectChanges(self.xmlFile, configurationBaseKey, configurationId, self.components, self)
        self:loadUmbilicalHoseConnectorsFromXML(configurationBaseKey .. '.connector')
    end

    if #spec.connectors == 0 then
        self:loadUmbilicalHoseConnectorsFromXML('vehicle.umbilicalHoseConnector.connector')
    end

    if #spec.connectors == 0 then
        self:loadUmbilicalHoseConnectorFromXML(1, 'vehicle.umbilicalHoseConnector')
    end
end

---@param connectorId number
---@return string?
---@nodiscard
function UmbilicalHoseConnector:getUmbilicalHoseConnectorName(connectorId)
    local spec = self.spec_umbilicalHoseConnector
    local connector = spec.connectors[connectorId]

    return connector ~= nil and connector.name or nil
end

---@param connectorId number
---@return number[]?
---@nodiscard
function UmbilicalHoseConnector:getUmbilicalHoseConnectorFillUnits(connectorId)
    local spec = self.spec_umbilicalHoseConnector
    local connector = spec.connectors[connectorId]

    return connector ~= nil and connector.fillUnits or nil
end

---@param connectorId number
---@param fillTypeIndex number
---@return number? fillUnitIndex
function UmbilicalHoseConnector:getUmbilicalHoseConnectorTargetFillUnit(connectorId, fillTypeIndex)
    local spec = self.spec_umbilicalHoseConnector
    local connector = spec.connectors[connectorId]

    if connector ~= nil and fillTypeIndex ~= nil then
        if connector.fillUnits ~= nil and self.getFillUnitAllowsFillType ~= nil then
            for _, fillUnitIndex in ipairs(connector.fillUnits) do
                if self:getFillUnitAllowsFillType(fillUnitIndex, fillTypeIndex) then
                    return fillUnitIndex
                end
            end
        elseif connector.autoFillUnit and self.getFirstValidFillUnitToFill ~= nil then
            return self:getFirstValidFillUnitToFill(fillTypeIndex, true)
        end
    end
end

---@param connectorId number
---@return boolean
---@nodiscard
function UmbilicalHoseConnector:getIsUmbilicalHoseConnected(connectorId)
    local spec = self.spec_umbilicalHoseConnector
    local connector = spec.connectors[connectorId]

    return connector ~= nil and connector.connectorType ~= nil and connector.isConnected
end

---@param connectorId number
---@param isConnected boolean
function UmbilicalHoseConnector:setIsUmbilicalHoseConnected(connectorId, isConnected)
    local spec = self.spec_umbilicalHoseConnector
    local connector = spec.connectors[connectorId]

    if connector ~= nil and connector.isConnected ~= isConnected then
        connector.isConnected = isConnected

        if connector.connectedObjectChanges ~= nil then
            ObjectChangeUtil.setObjectChanges(connector.connectedObjectChanges, isConnected)
        end
    end
end

UmbilicalHoseConnector.attachUmbilicalHose = Utils.overwrittenFunction(UmbilicalHoseConnector.attachUmbilicalHose,
    ---@param self UmbilicalHoseConnector
    ---@param superFunc function
    ---@param connectorId number
    ---@param umbilicalHose? UmbilicalHoseOrchestrator
    ---@param connectorType UmbilicalEndpointType
    ---@param createGuide? boolean
    ---@param noEventSend? boolean
    ---@param isFromSavegame? boolean
    function (self, superFunc, umbilicalHose, connectorId, connectorType, createGuide, noEventSend, isFromSavegame)
        local spec = self.spec_umbilicalHoseConnector

        if umbilicalHose ~= nil and not self:getUmbilicalHoseConnectorAcceptsDiameter(connectorId, umbilicalHose:getHoseDiameter()) then
            if isFromSavegame then
                g_pumpControl:debug('UmbilicalHoseConnector.attachUmbilicalHose() Trying to restore incompatible hose diameters')
            end
            return
        end

        superFunc(self, umbilicalHose, connectorId, connectorType, createGuide, noEventSend, isFromSavegame)

        local connector = spec.connectors[connectorId]

        if connector ~= nil and connector.umbilicalHose ~= nil then
            self:setIsUmbilicalHoseConnected(connectorId, true)
        end
    end
)

UmbilicalHoseConnector.detachUmbilicalHose = Utils.appendedFunction(UmbilicalHoseConnector.detachUmbilicalHose,
    ---@param self UmbilicalHoseConnector
    ---@param connectorId number
    ---@param deleteUmbilicalHose? boolean
    ---@param noEventSend? boolean
    function (self, connectorId, deleteUmbilicalHose, noEventSend)
        local spec = self.spec_umbilicalHoseConnector
        local connector = spec.connectors[connectorId]

        if connector ~= nil and connector.umbilicalHose == nil then
            self:setIsUmbilicalHoseConnected(connectorId, false)
        end
    end
)

UmbilicalHoseConnector.applyStreamedConnectorState = Utils.appendedFunction(UmbilicalHoseConnector.applyStreamedConnectorState,
    ---@param self UmbilicalHoseConnector
    ---@param connectorId number
    function (self, _, connectorId)
        local spec = self.spec_umbilicalHoseConnector
        local connector = spec.connectors[connectorId]

        if connector ~= nil then
            self:setIsUmbilicalHoseConnected(connectorId, connector.umbilicalHose ~= nil)
        end
    end
)

---@param connectorId number
---@return number
---@nodiscard
function UmbilicalHoseConnector:getUmbilicalHoseConnectorDiameter(connectorId)
    ---@type UmbilicalReelDrum?
    ---@diagnostic disable-next-line: undefined-field
    local reel = self.getReelByConnectorIndex ~= nil and self:getReelByConnectorIndex(connectorId) or nil

    if reel ~= nil then
        return reel:getHoseDiameter()
    end

    local spec = self.spec_umbilicalHoseConnector
    local connector = spec ~= nil and spec.connectors[connectorId] or nil

    return connector ~= nil and connector.diameter or PumpControl.DEFAULT_HOSE_DIAMETER
end

---@param connectorId number
---@param diameter number
---@return boolean
function UmbilicalHoseConnector:getUmbilicalHoseConnectorAcceptsDiameter(connectorId, diameter)
    ---@type UmbilicalReelDrum?
    ---@diagnostic disable-next-line: undefined-field
    local reel = self.getReelByConnectorIndex ~= nil and self:getReelByConnectorIndex(connectorId) or nil

    if reel ~= nil then
        return reel:acceptsHoseDiameter(diameter)
    end

    return ModUtils.isDiametersCompatible(diameter, self:getUmbilicalHoseConnectorDiameter(connectorId))
end

UmbilicalHoseConnector.isAttachUmbilicalHoseAllowed = Utils.overwrittenFunction(UmbilicalHoseConnector.isAttachUmbilicalHoseAllowed,
    ---@param self UmbilicalHoseConnector
    ---@param umbilicalHose UmbilicalHoseOrchestrator?
    ---@return boolean
    ---@nodiscard
    function (self, superFunc, umbilicalHose)
        if not superFunc(self, umbilicalHose) or umbilicalHose == nil then
            return false
        end

        local spec = self.spec_umbilicalHoseConnector
        local hoseDiameter = umbilicalHose:getHoseDiameter()

        for connectorId, connector in pairs(spec.connectors) do
            if connector.umbilicalHose == nil and self:getUmbilicalHoseConnectorAcceptsDiameter(connectorId, hoseDiameter) then
                return true
            end
        end

        return false
    end
)

UmbilicalHoseConnector.createGuide = Utils.appendedFunction(UmbilicalHoseConnector.createGuide,
    ---@param self UmbilicalHoseConnector
    ---@param connectorId number
    function (self, connectorId)
        local spec = self.spec_umbilicalHoseConnector
        local connector = spec.connectors[connectorId]

        if connector ~= nil and connector.guideHose ~= nil then
            connector.guideHose:setDiameterScale(self:getUmbilicalHoseConnectorDiameter(connectorId) / PumpControl.BASE_HOSE_DIAMETER)
        end
    end
)


UmbilicalHoseConnector.getAttachNode = Utils.overwrittenFunction(UmbilicalHoseConnector.getAttachNode,
    ---@param self UmbilicalHoseConnector
    ---@param superFunc fun(self, connectorId): number?
    ---@param connectorId any
    function (self, superFunc, connectorId)
        connectorId = connectorId or 1

        local spec = self.spec_umbilicalHoseConnector
        local connector = spec.connectors[connectorId]

        if connector ~= nil then
            if connector.linkAttachNodeVisbility and connector.attachNode ~= nil and entityExists(connector.attachNode) and not getVisibility(connector.attachNode) and not connector.isConnected then
                return
            elseif connector.attachNodeFunction ~= nil then
                local attachNode = connector.attachNodeFunction(self, connectorId)
                if attachNode ~= nil then
                    return attachNode
                end
            end
            return connector.attachNode
        end
    end
)
