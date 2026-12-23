source(g_modDirectory .. 'scripts/specializations/events/SetPumpActiveEvent.lua')
source(g_modDirectory .. 'scripts/specializations/events/SetPumpCirculatingEvent.lua')
source(g_modDirectory .. 'scripts/specializations/events/SetPumpDirectionEvent.lua')
source(g_modDirectory .. 'scripts/specializations/events/SetPumpFillTypeEvent.lua')
source(g_modDirectory .. 'scripts/specializations/events/SetPumpInternalFillUnitEvent.lua')

---@class PumpConnector
---@field connectorId? number
---@field object? UmbilicalHoseConnector
---@field objectConnectorId? number
---@field fillUnit? number
---@field isValid boolean
---@field objectChanges? table

---@class Pump_spec
---@field actionEvents table
---@field dirtyFlag number
---@field animationNodes? table
---@field activeObjectChanges table?
---@field circulatingObjectChanges table?
---@field directionObjectChanges table?
---@field samples? table
---@field requirePoweredOn boolean
---@field requireTurnedOn boolean
---@field defaultFillType? string
---@field supportedFillTypes table
---@field reachMaxEfficiencyTime number
---@field hoseFillSpeed number
---@field litersPerSecond number
---@field litersPerMs number
---@field fillTypeIndex number
---@field allowCirculation boolean
---@field isBidirectional boolean
---@field stopIfEmpty boolean
---@field canStartIfEmpty boolean
---@field isActive boolean
---@field isAllowed boolean
---@field isAllowedSent boolean
---@field isCirculating boolean
---@field direction PumpDirection
---@field hasLoad boolean
---@field hasLoadSent boolean
---@field currentLoad number
---@field currentLoadSent number
---@field hasThroughput boolean
---@field currentEfficiencyTime number
---@field maxEfficiencyTime number
---@field updateHoseConnections boolean
---@field connectors PumpConnector[]
---@field input PumpConnector
---@field outputs PumpConnector[]

---@class Pump : Vehicle, UmbilicalHoseConnector, FillUnit, Dashboard, TurnOnVehicle, Motorized
---@field spec_pump Pump_spec
Pump = {}
Pump.SPEC_NAME = string.format('spec_%s.pump', g_modName)
Pump.MAX_NUM_OUTPUTS = 4

Pump.ACTION_TOGGLE_STATE = 'PUMP_TOGGLE_STATE'
Pump.ACTION_TOGGLE_DIRECTION = 'PUMP_TOGGLE_DIRECTION'
Pump.ACTION_SELECT_FILLTYPE = 'PUMP_SELECT_FILLTYPE'

Pump.L10N_WARNING_STRING = {
    ATTACH_HOSES = g_i18n:getText('ui_warningAttachHoses'),
    INPUT_EMPTY = g_i18n:getText('ui_warningInputEmpty'),
    INPUT_WRONG_FILLTYPE = g_i18n:getText('ui_warningInputWrongFilltype'),
    NO_VALID_INPUT = g_i18n:getText('ui_warningNoValidInput'),
    NO_VALID_OUTPUTS = g_i18n:getText('ui_warningNoValidOutputs'),
}

Pump.L10N_ACTION_STRING = {
    ACTIVATE = g_i18n:getText('action_pumpActivate'),
    DEACTIVATE = g_i18n:getText('action_pumpDeactivate'),
    REVERSE_DIRECTION = g_i18n:getText('action_pumpReverseDirection'),
    RESET_DIRECTION = g_i18n:getText('action_pumpResetDirection'),
    SELECT_FILLTYPE = g_i18n:getText('action_pumpSelectFillType'),
}

function Pump.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(UmbilicalHoseConnector, specializations)
end

function Pump.initSpecialization()
    g_vehicleConfigurationManager:addConfigurationType('pump', g_i18n:getText('configuration_pump'), nil, VehicleConfigurationItem)

    local schema = Vehicle.xmlSchema
    schema:setXMLSpecializationType('Pump')
    Pump.registerPumpXMLPaths(Vehicle.xmlSchema, 'vehicle.pump')
    Pump.registerPumpXMLPaths(Vehicle.xmlSchema, 'vehicle.pumpConfigurations.pumpConfiguration(?).pump')
    Dashboard.registerDashboardXMLPaths(schema, 'vehicle.pump.dashboards', { 'load', 'state', 'direction' })
    schema:setXMLSpecializationType()

    Pump.registerPumpSavegameXMLPaths(Vehicle.xmlSchemaSavegame, string.format('vehicles.vehicle(?).%s.pump', g_modName))
end

---@param schema XMLSchema
---@param key string
function Pump.registerPumpXMLPaths(schema, key)
    schema:register(XMLValueType.STRING, key .. '#fillTypeCategories', 'Fill type categories')
    schema:register(XMLValueType.STRING, key .. '#fillTypes', 'List of supported fill types')
    schema:register(XMLValueType.STRING, key .. '#defaultFillType', 'Set a specific default fillType')

    schema:register(XMLValueType.BOOL, key .. '#requirePoweredOn', 'Pump only works when vehicle is powered on (Motorized specialization)', false)
    schema:register(XMLValueType.BOOL, key .. '#requireTurnedOn', 'Pump only works when vehicle is turned on/off (TurnOnVehicle specialization)', false)

    schema:register(XMLValueType.BOOL, key .. '#isBidirectional', 'Enable changing pump direction (only 1 output allowed)', true)
    schema:register(XMLValueType.BOOL, key .. '#stopIfEmpty', 'Automatically stop pump when input is empty', true)
    schema:register(XMLValueType.BOOL, key .. '#canStartIfEmpty', 'Can activate pump even if input is empty', false)
    schema:register(XMLValueType.BOOL, key .. '#allowCirculation', 'Enable pump circulation', true)
    schema:register(XMLValueType.FLOAT, key .. '#litersPerSecond', 'Liters per second throughput at max efficiency', 100)
    schema:register(XMLValueType.INT, key .. '#hoseFillSpeed', 'Meters per second hose fill speed', 25)
    schema:register(XMLValueType.FLOAT, key .. '#reachMaxEfficiencyTime', 'Time for the pump to reach max efficiency (ms)', 1500)

    Pump.registerPumpConnectorXMLPaths(schema, key .. '.input')
    Pump.registerPumpConnectorXMLPaths(schema, key .. '.output(?)')

    SoundManager.registerSampleXMLPaths(schema, key .. '.sounds', 'pump')
    AnimationManager.registerAnimationNodesXMLPaths(schema, key .. '.animations')
    ObjectChangeUtil.registerObjectChangeXMLPaths(schema, key .. '.activeObjectChanges')
    ObjectChangeUtil.registerObjectChangeXMLPaths(schema, key .. '.circulatingObjectChanges')
    ObjectChangeUtil.registerObjectChangeXMLPaths(schema, key .. '.directionObjectChanges')
end

---@param schema XMLSchema
---@param key string
function Pump.registerPumpConnectorXMLPaths(schema, key)
    schema:register(XMLValueType.INT, key .. '#connectorIndex', 'Hose connector index')
    schema:register(XMLValueType.INT, key .. '#fillUnit', 'Use internal vehicle fillUnit instead of hose connector')
    ObjectChangeUtil.registerObjectChangeXMLPaths(schema, key)
