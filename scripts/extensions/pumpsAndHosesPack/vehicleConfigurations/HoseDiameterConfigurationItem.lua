---@class HoseDiameterConfigurationItem : VehicleConfigurationItem
---@field superClass fun(): VehicleConfigurationItem
---@field hasDefaultName boolean
---@field name string
---@field diameter number
HoseDiameterConfigurationItem = {}
HoseDiameterConfigurationItem.XML_CONFIG_NAME = 'hoseDiameter'

local BigHoseDiameterConfigurationItem_mt = Class(HoseDiameterConfigurationItem, VehicleConfigurationItem)

function HoseDiameterConfigurationItem.new(configName, customMt)
    return VehicleConfigurationItem.new(configName, customMt or BigHoseDiameterConfigurationItem_mt)
end

---@param xmlFile XMLFile
---@param baseKey string
---@param configKey string
---@param baseDirectory string
---@param customEnvironment any
---@return boolean
function HoseDiameterConfigurationItem:loadFromXML(xmlFile, baseKey, configKey, baseDirectory, customEnvironment)
    if not HoseDiameterConfigurationItem:superClass().loadFromXML(self, xmlFile, baseKey, configKey, baseDirectory, customEnvironment) then
        return false
    end

    self.diameter = xmlFile:getValue(configKey .. '#diameter', PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)

    if self.hasDefaultName then
        self.name = string.format('%d"', math.floor(self.diameter))
        self.hasDefaultName = false
    end

    return true
end

function HoseDiameterConfigurationItem.registerXMLPaths(schema, rootPath, configPath)
    HoseDiameterConfigurationItem:superClass().registerXMLPaths(schema, rootPath, configPath)

    schema:register(XMLValueType.FLOAT, configPath .. '#diameter', 'Hose diameter in inches', PumpControl.DEFAULT_HOSE_DIAMETER)
end

g_vehicleConfigurationManager:addConfigurationType('hoseDiameter', 'HOSE DIAMETER', nil, HoseDiameterConfigurationItem)
