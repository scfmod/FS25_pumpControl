---@class LiquidSourceEntry
---@field index number
---@field connectorIndex? number
---@field requireWaterplane boolean
---@field fillTypeName string
---@field fillTypeIndex number
---@field capacity number

---@class LiquidSource_spec
---@field useWaterplaneRaycast boolean
---@field raycastNode number
---@field raycastMaxDistance number
---@field raycastOffsetY number
---@field raycastUseWorldNegY boolean
---@field waterplaneId? number
---@field prevRaycastTime number
---@field raycastInterval number
---@field entries table<number, LiquidSourceEntry>

---@class LiquidSource : Vehicle, UmbilicalHoseConnector
---@field spec_liquidSource LiquidSource_spec
LiquidSource = {}

LiquidSource.SPEC_NAME = string.format('spec_%s.liquidSource', g_modName)
LiquidSource.SCHEMA_KEY = 'vehicle.liquidSource'
LiquidSource.DEFALT_RAYCAST_DISTANCE = 5

function LiquidSource.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(UmbilicalHoseConnector, specializations)
end

function LiquidSource.initSpecialization()
    local schema = Vehicle.xmlSchema
    schema:setXMLSpecializationType('LiquidSource')
    LiquidSource.registerXMLPaths(schema, LiquidSource.SCHEMA_KEY)
    schema:setXMLSpecializationType()
end

---@param schema XMLSchema
---@param key string
function LiquidSource.registerXMLPaths(schema, key)
    schema:register(XMLValueType.INT, key .. '.sourceUnit(?)#connectorIndex', 'Connector index')
    schema:register(XMLValueType.STRING, key .. '.sourceUnit(?)#fillType', 'Fill type name', nil, true)
    schema:register(XMLValueType.INT, key .. '.sourceUnit(?)#capacity', '', 100000)
    schema:register(XMLValueType.BOOL, key .. '.sourceUnit(?)#requireWaterplane', 'Require water raycast hitting a water plane to enable', false)

    schema:register(XMLValueType.NODE_INDEX, key .. '.raycast#node', 'Raycast node. Only required if any units has requireWaterplane set to true')
    schema:register(XMLValueType.FLOAT, key .. '.raycast#maxDistance', 'Max raycast distance', LiquidSource.DEFALT_RAYCAST_DISTANCE)
    schema:register(XMLValueType.FLOAT, key .. '.raycast#offsetY', 'Raycast position Y offset', 0)
    schema:register(XMLValueType.BOOL, key .. '.raycast#useWorldNegY', 'Use world Y axis for raycast direction', true)
end

function LiquidSource.registerFunctions(vehicleType)
    SpecializationUtil.registerFunction(vehicleType, 'getLiquidSourceByIndex', LiquidSource.getLiquidSourceByIndex)
    SpecializationUtil.registerFunction(vehicleType, 'findLiquidSourceByConnectorId', LiquidSource.findLiquidSourceByConnectorId)
end

function LiquidSource.registerOverwrittenFunctions(vehicleType)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitExists', LiquidSource.getFillUnitExists)
    ModUtils.registerOverwrittenFunction(vehicleType, 'addFillUnitFillLevel', LiquidSource.addFillUnitFillLevel)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFirstValidFillUnitToFill', LiquidSource.getFirstValidFillUnitToFill)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitFillLevel', LiquidSource.getFillUnitFillLevel)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitFreeCapacity', LiquidSource.getFillUnitFreeCapacity)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitCapacity', LiquidSource.getFillUnitCapacity)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitFillLevelPercentage', LiquidSource.getFillUnitFillLevelPercentage)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitCanBeFilled', LiquidSource.getFillUnitCanBeFilled)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitFillType', LiquidSource.getFillUnitFillType)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getFillUnitAllowsFillType', LiquidSource.getFillUnitAllowsFillType)
    ModUtils.registerOverwrittenFunction(vehicleType, 'getUmbilicalHoseConnectorTargetFillUnit', LiquidSource.getUmbilicalHoseConnectorTargetFillUnit)
end

function LiquidSource.registerEventListeners(vehicleType)
    SpecializationUtil.registerEventListener(vehicleType, 'onLoad', LiquidSource)
    SpecializationUtil.registerEventListener(vehicleType, 'onUpdateTick', LiquidSource)
end