end

---@param schema XMLSchema
---@param key string
function Pump.registerPumpSavegameXMLPaths(schema, key)
    schema:setXMLSpecializationType('Pump')

    schema:register(XMLValueType.INT, key .. '#fillType')
    schema:register(XMLValueType.INT, key .. '#direction')

    schema:setXMLSpecializationType()
end

function Pump.registerFunctions(vehicleType)
    SpecializationUtil.registerFunction(vehicleType, 'loadPumpFromXML', Pump.loadPumpFromXML)
    SpecializationUtil.registerFunction(vehicleType, 'loadPumpConnectorFromXML', Pump.loadPumpConnectorFromXML)
    SpecializationUtil.registerFunction(vehicleType, 'loadPumpInputConnectorFromXML', Pump.loadPumpInputConnectorFromXML)
    SpecializationUtil.registerFunction(vehicleType, 'loadPumpOutputConnectorsFromXML', Pump.loadPumpOutputConnectorsFromXML)
    SpecializationUtil.registerFunction(vehicleType, 'loadPumpObjectChangesFromXML', Pump.loadPumpObjectChangesFromXML)
    SpecializationUtil.registerFunction(vehicleType, 'loadPumpFillTypesFromXML', Pump.loadPumpFillTypesFromXML)

    SpecializationUtil.registerFunction(vehicleType, 'getIsPumpAllowed', Pump.getIsPumpAllowed)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpWarning', Pump.getPumpWarning)
    SpecializationUtil.registerFunction(vehicleType, 'getIsPumpActive', Pump.getIsPumpActive)
    SpecializationUtil.registerFunction(vehicleType, 'setIsPumpActive', Pump.setIsPumpActive)
    SpecializationUtil.registerFunction(vehicleType, 'setIsPumpCirculating', Pump.setIsPumpCirculating)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpLitersPerSecond', Pump.getPumpLitersPerSecond)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpLoad', Pump.getPumpLoad)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpFillType', Pump.getPumpFillType)
    SpecializationUtil.registerFunction(vehicleType, 'setPumpFillType', Pump.setPumpFillType)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpDirection', Pump.getPumpDirection)
    SpecializationUtil.registerFunction(vehicleType, 'setPumpDirection', Pump.setPumpDirection)

    SpecializationUtil.registerFunction(vehicleType, 'setPumpInternalFillUnit', Pump.setPumpInternalFillUnit)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpConnectorByIndex', Pump.getPumpConnectorByIndex)

    SpecializationUtil.registerFunction(vehicleType, 'getPumpInputConnector', Pump.getPumpInputConnector)
    SpecializationUtil.registerFunction(vehicleType, 'getPumpOutputConnectors', Pump.getPumpOutputConnectors)
    SpecializationUtil.registerFunction(vehicleType, 'updateInputConnectorInfo', Pump.updateInputConnectorInfo)
    SpecializationUtil.registerFunction(vehicleType, 'updateOutputConnectorsInfo', Pump.updateOutputConnectorsInfo)
    SpecializationUtil.registerFunction(vehicleType, 'getCanUsePumpInput', Pump.getCanUsePumpInput)
    -- SpecializationUtil.registerFunction(vehicleType, 'getIsPumpInputAvailable', Pump.getIsPumpInputAvailable)
    SpecializationUtil.registerFunction(vehicleType, 'getIsPumpOutputsValid', Pump.getIsPumpOutputsValid)
    SpecializationUtil.registerFunction(vehicleType, 'getIsPumpOutputsAvailable', Pump.getIsPumpOutputsAvailable)
    SpecializationUtil.registerFunction(vehicleType, 'getAvailablePumpOutputs', Pump.getAvailablePumpOutputs)

    SpecializationUtil.registerFunction(vehicleType, 'getPumpConnectorHose', Pump.getPumpConnectorHose)
    SpecializationUtil.registerFunction(vehicleType, 'getIsPumpConnectorHoseConnected', Pump.getIsPumpConnectorHoseConnected)
    SpecializationUtil.registerFunction(vehicleType, 'setPumpConnectorInfo', Pump.setPumpConnectorInfo)
    SpecializationUtil.registerFunction(vehicleType, 'searchPumpHoseConnector', Pump.searchPumpHoseConnector)
    SpecializationUtil.registerFunction(vehicleType, 'updatePumpConnectorInfo', Pump.updatePumpConnectorInfo)

    SpecializationUtil.registerFunction(vehicleType, 'updatePumpData', Pump.updatePumpData)
    SpecializationUtil.registerFunction(vehicleType, 'updatePump', Pump.updatePump)
end

function Pump.registerEventListeners(vehicleType)
    SpecializationUtil.registerEventListener(vehicleType, 'onLoad', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onLoadFinished', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onDelete', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onDraw', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onUpdate', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onUpdateTick', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onWriteStream', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onReadStream', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onWriteUpdateStream', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onReadUpdateStream', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onRegisterActionEvents', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onRegisterDashboardValueTypes', Pump)

    SpecializationUtil.registerEventListener(vehicleType, 'onAttachUmbilicalHose', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onUmbilicalHoseChainChanged', Pump)
    SpecializationUtil.registerEventListener(vehicleType, 'onDetachUmbilicalHose', Pump)
end

function Pump.registerOverwrittenFunctions(vehicleType)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getDoConsumePtoPower', Pump.getDoConsumePtoPower)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getConsumingLoad', Pump.getConsumingLoad)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getIsOperating', Pump.getIsOperating)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getRequiresPower', Pump.getRequiresPower)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getUseTurnedOnSchema', Pump.getUseTurnedOnSchema)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getIsPowerTakeOffActive', Pump.getIsPowerTakeOffActive)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getPtoRpm', Pump.getPtoRpm)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getIsEnterable', Pump.getIsEnterable)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getIsInteractive', Pump.getIsInteractive)
end

---@param key string
function Pump:loadPumpFromXML(key)
    local spec = self.spec_pump
    local xmlFile = self.xmlFile

    spec.isBidirectional = xmlFile:getValue(key .. '#isBidirectional', spec.isBidirectional)
    spec.stopIfEmpty = xmlFile:getValue(key .. '#stopIfEmpty', spec.stopIfEmpty)
    spec.canStartIfEmpty = xmlFile:getValue(key .. '#canStartIfEmpty', spec.canStartIfEmpty)
    spec.allowCirculation = xmlFile:getValue(key .. '#allowCirculation', spec.allowCirculation)
    spec.reachMaxEfficiencyTime = xmlFile:getValue(key .. '#reachMaxEfficiencyTime', spec.reachMaxEfficiencyTime)
    spec.hoseFillSpeed = xmlFile:getValue(key .. '#hoseFillSpeed', spec.hoseFillSpeed)
    spec.litersPerSecond = xmlFile:getValue(key .. '#litersPerSecond', spec.litersPerSecond)

    local hasTurnOnVehicle = SpecializationUtil.hasSpecialization(TurnOnVehicle, self.specializations)
    spec.requireTurnedOn = xmlFile:getValue(key .. '#requireTurnedOn', spec.requireTurnedOn) and hasTurnOnVehicle
    local hasMotorized = SpecializationUtil.hasSpecialization(Motorized, self.specializations)
    spec.requirePoweredOn = xmlFile:getValue(key .. '#requirePoweredOn', spec.requirePoweredOn) and hasMotorized

    if self.isClient then
        local sample = g_soundManager:loadSampleFromXML(self.xmlFile, key .. '.sounds', 'pump', self.baseDirectory, self.components, 0, AudioGroup.VEHICLE, self.i3dMappings, self)

        if sample ~= nil then
            if spec.samples.pump ~= nil then
                g_soundManager:deleteSample(spec.samples.pump)
            end
            spec.samples.pump = sample
        end

        local nodes = g_animationManager:loadAnimations(self.xmlFile, key .. '.animations', self.components, self, self.i3dMappings)

        if #nodes ~= 0 then
            if spec.animationNodes ~= nil then
                g_animationManager:deleteAnimations(spec.animationNodes)
            end
            spec.animationNodes = nodes
        end
    end

    self:loadPumpObjectChangesFromXML(key)
    self:loadPumpFillTypesFromXML(key)
