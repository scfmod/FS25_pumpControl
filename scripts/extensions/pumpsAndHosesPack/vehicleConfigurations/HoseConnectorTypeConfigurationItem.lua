---@class HoseConnectorTypeConfigurationItem : VehicleConfigurationItem
---@field superClass fun(): VehicleConfigurationItem
---@field hasDefaultName boolean
---@field name string
---@field connectorTypeId string
HoseConnectorTypeConfigurationItem = {}
HoseConnectorTypeConfigurationItem.XML_CONFIG_NAME = 'hoseConnectorType'

local HoseConnectorTypeConfigurationItem_mt = Class(HoseConnectorTypeConfigurationItem, VehicleConfigurationItem)

function HoseConnectorTypeConfigurationItem.new(configName, customMt)
    return VehicleConfigurationItem.new(configName, customMt or HoseConnectorTypeConfigurationItem_mt)
end

---@param xmlFile XMLFile
---@param baseKey string
---@param configKey string
---@param baseDirectory string
---@param customEnvironment any
---@return boolean
function HoseConnectorTypeConfigurationItem:loadFromXML(xmlFile, baseKey, configKey, baseDirectory, customEnvironment)
    if not HoseConnectorTypeConfigurationItem:superClass().loadFromXML(self, xmlFile, baseKey, configKey, baseDirectory, customEnvironment) then
        return false
    end

    self.connectorTypeId = xmlFile:getValue(configKey .. '#typeId', PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)

    if self.hasDefaultName then
        if self.connectorTypeId == PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR then
            self.name = g_i18n:getText('setting_scalingModeDefault')
        else
            local typeEntry = g_pumpControl.connectorTypes[self.connectorTypeId]
            if typeEntry ~= nil then
                self.name = typeEntry.name
            else
                self.name = self.connectorTypeId
            end
        end
        self.hasDefaultName = false
    end

    if not g_pumpControl:isValidConnectorTypeId(self.connectorTypeId) then
        Logging.xmlWarning(xmlFile, 'Hose connector configuration typeId "%*" was not found, using default connector (%s)', self.connectorTypeId, configKey .. '#typeId')
    end

    return true
end

---@param schema XMLSchema
---@param rootPath string
---@param configPath string
function HoseConnectorTypeConfigurationItem.registerXMLPaths(schema, rootPath, configPath)
    HoseConnectorTypeConfigurationItem:superClass().registerXMLPaths(schema, rootPath, configPath)

    schema:register(XMLValueType.STRING, configPath .. '#typeId', 'Hose connector type ID', PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)
end

g_vehicleConfigurationManager:addConfigurationType('hoseConnectorType', 'HOSE CONNECTOR TYPE', nil, HoseConnectorTypeConfigurationItem)
