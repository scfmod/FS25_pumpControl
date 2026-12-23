source(g_modDirectory .. 'scripts/specializations/events/SetVehicleWaterPlaneEvent.lua')

---@class WaterFloat_spec
---@field waterPlaneId? number
---@field waterPlaneHeight number
---@field joint table
---@field jointIndex? number
---@field centerOfMass table
---@field rigidBodyType number
---@field pendingAsyncRaycast boolean
---@field raycastOffsetY number
---@field raycastMaxDistance number
---@field sharedLoadRequestId? number
---@field waterDepthNodes number[]

---@class WaterFloat : Vehicle
WaterFloat = {}
WaterFloat.SPEC_NAME = string.format('spec_%s.waterFloat', g_modName)
WaterFloat.SCHEMA_KEY = 'vehicle.waterFloat'

function WaterFloat.prerequisitesPresent(specializations)
    return true
end

function WaterFloat.initSpecialization()
    WaterFloat.registerXMLPaths(Vehicle.xmlSchema, WaterFloat.SCHEMA_KEY)
end

function WaterFloat.registerXMLPaths(schema, key)
    schema:setXMLSpecializationType('WaterFloat')

    schema:register(XMLValueType.FLOAT, key .. '.raycast#offsetY', '', 5)
    schema:register(XMLValueType.FLOAT, key .. '.raycast#maxDistance', '', 5)
    schema:register(XMLValueType.FLOAT, key .. '.joint#waterDepth', 'Defines how deep the rootNode is below the water plane', 0)
    schema:register(XMLValueType.VECTOR_TRANS, key .. '.joint#jointPosition', 'Defines the position of the joint')
    schema:register(XMLValueType.VECTOR_ROT, key .. '.joint#minRotLimit', 'Min. rot limit', '0 0 0')
    schema:register(XMLValueType.VECTOR_ROT, key .. '.joint#maxRotLimit', 'Max. rot limit', '0 0 0')
    schema:register(XMLValueType.VECTOR_TRANS, key .. '.joint#minTransLimit', 'Min. trans limit', '0 0 0')
    schema:register(XMLValueType.VECTOR_TRANS, key .. '.joint#maxTransLimit', 'Max. trans limit', '0 0.000001 0')
    schema:register(XMLValueType.VECTOR_3, key .. '.joint#rotLimitSpring', 'Rotation limit spring', '50 0 5')
    schema:register(XMLValueType.VECTOR_3, key .. '.joint#rotLimitDamping', 'Rotation limit damping', '10 0 1')
    schema:register(XMLValueType.VECTOR_3, key .. '.joint#transLimitSpring', 'Translation limit spring', '0 200 0')
    schema:register(XMLValueType.VECTOR_3, key .. '.joint#transLimitDamping', 'Translation limit damping', '0 50 0')
    schema:register(XMLValueType.VECTOR_3, key .. '.joint#rotationDrag', 'Rotation drag', '0 75 0')
    schema:register(XMLValueType.VECTOR_3, key .. '.joint#translationDrag', 'Translation drag', '5 0 5')
    schema:register(XMLValueType.NODE_INDEX, key .. '.waterDepthNodes.waterDepthNode(?)#node', 'Depth detection node to check if still in water')

    schema:setXMLSpecializationType()
end

function WaterFloat.registerFunctions(vehicleType)
    SpecializationUtil.registerFunction(vehicleType, 'updateWaterPlane', WaterFloat.updateWaterPlane)
    SpecializationUtil.registerFunction(vehicleType, 'onWaterPlaneRaycastCallback', WaterFloat.onWaterPlaneRaycastCallback)
    SpecializationUtil.registerFunction(vehicleType, 'setWaterPlaneId', WaterFloat.setWaterPlaneId)
    SpecializationUtil.registerFunction(vehicleType, 'setWaterHeight', WaterFloat.setWaterHeight)
    SpecializationUtil.registerFunction(vehicleType, 'getIsInWater', WaterFloat.getIsInWater)
end

function WaterFloat.registerOverwrittenFunctions(vehicleType)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'addToPhysics', WaterFloat.addToPhysics)
end

function WaterFloat.registerEventListeners(vehicleType)
    SpecializationUtil.registerEventListener(vehicleType, 'onLoad', WaterFloat)
    SpecializationUtil.registerEventListener(vehicleType, 'onDelete', WaterFloat)
    SpecializationUtil.registerEventListener(vehicleType, 'onReadStream', WaterFloat)
    SpecializationUtil.registerEventListener(vehicleType, 'onWriteStream', WaterFloat)
    SpecializationUtil.registerEventListener(vehicleType, 'onUpdate', WaterFloat)
    SpecializationUtil.registerEventListener(vehicleType, 'onUpdateTick', WaterFloat)
end

