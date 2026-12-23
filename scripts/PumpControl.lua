---@class HoseConnectorType
---@field name string
---@field uniqueId string
---@field i3dFilename string

---@class PumpControl
---@field gestureShape GestureShape
---@field injectTypeSpecializations table<string, {typeName: string, specName: string}[]>
---@field connectorTypes table<string, HoseConnectorType>
PumpControl = {}
PumpControl.DEFAULT_HOSE_DIAMETER = 5
PumpControl.BASE_HOSE_DIAMETER = 5
PumpControl.HOSE_DIAMETERS = { 3, 5, 8, 10 }

local PumpControl_mt = Class(PumpControl)

---@return PumpControl
---@nodiscard
function PumpControl.new()
    ---@type PumpControl
    local self = setmetatable({}, PumpControl_mt)

    self.connectorTypes = {}
    self.injectTypeSpecializations = {
        vehicle = {},
        handTool = {},
        placeable = {}
    }
    self.gestureShape = GestureShape.new()

    ---@diagnostic disable-next-line: undefined-global
    g_onCreateUtil.activateOnCreateFunctions = Utils.appendedFunction(g_onCreateUtil.activateOnCreateFunctions, self.loadMods)

    TypeManager.finalizeTypes = Utils.appendedFunction(TypeManager.finalizeTypes, self.finalizeTypes)

    return self
end

---@param typeId string
---@return boolean
---@nodiscard
function PumpControl:isValidConnectorTypeId(typeId)
    return typeId == PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR or self.connectorTypes[typeId] ~= nil
end

function PumpControl:loadHoseConnectors()
    ---@type Mod[]
    local mods = g_mpLoadingScreen.missionDynamicInfo.mods

    for _, mod in ipairs(mods) do
        ---@type XMLFile?
        local xmlFile = XMLFile.loadIfExists('hoseConnectorTypes_modDesc', mod.modDir .. 'modDesc.xml')

        if xmlFile ~= nil then
            xmlFile:iterate('modDesc.hoseConnectorTypes.type', function (_, key)
                self:loadHoseConnectorType(xmlFile, key, mod.modDir, mod.modName)
            end)

            xmlFile:delete()
        end
    end
end

---@param xmlFile XMLFile
---@param key string
---@param baseDir string
---@param modEnv? string
function PumpControl:loadHoseConnectorType(xmlFile, key, baseDir, modEnv)
    local filename = getXMLString(xmlFile.handle, key .. '#filename')
    local uniqueId = getXMLString(xmlFile.handle, key .. '#uniqueId')

    if filename == nil then
        Logging.xmlError(xmlFile, 'PumpControl:loadHoseConnectorType() filename is nil (%s#filename)')
        return
    elseif uniqueId == nil then
        Logging.xmlError(xmlFile, 'PumpControl:loadHoseConnectorType() uniqueId is nil (%s#uniqueId)', key)
        return
    end

    local name = g_i18n:convertText(Utils.getNoNil(getXMLString(xmlFile.handle, key .. '#name'), uniqueId), modEnv)
    ---@cast name string

    local i3dFilename = Utils.getFilename(filename, baseDir)
    ---@cast i3dFilename string

    local i3dNode, sharedId, failedReason = g_i3DManager:loadSharedI3DFile(i3dFilename, false, false)
    if failedReason ~= LoadI3DFailedReason.NONE then
        Logging.error('PumpControl:loadHoseConnectorType() Failed to load I3D file "%s"! Reason: %s', i3dFilename, failedReason)
        return false
    end

    if getNumOfChildren(i3dNode) == 0 then
        Logging.error('PumpControl:loadHoseConnectorType() Empty I3D file "%s"', i3dFilename)
        delete(i3dNode)
        return
    end

    local cache = g_pumpsAndHoses.umbilicalShapeNodePool

    if sharedId ~= nil then
        table.insert(cache.sharedIds, sharedId)
    end

    local node = getChildAt(i3dNode, 0)

    unlink(node)
    local registered = cache:registerSource(uniqueId, node)
    delete(i3dNode)

    if registered then
        self.connectorTypes[uniqueId] = {
            name = name or uniqueId,
            uniqueId = uniqueId,
            i3dFilename = i3dFilename
        }
        g_pumpControl:debug('Registered hose connector type "%s"', uniqueId)
    end