end

---@param key string
function Pump:loadPumpInputConnectorFromXML(key)
    local spec = self.spec_pump
    local connector = self:loadPumpConnectorFromXML(key)

    if connector ~= nil then
        spec.input = connector
        table.insert(spec.connectors, 1, connector)
    end
end

---@param key string
function Pump:loadPumpOutputConnectorsFromXML(key)
    local spec = self.spec_pump
    local outputs = spec.outputs

    if #outputs < Pump.MAX_NUM_OUTPUTS then
        self.xmlFile:iterate(key, function (_, connectorKey)
            if #outputs >= Pump.MAX_NUM_OUTPUTS then
                return false
            end

            local connector = self:loadPumpConnectorFromXML(connectorKey)

            if connector ~= nil then
                table.insert(outputs, connector)
                table.insert(spec.connectors, connector)
            end
        end)
    end
end

---@param key string
---@return PumpConnector?
function Pump:loadPumpConnectorFromXML(key)
    local xmlFile = self.xmlFile

    if xmlFile:hasProperty(key) then
        ---@type PumpConnector
        local connector = {
            isValid = false
        }

        if xmlFile:hasProperty(key .. '#fillUnit') then
            if SpecializationUtil.hasSpecialization(FillUnit, self.specializations) then
                local fillUnit = xmlFile:getValue(key .. '#fillUnit')

                if self:getFillUnitExists(fillUnit) then
                    connector.object = self
                    connector.fillUnit = fillUnit
                    connector.isValid = true
                else
                    Logging.xmlWarning(xmlFile, 'Pump:loadPumpConnectorFromXML() Unknown fillUnitIndex "%*" (%s)', fillUnit, key .. '#fillUnit')
                end
            else
                Logging.xmlWarning(xmlFile, 'Pump:loadPumpConnectorFromXML() fillUnit attribute is defined, but vehicle does not have fillUnit specialization (%s)', key .. '#fillUnit')
            end
        else
            connector.connectorId = xmlFile:getValue(key .. '#connectorIndex')
        end

        connector.objectChanges = {}
        ObjectChangeUtil.loadObjectChangeFromXML(xmlFile, key, connector.objectChanges, self.components, self)

        if #connector.objectChanges == 0 then
            connector.objectChanges = nil
        else
            ObjectChangeUtil.setObjectChanges(connector.objectChanges, connector.isValid)
        end

        return connector
    end
end

---@param key string
function Pump:loadPumpObjectChangesFromXML(key)
    local spec = self.spec_pump
    local xmlFile = self.xmlFile

    ObjectChangeUtil.loadObjectChangeFromXML(xmlFile, key .. '.activeObjectChanges', spec.activeObjectChanges, self.components, self)
    ObjectChangeUtil.loadObjectChangeFromXML(xmlFile, key .. '.circulatingObjectChanges', spec.circulatingObjectChanges, self.components, self)
    ObjectChangeUtil.loadObjectChangeFromXML(xmlFile, key .. '.directionObjectChanges', spec.directionObjectChanges, self.components, self)
end

---@param key string
function Pump:loadPumpFillTypesFromXML(key)
    local spec = self.spec_pump
    local xmlFile = self.xmlFile

    if xmlFile:hasProperty(key .. '#fillTypeCategories') or xmlFile:hasProperty(key .. '#fillTypes') then
        spec.supportedFillTypes = g_fillTypeManager:getFillTypesFromXML(self.xmlFile, key .. '#fillTypeCategories', key .. '#fillTypes', false)
    end

    spec.defaultFillType = xmlFile:getValue(key .. '#defaultFillType', spec.defaultFillType)
end

function Pump:onLoad()
    self.spec_pump = self[Pump.SPEC_NAME]
    local spec = self.spec_pump

    spec.dirtyFlag = self:getNextDirtyFlag()
    spec.connectors = {}
    spec.outputs = {}
    spec.supportedFillTypes = {}
    spec.samples = {}

    spec.litersPerSecond = 100
    spec.isBidirectional = false
    spec.stopIfEmpty = true
    spec.canStartIfEmpty = false
    spec.allowCirculation = true
    spec.reachMaxEfficiencyTime = 1500
    spec.requireTurnedOn = false
    spec.requirePoweredOn = false

    spec.isActive = false
    spec.isAllowed = false
    spec.isAllowedSent = false
    spec.isCirculating = false
    spec.direction = PumpDirection.FORWARD
    spec.hasLoad = false
    spec.hasLoadSent = false
    spec.currentLoad = 0
    spec.currentLoadSent = 0
    spec.hasThroughput = false
    spec.updateHoseConnections = false

    spec.activeObjectChanges = {}
    spec.circulatingObjectChanges = {}
    spec.directionObjectChanges = {}

    if self.xmlFile:hasProperty('vehicle.pump') then
        self:loadPumpFromXML('vehicle.pump')
    end

    local configurationId = self.configurations ~= nil and Utils.getNoNil(self.configurations.pump, 1) or 1
    local configurationBaseKey = string.format('vehicle.pumpConfigurations.pumpConfiguration(%d)', configurationId - 1)

    if self.xmlFile:hasProperty(configurationBaseKey) then
        ObjectChangeUtil.updateObjectChanges(self.xmlFile, configurationBaseKey, configurationId, self.components, self)
        local key = configurationBaseKey .. '.pump'
        self:loadPumpFromXML(key)
        self:loadPumpInputConnectorFromXML(key .. '.input')
        self:loadPumpOutputConnectorsFromXML(key .. '.output')
    end

    if spec.input == nil then
        self:loadPumpInputConnectorFromXML('vehicle.pump.input')
    end
    if #spec.outputs == 0 then
        self:loadPumpOutputConnectorsFromXML('vehicle.pump.output')
    end

    if spec.isBidirectional and #spec.outputs > 1 then
        spec.outputs = { spec.outputs[1] }
    end

    if #spec.activeObjectChanges ~= 0 then
        ObjectChangeUtil.setObjectChanges(spec.activeObjectChanges, false)
    else
        spec.activeObjectChanges = nil
    end

    if #spec.circulatingObjectChanges ~= 0 then
        ObjectChangeUtil.setObjectChanges(spec.circulatingObjectChanges, false)
    else
        spec.circulatingObjectChanges = nil
    end

    if #spec.directionObjectChanges ~= 0 then
        ObjectChangeUtil.setObjectChanges(spec.directionObjectChanges, false)
    else
        spec.directionObjectChanges = nil
    end

    spec.litersPerMs = spec.litersPerSecond / 1000
    spec.currentEfficiencyTime = 0
    spec.maxEfficiencyTime = spec.reachMaxEfficiencyTime

    if spec.defaultFillType ~= nil then
        ---@type FillTypeObject?
        local fillType = g_fillTypeManager:getFillTypeByName(spec.defaultFillType)

        if fillType ~= nil then
            for _, fillTypeIndex in ipairs(spec.supportedFillTypes) do
                if fillTypeIndex == fillType.index then
                    spec.fillTypeIndex = fillTypeIndex
                    break
                end
            end
        end
    end

    if spec.fillTypeIndex == nil then
        spec.fillTypeIndex = spec.supportedFillTypes[1] or g_fillTypeManager:getFillTypeIndexByName('WATER')
    end

    if spec.input == nil or #spec.outputs == 0 then
        if spec.input == nil then
            Logging.xmlError(self.xmlFile, 'Pump:onLoad() Missing input!')
        end
        if #spec.outputs == 0 then
            Logging.xmlError(self.xmlFile, 'Pump:onLoad() No valid outputs registered!')
        end

        SpecializationUtil.removeEventListener(self, 'onUpdate', Pump)
        SpecializationUtil.removeEventListener(self, 'onUpdateTick', Pump)
        SpecializationUtil.removeEventListener(self, 'onDraw', Pump)

        return
    end

    local hasTurnOnVehicle = SpecializationUtil.hasSpecialization(TurnOnVehicle, self.specializations)
    if hasTurnOnVehicle and spec.requireTurnedOn then
        SpecializationUtil.registerEventListener(self, 'onTurnedOff', Pump)
    end

    local hasMotorized = SpecializationUtil.hasSpecialization(Motorized, self.specializations)
    if hasMotorized and spec.requirePoweredOn then
        SpecializationUtil.registerEventListener(self, 'onStopMotor', Pump)
    end