function WaterFloat:onLoad()
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    ---@type XMLFile
    local xmlFile = self.xmlFile

    self.thresholdTailwaterDepthWarning = math.huge

    local key = WaterFloat.SCHEMA_KEY

    spec.raycastOffsetY = xmlFile:getValue(key .. '.raycast#offsetY', 5)
    spec.raycastMaxDistance = xmlFile:getValue(key .. '.raycast#maxDistance', 5)
    spec.pendingAsyncRaycast = false
    spec.waterPlaneHeight = 0
    spec.waterPlaneId = 0
    spec.waterDepthNodes = {}

    for _, nodeKey in xmlFile:iterator(key .. '.waterDepthNodes.waterDepthNode') do
        local node = xmlFile:getValue(nodeKey .. '#node', nil, self.components, self.i3dMappings)

        if node ~= nil then
            table.insert(spec.waterDepthNodes, node)
        end
    end

    spec.joint = WaterFloat.loadJointFromXMLFile(xmlFile, key .. '.joint')
    spec.rigidBodyType = RigidBodyType.KINEMATIC
    spec.dirtyFlag = self:getNextDirtyFlag()

    if not self.isServer then
        SpecializationUtil.removeEventListener(self, 'onUpdateTick', WaterFloat)
    end
end

function WaterFloat:onDelete()
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    self:setWaterPlaneId(nil)

    if spec.sharedLoadRequestId ~= nil then
        g_i3DManager:releaseSharedI3DFile(spec.sharedLoadRequestId)
        spec.sharedLoadRequestId = nil
    end
end

---@param xmlFile XMLFile
---@param key string
---@return table
function WaterFloat.loadJointFromXMLFile(xmlFile, key)
    local joint = {}

    joint.waterDepth = xmlFile:getValue(key .. '#waterDepth', 0)
    joint.jointPosition = xmlFile:getValue(key .. '#jointPosition', '0 0 0', true)
    joint.minRotLimit = xmlFile:getValue(key .. '#minRotLimit', '0 0 0', true)
    joint.maxRotLimit = xmlFile:getValue(key .. '#maxRotLimit', '0 0 0', true)
    joint.minTransLimit = xmlFile:getValue(key .. '#minTransLimit', '0 0 0', true)
    joint.maxTransLimit = xmlFile:getValue(key .. '#maxTransLimit', '0 0.000001 0', true)
    joint.rotLimitSpring = xmlFile:getValue(key .. '#rotLimitSpring', '50 0 5', true)
    joint.rotLimitDamping = xmlFile:getValue(key .. '#rotLimitDamping', '10 0 1', true)
    joint.transLimitSpring = xmlFile:getValue(key .. '#transLimitSpring', '0 200 0', true)
    joint.transLimitDamping = xmlFile:getValue(key .. '#transLimitDamping', '0 50 0', true)
    joint.rotationDrag = xmlFile:getValue(key .. '#rotationDrag', '0 75 0', true)
    joint.translationDrag = xmlFile:getValue(key .. '#translationDrag', '5 0 5', true)

    return joint
end

function WaterFloat:updateWaterPlane()
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    if not spec.pendingAsyncRaycast then
        if spec.rigidBodyType == RigidBodyType.KINEMATIC then
            spec.rigidBodyType = RigidBodyType.DYNAMIC
            for _, component in ipairs(self.components) do
                component.isDynamic = spec.rigidBodyType == RigidBodyType.DYNAMIC
                component.isKinematic = spec.rigidBodyType == RigidBodyType.KINEMATIC
                setRigidBodyType(component.node, spec.rigidBodyType)
            end
        end
        local x, y, z = getWorldTranslation(self.rootNode)
        spec.pendingAsyncRaycast = true
        raycastClosestAsync(x, y + spec.raycastOffsetY, z, 0, -1, 0, spec.raycastMaxDistance, 'onWaterPlaneRaycastCallback', self, CollisionFlag.WATER)
    end
end

function WaterFloat:onWaterPlaneRaycastCallback(nodeId, x, y, z, distance, nx, ny, nz, subShapeIndex, shapeId, isLast)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    spec.pendingAsyncRaycast = false

    if self.isDeleted or (self.isDeleting or not self.isAddedToPhysics) then
        return true
    elseif distance > spec.raycastMaxDistance then
        self:setWaterHeight(0)
        self:setWaterPlaneId(nil)
        return true
    end

    local heightChangeThreshold = 0.1
    local prevHeight = spec.waterPlaneHeight

    self:setWaterHeight(y)

    if self:getIsInWater() then
        if nodeId == 0 then
            if isLast then
                self:setWaterPlaneId(nil)
                return
            end
        elseif nodeId == spec.waterPlaneId then
            if math.abs(prevHeight - y) > heightChangeThreshold then
                self:setWaterPlaneId(nil)
                self:setWaterPlaneId(nodeId)
            end
            return true
        else
            if spec.waterPlaneId ~= nil then
                self:setWaterPlaneId(nil)
            end
            self:setWaterPlaneId(nodeId)
            return true
        end
    else
        self:setWaterPlaneId(nil)
        return true
    end
