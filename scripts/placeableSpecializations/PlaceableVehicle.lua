---@class PlaceableVehicleCustom_spec
---@field vehiclePlaced boolean
---@field vehicleAddedToPhysics boolean
---@field vehicle? Vehicle
---@field savegameData? table
---@field vehicleUpdateTimer number
---@field disableUpdateTimer boolean
---@field targetVehicleUpdateTime number
---@field linkNode number

---@class PlaceableVehicleCustom : Placeable
---@field spec_placeableVehicleCustom PlaceableVehicleCustom_spec
PlaceableVehicleCustom = {}
PlaceableVehicleCustom.VEHICLE_UPDATE_TIME = 5000

PlaceableVehicleCustom.SPEC_NAME = string.format('spec_%s.placeableVehicle', g_modName)

function PlaceableVehicleCustom.prerequisitesPresent(specializations)
    return true
end

function PlaceableVehicleCustom.registerFunctions(placeableType)
    SpecializationUtil.registerFunction(placeableType, 'onLoadVehicleFinished', PlaceableVehicleCustom.onLoadVehicleFinished)
    -- SpecializationUtil.registerFunction(placeableType, 'getTotalMass', PlaceableVehicleCustom.getTotalMass)
end

function PlaceableVehicleCustom.registerOverwrittenFunctions(placeableType)
end

function PlaceableVehicleCustom.registerEventListeners(placeableType)
    SpecializationUtil.registerEventListener(placeableType, 'onLoad', PlaceableVehicleCustom)
    SpecializationUtil.registerEventListener(placeableType, 'onDelete', PlaceableVehicleCustom)
end

---@param schema XMLSchema
---@param basePath string
function PlaceableVehicleCustom.registerXMLPaths(schema, basePath)
    schema:setXMLSpecializationType('PlaceableVehicleCustom')

    schema:register(XMLValueType.FILENAME, 'placeable.vehicle#xmlFilename', 'Path to vehicle xml file')
    schema:register(XMLValueType.NODE_INDEX, 'placeable.vehicle#linkNode', 'Link node')
    schema:register(XMLValueType.FLOAT, 'placeable.vehicle#updateTime', 'Call raiseActive() on vehicle each interval (server side)', 5000)
    schema:register(XMLValueType.BOOL, 'placeable.vehicle#disableUpdateTimer', 'Disable the vehicle update timer', false)

    schema:setXMLSpecializationType()
end

---@param savegame SavegameObject
function PlaceableVehicleCustom:onLoad(savegame)
    self.spec_placeableVehicleCustom = self[PlaceableVehicleCustom.SPEC_NAME]
    local spec = self.spec_placeableVehicleCustom

    spec.vehiclePlaced = false
    spec.vehicleAddedToPhysics = false
    spec.targetVehicleUpdateTime = 5000
    spec.disableUpdateTimer = false

    if self.isServer then
        spec.targetVehicleUpdateTime = self.xmlFile:getValue('placeable.vehicle#updateTime', spec.targetVehicleUpdateTime)
        spec.disableUpdateTimer = self.xmlFile:getValue('placeable.vehicle#disableUpdateTimer', spec.disableUpdateTimer)

        spec.linkNode = self.xmlFile:getValue('placeable.vehicle#linkNode', self.rootNode, self.components, self.i3dMappings)

        local vehicleData = {}
        vehicleData.filename = self.xmlFile:getValue('placeable.vehicle#xmlFilename', nil, self.baseDirectory)
        vehicleData.linkNode = spec.linkNode

        if vehicleData.filename ~= nil and vehicleData.linkNode ~= nil then
            local vehicleSavegameData = nil

            if savegame ~= nil then
                spec.savegameData = { key = savegame.key, xmlFile = XMLFile.load('PlaceableVehicleCustomSavegameXML', savegame.xmlFile.filename, savegame.xmlFile.schema) }
                local key = string.format('%s.%s', savegame.key, PlaceableVehicleCustom.SPEC_NAME)
                vehicleSavegameData = { xmlFile = savegame.xmlFile, key = key .. ".vehicle", resetVehicles = savegame.resetVehicles }
            end

            vehicleData.loadingTask = self:createLoadingTask(self)

            local data = VehicleLoadingData.new()
            data:setFilename(vehicleData.filename)
            data:setSpawnNode(vehicleData.linkNode)
            data:setIsSaved(false)

            if vehicleSavegameData ~= nil then
                data:setSavegameData(vehicleSavegameData)
            end

            if self.propertyState == PlaceablePropertyState.CONSTRUCTION_PREVIEW then
                data:setPropertyState(VehiclePropertyState.SHOP_CONFIG)
            else
                data:setPropertyState(VehiclePropertyState.OWNED)
            end

            data:setIsRegistered(false)
            data:load(self.onLoadVehicleFinished, self, vehicleData)
        end
    end