end

---@param savegame SavegameObject?
function Pump:onLoadFinished(savegame)
    if savegame ~= nil and not savegame.resetVehicles then
        local key = string.format('%s.%s.pump', savegame.key, g_modName)

        Pump.loadFromXMLFile(self, savegame.xmlFile, key)
    end
end

---@param xmlFile XMLFile
---@param key string
function Pump:loadFromXMLFile(xmlFile, key)
    local spec = self.spec_pump

    local fillTypeIndex = xmlFile:getValue(key .. '#fillType')

    if fillTypeIndex ~= nil and fillTypeIndex ~= spec.fillTypeIndex and g_fillTypeManager:getFillTypeByIndex(fillTypeIndex) ~= nil then
        for _, index in ipairs(spec.supportedFillTypes) do
            if index == fillTypeIndex then
                spec.fillTypeIndex = fillTypeIndex
                break
            end
        end
    end

    if spec.isBidirectional then
        self:setPumpDirection(xmlFile:getValue(key .. '#direction', spec.direction), true)
    end
end

---@param xmlFile XMLFile
---@param key string
---@param usedModNames table<string, string>
function Pump:saveToXMLFile(xmlFile, key, usedModNames)
    local spec = self.spec_pump

    xmlFile:setValue(key .. '#fillType', spec.fillTypeIndex)

    if spec.isBidirectional then
        xmlFile:setValue(key .. '#direction', spec.direction)
    end
end

function Pump:onDelete()
    local spec = self.spec_pump

    spec.outputs = {}

    if self.isClient then
        g_soundManager:deleteSamples(spec.samples)
        g_animationManager:deleteAnimations(spec.animationNodes)

        spec.animationNodes = nil
    end
end

function Pump:getIsPumpAllowed()
    local spec = self.spec_pump

    if spec.requirePoweredOn and not self:getIsPowered() then
        return false
    elseif spec.requireTurnedOn and not self:getIsTurnedOn() then
        return false
    end

    if not self:getCanUsePumpInput(spec.isActive) then
        return false
    end

    return self:getIsPumpOutputsAvailable()
end

---@param isActive boolean
---@return string?
---@nodiscard
function Pump:getPumpWarning(isActive)
    local spec = self.spec_pump

    if spec.requirePoweredOn then
        local isPowered, warning = self:getIsPowered()

        if not isPowered and warning ~= nil then
            return warning
        end
    end

    if spec.requireTurnedOn and not self:getIsTurnedOn() then
        local warning = self:getTurnedOnNotAllowedWarning()

        return warning or g_i18n:getText("warning_attachToPower")
    end

    local canUseInput, warning = self:getCanUsePumpInput(isActive)

    if not canUseInput then
        return warning
    elseif not self:getIsPumpOutputsAvailable() then
        return Pump.L10N_WARNING_STRING.NO_VALID_OUTPUTS
    end
end

---@return PumpConnector
function Pump:getPumpInputConnector()
    local spec = self.spec_pump

    if spec.direction == PumpDirection.REVERSE then
        return spec.outputs[1]
    end

    return spec.input
end

---@return PumpConnector[]
function Pump:getPumpOutputConnectors()
    local spec = self.spec_pump

    if spec.direction == PumpDirection.REVERSE then
        return { spec.input }
    end

    return spec.outputs
end

---@return boolean
---@nodiscard
function Pump:getIsPumpActive()
    return self.spec_pump.isActive
end

---@param isActive boolean
---@param noEventSend? boolean
function Pump:setIsPumpActive(isActive, noEventSend)
    local spec = self.spec_pump

    if spec.isActive ~= isActive then
        SetPumpActiveEvent.sendEvent(self, isActive, noEventSend)

        spec.isActive = isActive
        spec.currentLoad = 0
        spec.currentEfficiencyTime = 0

        if self.isServer then
            if isActive then
                Pump.startFillingLiquid(self)
            else
                Pump.stopFillingLiquid(self)
                self:setIsPumpCirculating(false)
            end
        end

        if self.isClient then
            if self:getIsActiveForInput() then
                Pump.updateActionEvents(self)
            end

            if isActive then
                g_soundManager:playSample(spec.samples.pump)
                g_animationManager:startAnimations(spec.animationNodes)
            else
                g_soundManager:stopSample(spec.samples.pump)
                g_animationManager:stopAnimations(spec.animationNodes)

                if not spec.isAllowed and self:getIsActiveForInput() then
                    g_currentMission:showBlinkingWarning(self:getPumpWarning(not isActive))
                end
            end
        end

        if spec.activeObjectChanges ~= nil then
            ObjectChangeUtil.setObjectChanges(spec.activeObjectChanges, isActive)
        end
    end
end