end

---@param nodeId? number
function WaterFloat:setWaterPlaneId(nodeId)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    spec.waterPlaneId = nodeId

    if self.isServer then
        if spec.waterPlaneId == nil then
            if spec.jointIndex ~= nil then
                removeJoint(spec.jointIndex)
                spec.jointIndex = nil
            end
            return
        end

        local constr = JointConstructor.new()


        constr:setActors(0, self.rootNode)

        local wx, _, wz = localToWorld(self.rootNode, spec.joint.jointPosition[1], spec.joint.jointPosition[2], spec.joint.jointPosition[3])
        local rotationDrag = spec.joint.rotationDrag
        local translationDrag = spec.joint.translationDrag

        constr:setJointLocalPositions(wx, spec.waterPlaneHeight - spec.joint.waterDepth + spec.joint.jointPosition[2], wz, spec.joint.jointPosition[1], spec.joint.jointPosition[2], spec.joint.jointPosition[3])
        constr:setJointLocalRotations(0, 0, 0, 0, 0, 0)
        constr:setRotateOrder(JointRotateOrder.ROTATE_ORDER_ZXY)
        constr:setAlignAToProjectedZXFromB(true)

        for i = 1, 3 do
            constr:setRotationLimit(i - 1, spec.joint.minRotLimit[i], spec.joint.maxRotLimit[i])
            constr:setTranslationLimit(i - 1, true, spec.joint.minTransLimit[i], spec.joint.maxTransLimit[i])
        end

        constr:setRotationLimitSpring(spec.joint.rotLimitSpring[1], spec.joint.rotLimitDamping[1], spec.joint.rotLimitSpring[2], spec.joint.rotLimitDamping[2], spec.joint.rotLimitSpring[3], spec.joint.rotLimitDamping[3])
        constr:setTranslationLimitSpring(spec.joint.transLimitSpring[1], spec.joint.transLimitDamping[1], spec.joint.transLimitSpring[2], spec.joint.transLimitDamping[2], spec.joint.transLimitSpring[3], spec.joint.transLimitDamping[3])
        constr:setRotationDrag(rotationDrag[1] ~= 0, rotationDrag[2] ~= 0, rotationDrag[3] ~= 0, rotationDrag[1], rotationDrag[2], rotationDrag[3])
        constr:setTranslationDrag(translationDrag[1] ~= 0, translationDrag[2] ~= 0, translationDrag[3] ~= 0, translationDrag[1], translationDrag[2], translationDrag[3])

        spec.jointIndex = constr:finalize()
    end
end

---@param waterPlaneHeight number
function WaterFloat:setWaterHeight(waterPlaneHeight)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    waterPlaneHeight = waterPlaneHeight or 0

    if math.abs(spec.waterPlaneHeight - waterPlaneHeight) > 0.1 then
        spec.waterPlaneHeight = waterPlaneHeight

        if g_server ~= nil then
            g_server:broadcastEvent(SetVehicleWaterPlaneEvent.new(self, spec.waterPlaneId, spec.waterPlaneHeight), nil, nil, self)
        end
    end
end

---@return boolean
---@nodiscard
function WaterFloat:getIsInWater()
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    if spec.waterPlaneHeight == 0 then
        return false
    end

    for _, node in ipairs(spec.waterDepthNodes) do
        local x, _, z = getWorldTranslation(node)
        local terrainHeight = getTerrainHeightAtWorldPos(g_terrainNode, x, 0, z)
        if spec.waterPlaneHeight - terrainHeight < 0 then
            return false
        end
    end

    return true
end

---@param dt number
function WaterFloat:onUpdate(dt)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    if self.isServer then
        if spec.waterPlaneId ~= nil and not self:getIsInWater() then
            self:setWaterPlaneId(nil)
        end
    end
end

function WaterFloat:addToPhysics(superFunc)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    if self.isServer then
        for _, component in ipairs(self.components) do
            component.isDynamic = spec.rigidBodyType == RigidBodyType.DYNAMIC
            component.isKinematic = spec.rigidBodyType == RigidBodyType.KINEMATIC
            setRigidBodyType(component.node, spec.rigidBodyType)
        end
    end

    if not superFunc(self) then
        return false
    end

    if self.isServer then
        setSleepingThresholds(self.rootNode, 0.3, 0.35)
    end

    return true
end

---@param dt number
function WaterFloat:onUpdateTick(dt)
    self:updateWaterPlane()
end

function WaterFloat:onWriteStream(streamId, connection)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    streamWriteFloat32(streamId, spec.waterPlaneHeight)
end

function WaterFloat:onReadStream(streamId, connection)
    ---@type WaterFloat_spec
    local spec = self[WaterFloat.SPEC_NAME]

    spec.waterPlaneHeight = streamReadFloat32(streamId)
end