end

function PlaceableVehicleCustom:saveToXMLFile(xmlFile, key, usedModNames)
    local spec = self.spec_placeableVehicleCustom

    if spec.vehicle ~= nil then
        spec.vehicle:saveToXMLFile(xmlFile, key .. '.vehicle', usedModNames)
    end
end

---@param vehicles Vehicle[]
---@param vehicleLoadState any
---@param vehicleData any
function PlaceableVehicleCustom:onLoadVehicleFinished(vehicles, vehicleLoadState, vehicleData)
    -- g_pumpControl:debug('PlaceableVehicleCustom:onLoadVehicleFinished()')

    local spec = self.spec_placeableVehicleCustom

    if self:getIsBeingDeleted() then
        if vehicleLoadState == VehicleLoadingState.OK then
            for _, vehicle in ipairs(vehicles) do
                vehicle:delete()
            end
        end
    elseif vehicleLoadState == VehicleLoadingState.OK then
        for _, vehicle in ipairs(vehicles) do
            vehicle:removeFromPhysics()
            vehicle:setOwnerFarmId(self.ownerFarmId)

            ---@diagnostic disable-next-line: undefined-field
            if vehicle.setLinkedPlaceable ~= nil then
                ---@diagnostic disable-next-line: undefined-field
                vehicle:setLinkedPlaceable(self, true)
            end

            for _, component in ipairs(vehicle.components) do
                local x, y, z = getWorldTranslation(component.node)
                local rx, ry, rz = getWorldRotation(component.node)
                link(vehicleData.linkNode, component.node)
                setWorldTranslation(component.node, x, y, z)
                setWorldRotation(component.node, rx, ry, rz)
                g_currentMission:removeNodeObject(component.node)
            end
            spec.vehicle = vehicle
        end
    else
        Logging.error('Failed to load placeable vehicle "%s"', vehicleData.filename)
    end

    if vehicleData.loadingTask ~= nil then
        self:finishLoadingTask(vehicleData.loadingTask)
    end

    spec.vehicleAddedToPhysics = false
    if spec.savegameData ~= nil then
        spec.savegameData.xmlFile:delete()
        spec.savegameData = nil
    end
end

function PlaceableVehicleCustom:onDelete()
    local spec = self.spec_placeableVehicleCustom

    if spec ~= nil and spec.vehicle ~= nil then
        spec.vehicle:delete(true)
    end
end

function PlaceableVehicleCustom:onUpdateTick(dt)
    local spec = self.spec_placeableVehicleCustom
    if self.isServer then
        if not spec.vehiclePlaced or spec.vehicle == nil then
            return
        end
        if not spec.vehicleAddedToPhysics then
            spec.vehicle:addToPhysics()
            spec.vehicleAddedToPhysics = true
            spec.vehicle:register()
        end
        if not spec.disableUpdateTimer and 0 < spec.vehicleUpdateTimer then
            spec.vehicleUpdateTimer = spec.vehicleUpdateTimer - dt
            spec.vehicle:raiseActive()
        end
        self:raiseActive()
    end
end

function PlaceableVehicleCustom:onPostFinalizePlacement()
    local spec = self.spec_placeableVehicleCustom

    spec.vehiclePlaced = true
    spec.vehicleUpdateTimer = spec.targetVehicleUpdateTime

    if self.isServer then
        self:raiseActive()
    end
end