function LiquidSource:onLoad()
    self.spec_liquidSource = self[LiquidSource.SPEC_NAME]
    local spec = self.spec_liquidSource
    ---@type XMLFile
    local xmlFile = self.xmlFile

    spec.prevRaycastTime = 0
    spec.raycastInterval = 1000
    spec.useWaterplaneRaycast = false
    spec.waterplaneId = nil
    spec.entries = {}

    local indexOffset = 0

    if SpecializationUtil.hasSpecialization(FillUnit, self.specializations) then
        ---@diagnostic disable-next-line: undefined-field
        local spec_fillUnit = self.spec_fillUnit
        indexOffset = #spec_fillUnit.fillUnits
    end

    xmlFile:iterate(LiquidSource.SCHEMA_KEY .. '.sourceUnit', function (index, key)
        index = index + indexOffset

        local fillTypeName = xmlFile:getValue(key .. '#fillType')
        local fillTypeIndex = g_fillTypeManager:getFillTypeIndexByName(fillTypeName)

        if fillTypeIndex ~= nil then
            local capacity = xmlFile:getValue(key .. '#capacity', 100000)
            local connectorIndex = xmlFile:getValue(key .. '#connectorIndex')
            local requireWaterplane = xmlFile:getValue(key .. '#requireWaterplane', false)

            spec.entries[index] = {
                index = index,
                connectorIndex = connectorIndex,
                requireWaterplane = requireWaterplane,
                fillTypeName = fillTypeName,
                fillTypeIndex = fillTypeIndex,
                capacity = capacity
            }

            if requireWaterplane then
                spec.useWaterplaneRaycast = true
            end
        else
            Logging.xmlError(xmlFile, 'Unknown fillType "%*" (%s)', fillTypeName, key .. '#fillType')
        end
    end)


    if spec.useWaterplaneRaycast then
        spec.raycastNode = xmlFile:getValue(LiquidSource.SCHEMA_KEY .. '.raycast#node', nil, self.components, self.i3dMappings)

        if spec.raycastNode ~= nil then
            spec.raycastMaxDistance = xmlFile:getValue(LiquidSource.SCHEMA_KEY .. '.raycast#maxDistance', LiquidSource.DEFALT_RAYCAST_DISTANCE)
            spec.raycastOffsetY = xmlFile:getValue(LiquidSource.SCHEMA_KEY .. '.raycast#offsetY', 0)
            spec.raycastUseWorldNegY = xmlFile:getValue(LiquidSource.SCHEMA_KEY .. '.raycast#useWorldNegY', true)
        else
            Logging.xmlError(xmlFile, 'Could not find raycast node (%s)', LiquidSource.SCHEMA_KEY .. '.raycastNode#node')
            spec.useWaterplaneRaycast = false
            SpecializationUtil.removeEventListener(self, 'onUpdateTick', LiquidSource)
        end
    else
        SpecializationUtil.removeEventListener(self, 'onUpdateTick', LiquidSource)
    end
end

---@param index number
---@return LiquidSourceEntry?
function LiquidSource:getLiquidSourceByIndex(index)
    if self.spec_liquidSource ~= nil then
        return self.spec_liquidSource.entries[index]
    end
end

---@param superFunc function
---@param fillUnitIndex number
---@return boolean
function LiquidSource:getFillUnitExists(superFunc, fillUnitIndex)
    local item = self:getLiquidSourceByIndex(fillUnitIndex)

    if item ~= nil then
        return true
    elseif superFunc ~= nil then
        return superFunc(self, fillUnitIndex)
    end

    return false
end

---@param superFunc function?
---@param farmId number?
---@param fillUnitIndex number
---@param delta number
---@param fillTypeIndex number?
---@param toolType any
---@return number
function LiquidSource:addFillUnitFillLevel(superFunc, farmId, fillUnitIndex, delta, fillTypeIndex, toolType)
    local spec = self.spec_liquidSource
    local item = self:getLiquidSourceByIndex(fillUnitIndex)

    if item ~= nil then
        if item.fillTypeIndex ~= fillTypeIndex then
            return 0
        elseif item.requireWaterplane and spec.waterplaneId == nil then
            return 0
        end

        return delta < 0 and delta or 0
    elseif superFunc ~= nil then
        return superFunc(self, farmId, fillUnitIndex, delta, fillTypeIndex, toolType)
    end

    return 0
end

---@param superFunc? function
---@param fillTypeIndex number
---@param ignoreCapacity? boolean
---@return number?
function LiquidSource:getFirstValidFillUnitToFill(superFunc, fillTypeIndex, ignoreCapacity)
    local spec = self.spec_liquidSource

    if ignoreCapacity then
        for _, entry in pairs(spec.entries) do
            if entry.fillTypeIndex == fillTypeIndex then
                return entry.index
            end
        end
    end

    if superFunc ~= nil then
        return superFunc(self, fillTypeIndex, ignoreCapacity)
    end