---@param isCirculating boolean
---@param noEventSend? boolean
function Pump:setIsPumpCirculating(isCirculating, noEventSend)
    local spec = self.spec_pump

    if not self:getIsPumpActive() then
        isCirculating = false
    end

    if spec.isCirculating ~= isCirculating then
        SetPumpCirculatingEvent.sendEvent(self, isCirculating, noEventSend)

        spec.isCirculating = isCirculating

        if spec.circulatingObjectChanges ~= nil then
            ObjectChangeUtil.setObjectChanges(spec.circulatingObjectChanges, isCirculating)
        end
    end
end

---@return number
---@nodiscard
function Pump:getPumpLitersPerSecond()
    local spec = self.spec_pump

    return spec.litersPerSecond * math.max(spec.currentLoad, 0.01)
end

---@return number
---@nodiscard
function Pump:getPumpLoad()
    local spec = self.spec_pump

    return spec.isActive and spec.currentLoad or 0
end

---@return number
---@nodiscard
function Pump:getPumpFillType()
    return self.spec_pump.fillTypeIndex or FillType.UNKNOWN
end

---@param fillTypeIndex number
---@param noEventSend? boolean
function Pump:setPumpFillType(fillTypeIndex, noEventSend)
    local spec = self.spec_pump

    fillTypeIndex = fillTypeIndex or FillType.UNKNOWN

    if spec.fillTypeIndex ~= nil then
        SetPumpFillTypeEvent.sendEvent(self, fillTypeIndex, noEventSend)

        spec.fillTypeIndex = fillTypeIndex

        self:updateInputConnectorInfo()
        self:updateOutputConnectorsInfo()
    end
end

---@return PumpDirection
---@nodiscard
function Pump:getPumpDirection()
    return self.spec_pump.direction
end

---@param direction PumpDirection
---@param noEventSend? boolean
function Pump:setPumpDirection(direction, noEventSend)
    local spec = self.spec_pump

    if spec.direction ~= direction then
        SetPumpDirectionEvent.sendEvent(self, direction, noEventSend)
        spec.direction = direction

        if spec.directionObjectChanges ~= nil then
            ObjectChangeUtil.setObjectChanges(spec.directionObjectChanges, direction == PumpDirection.REVERSE)
        end
    end
end

---@param index number
---@param fillUnit number
---@param noEventSend? boolean
function Pump:setPumpInternalFillUnit(index, fillUnit, noEventSend)
    local connector = self:getPumpConnectorByIndex(index)

    if connector == nil then
        g_pumpControl:warning('Pump:setPumpInternalFillUnit() Could not find pump connector by index "%d"', index)
    elseif connector.connectorId ~= nil then
        g_pumpControl:warning('Pump:setPumpInternalFillUnit() Pump connector "%d" is linked to a hose connector', index)
    elseif connector.object ~= self then
        g_pumpControl:warning('Pump:setPumpInternalFillUnit() Pump connector "%d" is not an internal connection', index)
    elseif not self:getFillUnitExists(fillUnit) then
        g_pumpControl:warning('Pump:setPumpInternalFillUnit() fillUnit "%d" does not exist', fillUnit)
    else
        SetPumpInternalFillUnitEvent.sendEvent(self, index, fillUnit, noEventSend)
        connector.fillUnit = fillUnit
    end

    -- if connector ~= nil and connector.connectorId == nil and connector.object == self and connector.fillUnit ~= fillUnit then
    --     if self:getFillUnitExists(fillUnit) then
    --         SetPumpInternalFillUnitEvent.sendEvent(self, index, fillUnit, noEventSend)
    --         connector.fillUnit = fillUnit
    --     else
    --         g_pumpControl:warning('Pump:setPumpInternalFillUnit() fillUnit %d does not exist', fillUnit)
    --     end
    -- end
end

---@param index number
---@return PumpConnector
function Pump:getPumpConnectorByIndex(index)
    return self.spec_pump.connectors[index]
end

---@param connector PumpConnector
---@param object UmbilicalHoseConnector?
---@param objectConnectorId? number
---@param fillUnitIndex? number
---@param forceUpdate? boolean
function Pump:setPumpConnectorInfo(connector, object, objectConnectorId, fillUnitIndex, forceUpdate)
    local previousValid = connector.isValid

    connector.object = object
    connector.objectConnectorId = objectConnectorId
    connector.fillUnit = fillUnitIndex

    if connector.connectorId ~= nil then
        connector.isValid = connector.object ~= nil and connector.objectConnectorId ~= nil and connector.fillUnit ~= nil
    else
        connector.isValid = connector.object == self and connector.fillUnit ~= nil
    end

    if connector.objectChanges ~= nil and previousValid ~= connector.isValid then
        ObjectChangeUtil.setObjectChanges(connector.objectChanges, connector.isValid)
    end

    if forceUpdate == true then
        self:updatePumpConnectorInfo(connector)
    end
end

---@param connector PumpConnector
function Pump:searchPumpHoseConnector(connector)
    if connector.connectorId ~= nil then
        local hoseConnector = self:getUmbilicalHoseConnector(connector.connectorId)
        if hoseConnector == nil or hoseConnector.connectorType == nil then
            self:setPumpConnectorInfo(connector, nil, nil, nil)
            return
        end

        local hose = self:getUmbilicalHose(connector.connectorId)
        ---@cast hose UmbilicalHoseOrchestrator?

        if hose ~= nil then
            local object, _, objectConnectorId = hose:searchObjectConnector(self, function (obj)
                return not ModUtils.getIsUmbilicalHoseWrench(obj) and obj.specializations ~= nil and SpecializationUtil.hasSpecialization(UmbilicalHoseConnector, obj.specializations)
            end)

            if object ~= nil then
                self:setPumpConnectorInfo(connector, object, objectConnectorId, nil, true)
                return
            end
        end

        self:setPumpConnectorInfo(connector, nil, nil, nil)
    end
end

---@param connector PumpConnector
function Pump:updatePumpConnectorInfo(connector)
    local fillTypeIndex = self:getPumpFillType()

    local hoseConnectorId = connector.connectorId
    local connectorObject = connector.object
    local objectConnectorId = connector.objectConnectorId

    if hoseConnectorId ~= nil then
        local hose = self:getUmbilicalHose(hoseConnectorId)

        if hose ~= nil and connectorObject ~= nil then
            if connectorObject.getUmbilicalHoseConnectorTargetFillUnit ~= nil and objectConnectorId ~= nil then
                local fillUnitIndex = connectorObject:getUmbilicalHoseConnectorTargetFillUnit(objectConnectorId, fillTypeIndex)
                self:setPumpConnectorInfo(connector, connectorObject, objectConnectorId, fillUnitIndex)
                return
            else
                local fillUnitIndex = connectorObject:getFirstValidFillUnitToFill(fillTypeIndex, true)
                self:setPumpConnectorInfo(connector, connectorObject, objectConnectorId, fillUnitIndex)
                return
            end
        end

        self:setPumpConnectorInfo(connector, nil, nil, nil)
    elseif connectorObject ~= self then
        self:setPumpConnectorInfo(connector, nil, nil, nil)
    end
end

function Pump:updateInputConnectorInfo()
    self:updatePumpConnectorInfo(self:getPumpInputConnector())
end