end

function PumpControl:initialize()
    self:loadHoseConnectors()

    self:loadVehicleSpecializations()
    self:loadPlaceableSpecializations()
    self:loadHandToolSpecializations()

    if not g_dedicatedServer then
        g_modGui:load()
    end
end

---@param str string
---@param ... any
function PumpControl:debug(str, ...)
    print('DEBUG:  ' .. string.format(str, ...))
end

---@param str string
---@param ... any
function PumpControl:warning(str, ...)
    print('DEBUG WARNING:  ' .. string.format(str, ...))
end

---@param type 'vehicle'|'placeable'|'handTool'
---@param typeName string
---@param specName string
function PumpControl:registerTypeInjection(type, typeName, specName)
    if self.injectTypeSpecializations[type] ~= nil then
        table.insert(self.injectTypeSpecializations[type], { typeName = typeName, specName = specName })
    end
end

---@private
---@param fullTypeName string
---@param specializationName string
---@param typeManager TypeManager
function PumpControl:injectTypeSpecialization(fullTypeName, specializationName, typeManager)
    local modName, typeName = table.unpack(string.split(fullTypeName, '.'))
    local typeEntry = typeManager:getTypeByName(typeName, modName)

    if typeEntry ~= nil then
        specializationName = string.format('%s.%s', g_modName, specializationName)
        if typeManager:addSpecialization(fullTypeName, specializationName) then
            self:debug('Injected specialization "%s" to %s type "%s"', specializationName, typeManager.typeName, fullTypeName)
        end
    else
        Logging.warning('PumpControl:injectTypeSpecialization() Unable to find %s type "%s"', typeManager.typeName, fullTypeName)
    end
end

function PumpControl:loadVehicleSpecializations()
    g_specializationManager:addSpecialization('pump', 'Pump', g_modDirectory .. 'scripts/specializations/Pump.lua', g_modName)
    g_specializationManager:addSpecialization('liquidSource', 'LiquidSource', g_modDirectory .. 'scripts/specializations/LiquidSource.lua', g_modName)

    g_specializationManager:addSpecialization('attachableMotorized', 'AttachableMotorized', g_modDirectory .. 'scripts/specializations/AttachableMotorized.lua', g_modName)
end

function PumpControl:loadPlaceableSpecializations()
    g_placeableSpecializationManager:addSpecialization('placeableVehicle', 'PlaceableVehicleCustom', g_modDirectory .. 'scripts/placeableSpecializations/PlaceableVehicle.lua', g_modName)
end

function PumpControl:loadHandToolSpecializations()
    g_handToolSpecializationManager:addSpecialization('umbilicalHoseWrenchExtension', 'UmbilicalHoseWrenchExtension', g_modDirectory .. 'scripts/handTools/UmbilicalHoseWrenchExtension.lua', g_modName)
    g_handToolSpecializationManager:addSpecialization('umbilicalHoseWrenchDebug', 'UmbilicalHoseWrenchDebug', g_modDirectory .. 'scripts/handTools/UmbilicalHoseWrenchDebug.lua', g_modName)
end

function PumpControl.loadMods()
    g_interactiveControlExtension:onModsLoaded()
end

---@param typeManager TypeManager
function PumpControl.finalizeTypes(typeManager)
    local typeSpecs = g_pumpControl.injectTypeSpecializations[typeManager.typeName]

    if typeSpecs ~= nil then
        for _, entry in ipairs(typeSpecs) do
            g_pumpControl:injectTypeSpecialization(entry.typeName, entry.specName, typeManager)
        end
    end
end

---@diagnostic disable-next-line: lowercase-global
g_pumpControl = PumpControl.new()