end

---@param superFunc? function
---@param fillUnitIndex number
---@return number?
function LiquidSource:getFillUnitFillLevel(superFunc, fillUnitIndex)
    local spec = self.spec_liquidSource
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry ~= nil then
        if entry.requireWaterplane and not spec.waterplaneId then
            return 0
        end
        return entry.capacity
    elseif superFunc ~= nil then
        return superFunc(self, fillUnitIndex)
    end
end

---@param superFunc? function
---@return number?
function LiquidSource:getFillUnitCapacity(superFunc, fillUnitIndex)
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry ~= nil then
        return entry.capacity
    elseif superFunc ~= nil then
        return superFunc(self, fillUnitIndex)
    end
end

---@param superFunc? function
---@param fillUnitIndex number
---@param fillTypeIndex? number
---@param farmId? number
---@return number?
function LiquidSource:getFillUnitFreeCapacity(superFunc, fillUnitIndex, fillTypeIndex, farmId)
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry ~= nil then
        return 0
    elseif superFunc ~= nil then
        return superFunc(self, fillUnitIndex, fillTypeIndex, farmId)
    end
end

---@param superFunc? function
---@param fillUnitIndex number
---@return number?
function LiquidSource:getFillUnitFillLevelPercentage(superFunc, fillUnitIndex)
    local spec = self.spec_liquidSource
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry ~= nil then
        if entry.requireWaterplane and not spec.waterplaneId then
            return 0
        end

        return 1
    elseif superFunc ~= nil then
        return superFunc(self, fillUnitIndex)
    end
end

---@param superFunc function?
---@param fillUnitIndex number
---@param fillTypeIndex? number
---@param ignoreCapacity? boolean
---@return boolean
function LiquidSource:getFillUnitCanBeFilled(superFunc, fillUnitIndex, fillTypeIndex, ignoreCapacity)
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry == nil and superFunc ~= nil then
        return superFunc(self, fillUnitIndex, fillTypeIndex, ignoreCapacity)
    end

    return false
end

---@param superFunc function?
---@param fillUnitIndex number
---@return number?
function LiquidSource:getFillUnitFillType(superFunc, fillUnitIndex)
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry ~= nil then
        return entry.fillTypeIndex
    elseif superFunc ~= nil then
        return superFunc(self, fillUnitIndex)
    end
end

---@param superFunc function?
---@param fillUnitIndex number
---@param fillTypeIndex? number
---@return boolean
function LiquidSource:getFillUnitAllowsFillType(superFunc, fillUnitIndex, fillTypeIndex)
    local entry = self:getLiquidSourceByIndex(fillUnitIndex)

    if entry == nil and superFunc ~= nil then
        return superFunc(self, fillUnitIndex, fillTypeIndex)
    end

    return false
end

---@param connectorId number
---@param fillTypeIndex number
---@return LiquidSourceEntry?
function LiquidSource:findLiquidSourceByConnectorId(connectorId, fillTypeIndex)
    local spec = self.spec_liquidSource

    for _, entry in pairs(spec.entries) do
        if entry.connectorIndex == connectorId and entry.fillTypeIndex == fillTypeIndex then
            return entry
        end
    end
end

---@param superFunc function
---@param connectorId number
---@param fillTypeIndex number
---@return number? fillUnitIndex
function LiquidSource:getUmbilicalHoseConnectorTargetFillUnit(superFunc, connectorId, fillTypeIndex)
    local entry = self:findLiquidSourceByConnectorId(connectorId, fillTypeIndex)

    if entry ~= nil then
        return entry.index
    end

    if superFunc ~= nil then
        return superFunc(self, connectorId, fillTypeIndex)
    end
end

---@param dt number
function LiquidSource:onUpdateTick(dt)
    local spec = self.spec_liquidSource

    if g_time - spec.prevRaycastTime > spec.raycastInterval then
        local x, y, z = getWorldTranslation(spec.raycastNode)
        local dx, dy, dz = 0, -1, 0

        if not spec.raycastUseWorldNegY then
            dx, dy, dz = localDirectionToWorld(spec.raycastNode, 0, -1, 0)
        end

        spec.waterplaneId = RaycastUtil.raycastClosest(x, y + spec.raycastOffsetY, z, dx, dy, dz, spec.raycastMaxDistance, CollisionFlag.WATER)
        spec.prevRaycastTime = g_time
    end
end