-- ---@deprecated
-- ---@return boolean
-- ---@nodiscard
-- function Pump:getIsPumpInputAvailable()
--     local input = self:getPumpInputConnector()

--     if not input.isValid then
--         return false
--     end

--     local fillTypeIndex = self:getPumpFillType()
--     local object = input.object
--     ---@cast object -nil

--     return object:getFillUnitFillType(input.fillUnit) == fillTypeIndex and object:getFillUnitFillLevel(input.fillUnit) > 0
-- end

---@param isActive boolean
---@return boolean canUse
---@return string warning Warning text returned if canUse = false (otherwise empty string)
---@nodiscard
function Pump:getCanUsePumpInput(isActive)
    local spec = self.spec_pump
    local input = self:getPumpInputConnector()

    if not input.isValid then
        return false, Pump.L10N_WARNING_STRING.NO_VALID_INPUT
    end

    local fillTypeIndex = self:getPumpFillType()
    local isEmpty = input.object:getFillUnitFillLevel(input.fillUnit) == 0

    if isActive and spec.stopIfEmpty and isEmpty then
        return false, Pump.L10N_WARNING_STRING.INPUT_EMPTY
    elseif not isActive and not spec.canStartIfEmpty and isEmpty then
        return false, Pump.L10N_WARNING_STRING.INPUT_EMPTY
    end

    if not isEmpty and input.object:getFillUnitFillType(input.fillUnit) ~= fillTypeIndex then
        return false, Pump.L10N_WARNING_STRING.INPUT_WRONG_FILLTYPE
    end

    return true, 'NO_WARNING'
end

function Pump:updateOutputConnectorsInfo()
    local outputs = self:getPumpOutputConnectors()

    for _, connector in ipairs(outputs) do
        self:updatePumpConnectorInfo(connector)
    end
end

---@return boolean
---@nodiscard
function Pump:getIsPumpOutputsValid()
    local outputs = self:getPumpOutputConnectors()

    for _, output in ipairs(outputs) do
        if output.isValid then
            return true
        end
    end

    return false
end

---@return boolean
---@nodiscard
function Pump:getIsPumpOutputsAvailable()
    local fillTypeIndex = self:getPumpFillType()
    local outputs = self:getPumpOutputConnectors()

    for _, output in ipairs(outputs) do
        if output.isValid and output.object:getFillUnitAllowsFillType(output.fillUnit, fillTypeIndex) then
            return true
        end
    end

    return false
end

---@return PumpConnector[]
---@nodiscard
function Pump:getAvailablePumpOutputs()
    local fillTypeIndex = self:getPumpFillType()
    local outputs = self:getPumpOutputConnectors()
    local result = {}

    for _, output in ipairs(outputs) do
        if output.isValid and output.object:getFillUnitAllowsFillType(output.fillUnit, fillTypeIndex) then
            table.insert(result, output)
        end
    end

    return result
end

---@param connector PumpConnector
---@return UmbilicalHoseOrchestrator?
---@nodiscard
function Pump:getPumpConnectorHose(connector)
    return connector.connectorId ~= nil and self:getUmbilicalHose(connector.connectorId) or nil
end

---@param connector PumpConnector
---@return boolean
---@nodiscard
function Pump:getIsPumpConnectorHoseConnected(connector)
    return self:getPumpConnectorHose(connector) ~= nil
end

---@param dt number
---@param isAllowed boolean
function Pump:updatePumpData(dt, isAllowed)
    local spec = self.spec_pump

    local input = self:getPumpInputConnector()
    local hasLoad = spec.hasThroughput and input.isValid and self:getIsPumpOutputsValid()

    if spec.isActive then
        if hasLoad then
            if spec.currentEfficiencyTime < spec.maxEfficiencyTime then
                spec.currentEfficiencyTime = math.min(spec.currentEfficiencyTime + dt, spec.maxEfficiencyTime)
            end
        elseif spec.currentEfficiencyTime > 0 then
            spec.currentEfficiencyTime = math.max(spec.currentEfficiencyTime - dt, 0)
        end

        spec.maxEfficiencyTime = spec.reachMaxEfficiencyTime
        spec.currentLoad = math.clamp(spec.currentEfficiencyTime / spec.maxEfficiencyTime, 0, 1)
    end

    if hasLoad ~= spec.hasLoad or isAllowed ~= spec.isAllowed then
        spec.hasLoad = hasLoad
        spec.isAllowed = isAllowed
    end

    if spec.currentLoad ~= spec.currentLoadSent or spec.hasLoad ~= spec.hasLoadSent or spec.isAllowed ~= spec.isAllowedSent then
        spec.currentLoadSent = spec.currentLoad
        spec.hasLoadSent = spec.hasLoad
        spec.isAllowedSent = spec.isAllowed

        self:raiseDirtyFlags(spec.dirtyFlag)
    end

    spec.hasThroughput = false
end

---@param dt number
function Pump:updatePump(dt)
    local spec = self.spec_pump

    --[[
        Guaranteed:
        - motorized & turnOnVehicle checks
        - getCanUsePumpInput
        - getIsPumpOutputsAvailable
    ]]

    local input = self:getPumpInputConnector()
    local inputFillLevel = input.object:getFillUnitFillLevel(input.fillUnit)
    local delta = math.min(spec.litersPerMs * dt, inputFillLevel)

    local isAvailable = false
    local isPumpingToSelf = false

    ---@type PumpConnector[]
    local outputs = {}

    for _, output in ipairs(self:getAvailablePumpOutputs()) do
        local object = output.object
        ---@cast object -nil

        if object:getFillUnitFreeCapacity(output.fillUnit) > 0 then
            isAvailable = true
            table.insert(outputs, output)
        end

        if object == input.object and output.fillUnit == input.fillUnit then
            isPumpingToSelf = true
        end
    end

    if spec.allowCirculation and (spec.isCirculating == isAvailable or isPumpingToSelf) then
        self:setIsPumpCirculating(not isAvailable or isPumpingToSelf)
    end

    if not spec.allowCirculation and not isAvailable then
        self:setIsPumpActive(false)
        return
    elseif spec.allowCirculation and spec.isCirculating then
        return
    end

    if spec.fillTypeIndex == nil or spec.fillTypeIndex == FillType.UNKNOWN then
        self:setIsPumpActive(false)
    elseif #outputs == 0 then
        self:setIsPumpActive(false)
    else
        local movedDelta = 0

        if delta ~= 0 then
            local fillTypeIndex = spec.fillTypeIndex
            local remaining = delta

            while remaining > 0 do
                ---@type {output: PumpConnector, freeCapacity: number}[]
                local available = {}

                for _, output in ipairs(outputs) do
                    local freeCapacity = output.object:getFillUnitFreeCapacity(output.fillUnit)

                    if freeCapacity > 0 then
                        table.insert(available, {
                            output = output,
                            freeCapacity = freeCapacity
                        })
                    end
                end

                if #available == 0 then
                    break
                end

                local share = remaining / #outputs
                local distributed = 0

                for _, entry in ipairs(available) do
                    local output = entry.output
                    local amount = math.min(share, entry.freeCapacity)
                    distributed += output.object:addFillUnitFillLevel(self:getOwnerFarmId(), output.fillUnit, amount, fillTypeIndex, ToolType.UNDEFINED)
                end

                if distributed <= 0 then
                    break
                end

                remaining -= distributed
            end

            movedDelta = delta - remaining

            if movedDelta ~= 0 then
                local object = input.object
                ---@cast object -nil

                if object:addFillUnitFillLevel(object:getOwnerFarmId(), input.fillUnit, -movedDelta, spec.fillTypeIndex, ToolType.UNDEFINED) == 0 then
                    movedDelta = 0
                end
            end
        end

        spec.hasThroughput = not spec.isCirculating and movedDelta ~= 0
    end
end

function Pump:startFillingLiquid()
    local input = self:getPumpInputConnector()
    local outputs = self:getPumpOutputConnectors()

    if self:getPumpDirection() == PumpDirection.REVERSE then
        Pump.startFillingConnectorLiquid(self, input, true)

        for _, output in ipairs(outputs) do
            Pump.startFillingConnectorLiquid(self, output)
        end
    else
        Pump.startFillingConnectorLiquid(self, input)

        for _, output in ipairs(outputs) do
            Pump.startFillingConnectorLiquid(self, output, true)
        end
    end
end

---@param connector PumpConnector
---@param reverse? boolean
function Pump:startFillingConnectorLiquid(connector, reverse)
    local spec = self.spec_pump

    if connector.connectorId ~= nil and connector.isValid then
        local hose = self:getUmbilicalHose(connector.connectorId)

        if hose ~= nil then
            local hoseConnector = self:getUmbilicalHoseConnector(connector.connectorId)
            local hoseConnectorType = hoseConnector ~= nil and hoseConnector.connectorType or nil

            if reverse then
                hoseConnectorType = hoseConnectorType == UmbilicalEndpointType.HEAD and UmbilicalEndpointType.TAIL or UmbilicalEndpointType.HEAD
            end

            hose:startLiquidFilling(hoseConnectorType, spec.hoseFillSpeed)
        end
    end
end

function Pump:stopFillingLiquid()
    local input = self:getPumpInputConnector()
    local inputHose = self:getPumpConnectorHose(input)

    if inputHose ~= nil then
        inputHose:stopLiquidFilling()
    end

    local outputs = self:getPumpOutputConnectors()

    for _, output in ipairs(outputs) do
        local hose = self:getPumpConnectorHose(output)

        if hose ~= nil then
            hose:stopLiquidFilling()
        end
    end
end

function Pump:requestUpdateHoseConnections()
    local spec = self.spec_pump

    if not spec.updateHoseConnections then
        self.spec_pump.updateHoseConnections = true

        if self.isServer then
            self:raiseActive()
        end
    end
end

---@param umbilicalHose? UmbilicalHoseOrchestrator
---@param connectorType? number
---@param connectorId? number
function Pump:onAttachUmbilicalHose(umbilicalHose, connectorType, connectorId)
    Pump.requestUpdateHoseConnections(self)
end

---@param umbilicalHose? UmbilicalHoseOrchestrator
---@param connectorType? number
---@param connectorId? number
function Pump:onUmbilicalHoseChainChanged(umbilicalHose, connectorType, connectorId)
    Pump.requestUpdateHoseConnections(self)
end

---@param umbilicalHose? UmbilicalHoseOrchestrator
---@param connectorId? number
function Pump:onDetachUmbilicalHose(umbilicalHose, connectorId)
    if umbilicalHose ~= nil then
        umbilicalHose:stopLiquidFilling()
    end

    Pump.requestUpdateHoseConnections(self)
end

function Pump:onStopMotor()
    local spec = self.spec_pump

    if self.isServer and spec.requirePoweredOn then
        self:setIsPumpActive(false)
    end
end

function Pump:onTurnedOff()
    local spec = self.spec_pump

    if self.isServer and spec.requireTurnedOn then
        self:setIsPumpActive(false)
    end
end

---@param dt number
---@param isActiveForInput boolean
function Pump:onUpdate(dt, isActiveForInput)
    local spec = self.spec_pump

    if spec.updateHoseConnections then
        spec.updateHoseConnections = false

        local input = self:getPumpInputConnector()
        self:searchPumpHoseConnector(input)

        local outputs = self:getPumpOutputConnectors()
        for _, output in ipairs(outputs) do
            self:searchPumpHoseConnector(output)
        end

        if spec.isActive then
            Pump.startFillingLiquid(self)
        end
    end

    if isActiveForInput and self.isClient then
        Pump.updateActionEvents(self)
    end
end

---@param dt number
function Pump:onUpdateTick(dt)
    local spec = self.spec_pump

    self:updateInputConnectorInfo()
    self:updateOutputConnectorsInfo()

    if self.isServer then
        local isAllowed = self:getIsPumpAllowed()
        spec.isAllowed = isAllowed

        if not isAllowed then
            self:setIsPumpActive(false)
        end

        self:updatePumpData(dt, isAllowed)

        if self:getIsPumpActive() then
            self:updatePump(dt)
            self:raiseActive()
        end
    end
end

---@param isActiveForInput boolean
---@param isActiveForInputIgnoreSelection boolean
function Pump:onRegisterActionEvents(isActiveForInput, isActiveForInputIgnoreSelection)
    if self.isClient then
        local spec = self.spec_pump

        self:clearActionEventsTable(spec.actionEvents)

        if isActiveForInput then
            local _, actionEventId = self:addActionEvent(spec.actionEvents, Pump.ACTION_TOGGLE_STATE, self, Pump.actionEventTogglePump, false, true, false, true)
            g_inputBinding:setActionEventText(actionEventId, spec.isActive and Pump.L10N_ACTION_STRING.DEACTIVATE or Pump.L10N_ACTION_STRING.ACTIVATE)
            g_inputBinding:setActionEventTextVisibility(actionEventId, true)
            g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_HIGH)

            if #spec.supportedFillTypes > 1 then
                _, actionEventId = self:addActionEvent(spec.actionEvents, Pump.ACTION_SELECT_FILLTYPE, self, Pump.actionEventSelectPumpFillType, false, true, false, true)
                g_inputBinding:setActionEventText(actionEventId, Pump.L10N_ACTION_STRING.SELECT_FILLTYPE)
                g_inputBinding:setActionEventTextVisibility(actionEventId, true)
                g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_HIGH)
            end

            if spec.isBidirectional then
                _, actionEventId = self:addActionEvent(spec.actionEvents, Pump.ACTION_TOGGLE_DIRECTION, self, Pump.actionEventTogglePumpDirection, false, true, false, true)
                g_inputBinding:setActionEventText(actionEventId, spec.direction == PumpDirection.FORWARD and Pump.L10N_ACTION_STRING.REVERSE_DIRECTION or Pump.L10N_ACTION_STRING.RESET_DIRECTION)
                g_inputBinding:setActionEventTextVisibility(actionEventId, true)
                g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_HIGH)
            end
        end
    end
end

function Pump:updateActionEvents()
    local spec = self.spec_pump
    local actionEvent = spec.actionEvents[Pump.ACTION_TOGGLE_STATE]


    if actionEvent ~= nil then
        g_inputBinding:setActionEventText(actionEvent.actionEventId, spec.isActive and Pump.L10N_ACTION_STRING.DEACTIVATE or Pump.L10N_ACTION_STRING.ACTIVATE)
    end

    if spec.isBidirectional then
        actionEvent = spec.actionEvents[Pump.ACTION_TOGGLE_DIRECTION]

        if actionEvent ~= nil then
            g_inputBinding:setActionEventText(actionEvent.actionEventId, spec.direction == PumpDirection.FORWARD and Pump.L10N_ACTION_STRING.REVERSE_DIRECTION or Pump.L10N_ACTION_STRING.RESET_DIRECTION)
        end
    end
end

function Pump:onRegisterDashboardValueTypes()
    if self.registerDashboardValueType ~= nil then
        local pumpActive = DashboardValueType.new('pump', 'pumpActive')
        pumpActive:setValue(self, 'getIsPumpActive')
        self:registerDashboardValueType(pumpActive)

        local pumpLoad = DashboardValueType.new('pump', 'pumpLoad')
        pumpLoad:setValue(self, 'getPumpLoad')
        self:registerDashboardValueType(pumpLoad)

        local pumpDirection = DashboardValueType.new('direction', 'pumpDirection')
        pumpLoad:setValue(self, 'getPumpDirection')
        self:registerDashboardValueType(pumpDirection)
    end
end

---@param isActiveForInput boolean
---@param isActiveForInputIgnoreSelection boolean
function Pump:onDraw(isActiveForInput, isActiveForInputIgnoreSelection)
    if isActiveForInput then
        g_pumpHud:draw(self)
    end
end

---@param streamId number
---@param connection Connection
function Pump:onWriteStream(streamId, connection)
    local spec = self.spec_pump

    streamWriteBool(streamId, spec.isActive)
    streamWriteBool(streamId, spec.isCirculating)
    streamWriteUIntN(streamId, spec.fillTypeIndex, FillTypeManager.SEND_NUM_BITS)
    streamWriteUIntN(streamId, spec.direction, 2)

    for i in 1, #spec.connectors do
        local connector = spec.connectors[i]
        if streamWriteBool(streamId, connector.connectorId == nil and connector.object == self and connector.fillUnit ~= nil) then
            streamWriteInt8(streamId, connector.fillUnit)
        end
    end
end

---@param streamId number
---@param connection Connection
function Pump:onReadStream(streamId, connection)
    local spec = self.spec_pump

    self:setIsPumpActive(streamReadBool(streamId), true)
    self:setIsPumpCirculating(streamReadBool(streamId), true)
    local fillTypeIndex = streamReadUIntN(streamId, FillTypeManager.SEND_NUM_BITS)
    self:setPumpFillType(fillTypeIndex, true)
    self:setPumpDirection(streamReadUIntN(streamId, 2), true)

    for i in 1, #spec.connectors do
        if streamReadBool(streamId) then
            local connector = spec.connectors[i]
            connector.fillUnit = streamReadUInt8(streamId)
        end
    end
end

---@param streamId number
---@param connection Connection
---@param dirtyMask number
function Pump:onWriteUpdateStream(streamId, connection, dirtyMask)
    local spec = self.spec_pump

    if not connection:getIsServer() then
        if streamWriteBool(streamId, bit32.band(dirtyMask, spec.dirtyFlag) ~= 0) then
            streamWriteFloat32(streamId, spec.currentLoad)
            streamWriteBool(streamId, spec.hasLoad)
            streamWriteBool(streamId, spec.isAllowed)
        end
    end
end

---@param streamId number
---@param timestamp number
---@param connection Connection
function Pump:onReadUpdateStream(streamId, timestamp, connection)
    local spec = self.spec_pump

    if connection:getIsServer() then
        if streamReadBool(streamId) then
            spec.currentLoad = streamReadFloat32(streamId)
            spec.hasLoad = streamReadBool(streamId)
            spec.isAllowed = streamReadBool(streamId)
        end
    end
end

function Pump:actionEventTogglePump()
    local spec = self.spec_pump

    if spec.isAllowed then
        self:setIsPumpActive(not self:getIsPumpActive())
    elseif self.isClient then
        g_currentMission:showBlinkingWarning(self:getPumpWarning(false))
    end
end

function Pump:actionEventTogglePumpDirection()
    local spec = self.spec_pump

    if spec.isBidirectional then
        if spec.direction == PumpDirection.FORWARD then
            self:setPumpDirection(PumpDirection.REVERSE)
        else
            self:setPumpDirection(PumpDirection.FORWARD)
        end
    end
end

function Pump:actionEventSelectPumpFillType()
    local spec = self.spec_pump

    if #spec.supportedFillTypes > 1 then
        g_selectFillTypeDialog:setSelectCallback(Pump.onSelectFillTypeCallback, self)
        g_selectFillTypeDialog:show(spec.supportedFillTypes, spec.fillTypeIndex)
    end
end

---@param fillTypeIndex? number
---@param clickOk boolean
function Pump:onSelectFillTypeCallback(fillTypeIndex, clickOk)
    if clickOk and fillTypeIndex ~= nil then
        self:setPumpFillType(fillTypeIndex)
    end
end

--- Overwritten functions

---@return boolean
function Pump:getDoConsumePtoPower(superFunc)
    return self.spec_pump.isActive or superFunc(self)
end

---@return number
---@return number
function Pump:getConsumingLoad(superFunc)
    local value, count = superFunc(self)
    local load = self.spec_pump.currentLoad

    return value + load, count + 1
end

---@return boolean
function Pump:getIsOperating(superFunc)
    return self.spec_pump.isActive or superFunc(self)
end

---@return boolean
function Pump:getRequiresPower(superFunc)
    return self.spec_pump.isActive or superFunc(self)
end

---@return boolean
function Pump:getUseTurnedOnSchema(superFunc)
    return self.spec_pump.isActive or superFunc(self)
end

---@return boolean
function Pump:getIsPowerTakeOffActive(superFunc)
    return self.spec_pump.isActive or superFunc(self)
end

---@return number
function Pump:getPtoRpm(superFunc)
    local spec = self.spec_pump
    local rpm = superFunc(self)

    if spec.isActive then
        local load = spec.currentLoad
        ---@diagnostic disable-next-line: undefined-field
        local maxRpm = self.spec_powerConsumer.ptoRpm

        if maxRpm > 540 then
            local virtualCapRpm = rpm * 0.4
            maxRpm = maxRpm - virtualCapRpm
        end
        return maxRpm * math.max(load, 0.75)
    else
        return rpm
    end
end

---@return boolean
function Pump:getIsEnterable(superFunc)
    ---@diagnostic disable-next-line: undefined-field
    if self.getAttacherVehicle ~= nil and self:getAttacherVehicle() ~= nil then
        return false
    end

    return superFunc(self)
end

---@return boolean
function Pump:getIsInteractive(superFunc)
    ---@diagnostic disable-next-line: undefined-field
    if self.getAttacherVehicle ~= nil and self:getAttacherVehicle() ~= nil then
        return false
    end

    return superFunc(self)
end

g_soundManager:registerModifierType('PUMP_LOAD', Pump.getPumpLoad)
