---@param typeId string
function UmbilicalReelDrum:setHoseConnectorTypeId(typeId)
    self.hoseConnectorTypeId = typeId
end

---@return string
---@nodiscard
function UmbilicalReelDrum:getHoseConnectorTypeId()
    return self.hoseConnectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
end

---@return number
---@nodiscard
function UmbilicalReelDrum:getHoseDiameter()
    return self.hoseDiameter or PumpControl.DEFAULT_HOSE_DIAMETER
end

---@param diameter number
---@return boolean didChange
function UmbilicalReelDrum:setHoseDiameter(diameter)
    if self.hoseDiameter ~= diameter then
        self.hoseDiameter = diameter

        if not self.hasExplicitLayerThickness then
            self.hoseLayerThickness = UmbilicalReelHose.DEFAULT_LAYER_THICKNESS * ModUtils.getHoseDiameterScale(diameter)
        end

        self:updateHosesDiameter()

        return true
    end

    return false
end

function UmbilicalReelDrum:updateHosesDiameter()
    self:updateStartHoseDiameter()
    self:updateEndHoseDiameter()
    self:updateReelHosesDiameter()
end

function UmbilicalReelDrum:updateStartHoseDiameter()
    local hose = self.startHose

    if hose ~= nil then
        local scale = self:getHoseDiameterScale()

        hose.diameterScale = scale

        for _, segment in ipairs(hose.segments) do
            segment:setDiameterScale(scale)
        end

        ModUtils.scaleConnectorNode(hose.connectorNode, scale)
    end
end

function UmbilicalReelDrum:updateReelHosesDiameter()
    local scale = self:getHoseDiameterScale()

    for _, hose in ipairs(self.hoses) do
        for _, layer in ipairs(hose.layers) do
            ModUtils.setHoseShaderParameter(layer.node, scale)
        end
    end
end

function UmbilicalReelDrum:updateEndHoseDiameter()
    local hose = self.endHose

    if hose ~= nil then
        local scale = self:getHoseDiameterScale()

        hose:setDiameterScale(scale)
        ModUtils.scaleConnectorNode(hose.connectorNode, scale)

        if hose.endNode ~= nil and entityExists(hose.endNode) then
            setTranslation(hose.endNode, 0, 0, HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE * scale)
        end
    end
end

---@return number
---@nodiscard
function UmbilicalReelDrum:getHoseDiameterScale()
    return self:getHoseDiameter() / PumpControl.BASE_HOSE_DIAMETER
end

---@param diameter number
---@return boolean
---@nodiscard
function UmbilicalReelDrum:acceptsHoseDiameter(diameter)
    return self:isEmpty() or ModUtils.isDiametersCompatible(diameter, self:getHoseDiameter())
end

UmbilicalReelDrum.borrowShapeNode = Utils.overwrittenFunction(UmbilicalReelDrum.borrowShapeNode,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param key string
    function (self, superFunc, key)
        if key == PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR then
            return superFunc(self, self:getHoseConnectorTypeId())
        end
        return superFunc(self, key)
    end
)

UmbilicalReelDrum.loadFromXML = Utils.overwrittenFunction(UmbilicalReelDrum.loadFromXML,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param xmlFile XMLFile
    ---@param key string
    ---@param components table
    ---@param i3dMappings table
    ---@return boolean
    function (self, superFunc, xmlFile, key, components, i3dMappings)
        local connectorTypeId = xmlFile:getValue(key .. '.hose#connectorTypeId')
        local diameter = xmlFile:getValue(key .. '.hose#diameter')

        -- g_pumpControl:debug('UmbilicalReelDrum.loadFromXML()  connectorTypeId = "%*"', connectorTypeId)

        if connectorTypeId == nil then
            connectorTypeId = ModUtils.getConfiguredConnectorType(self.vehicle)
        end

        if diameter == nil then
            diameter = ModUtils.getConfiguredHoseDiameter(self.vehicle)
        end

        self.hoseConnectorTypeId = connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
        self.hoseDiameter = diameter or PumpControl.DEFAULT_HOSE_DIAMETER
        self.hasExplicitLayerThickness = xmlFile:hasProperty(key .. '.hose#layerThickness')

        if superFunc(self, xmlFile, key, components, i3dMappings) then
            if not self.hasExplicitLayerThickness then
                self.hoseLayerThickness = UmbilicalReelHose.DEFAULT_LAYER_THICKNESS * self:getHoseDiameterScale()
            end
            return true
        end

        return false
    end
)

UmbilicalReelDrum.createEndHose = Utils.overwrittenFunction(UmbilicalReelDrum.createEndHose,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param linkNode? number
    ---@return UmbilicalReelEndHose?
    function (self, superFunc, linkNode)
        local scale = self:getHoseDiameterScale()
        local saved = HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE

        HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE = HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE * scale
        local endHose = superFunc(self, linkNode)
        HoseBase.CONNECTOR_PIVOT_TO_MATING_FACE = saved

        self:updateEndHoseDiameter()

        return endHose
    end
)

UmbilicalReelDrum.createStartHose = Utils.overwrittenFunction(UmbilicalReelDrum.createStartHose,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param linkNode? number
    ---@return UmbilicalReelStartHose?
    function (self, superFunc, linkNode)
        ---@type UmbilicalReelStartHose?
        local startHose = superFunc(self, linkNode)
        self:updateStartHoseDiameter()

        if startHose ~= nil then
            startHose:setConnectorTypeId(self:getHoseConnectorTypeId())
        end

        return startHose
    end
)

UmbilicalReelDrum.allocateHose = Utils.overwrittenFunction(UmbilicalReelDrum.allocateHose,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param capacity? number
    ---@param length? number
    ---@param hoseId? number
    ---@param diameter? number
    ---@param connectorTypeId? string
    ---@return UmbilicalReelHose?
    function (self, superFunc, capacity, length, hoseId, diameter, connectorTypeId)
        if diameter == nil and self.pendingHoseDiameterQueue ~= nil and #self.pendingHoseDiameterQueue > 0 then
            diameter = table.remove(self.pendingHoseDiameterQueue, 1)
        end

        if connectorTypeId == nil and self.pendingConnectorTypeIdQueue ~= nil and #self.pendingConnectorTypeIdQueue > 0 then
            connectorTypeId = table.remove(self.pendingConnectorTypeIdQueue, 1)
        end

        diameter = diameter or self:getHoseDiameter()
        connectorTypeId = connectorTypeId or self:getHoseConnectorTypeId()

        if not self.hasExplicitLayerThickness then
            self.hoseLayerThickness = UmbilicalReelHose.DEFAULT_LAYER_THICKNESS * (diameter / PumpControl.BASE_HOSE_DIAMETER)
        end

        self:setHoseDiameter(diameter)
        -- self:setHoseConnectorTypeId(connectorTypeId)

        ---@type UmbilicalReelHose?
        local hose = superFunc(self, capacity, length, hoseId)

        if hose ~= nil then
            hose:setHoseDiameter(diameter)
            hose:setHoseConnectorTypeId(connectorTypeId)
            self:updateHosesDiameter()
        end

        return hose
    end
)

UmbilicalReelDrum.discardHose = Utils.overwrittenFunction(UmbilicalReelDrum.discardHose,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@return UmbilicalReelHose?
    function (self, superFunc)
        local removedReelHose = superFunc(self)
        self:updateHosesDiameter()
        return removedReelHose
    end
)

UmbilicalReelDrum.loadFromSavegameXMLFile = Utils.overwrittenFunction(UmbilicalReelDrum.loadFromSavegameXMLFile,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param xmlFile XMLFile
    ---@param key string
    ---@return unknown
    function (self, superFunc, xmlFile, key)
        self.pendingHoseDiameterQueue = {}
        self.pendingConnectorTypeIdQueue = {}

        local i = 0
        while true do
            local hoseKey = ("%s.hose(%d)"):format(key, i)
            if not xmlFile:hasProperty(hoseKey) then
                break
            end
            if xmlFile:getValue(hoseKey .. "#length", 0) > 0 then
                table.insert(self.pendingHoseDiameterQueue, xmlFile:getValue(hoseKey .. "#diameter", self.hoseDiameter))
                table.insert(self.pendingConnectorTypeIdQueue, xmlFile:getValue(hoseKey .. '#connectorTypeId', self.hoseConnectorTypeId))
            end
            i = i + 1
        end

        superFunc(self, xmlFile, key)

        self.pendingHoseDiameterQueue = nil
        self.pendingConnectorTypeIdQueue = nil
    end
)

UmbilicalReelDrum.saveToXMLFile = Utils.appendedFunction(UmbilicalReelDrum.saveToXMLFile,
    ---@param self UmbilicalReelDrum
    ---@param xmlFile XMLFile
    ---@param key string
    function (self, xmlFile, key)
        for i, hose in ipairs(self.hoses) do
            local hoseKey = string.format('%s.hose(%d)', key, i - 1)
            xmlFile:setValue(hoseKey .. '#diameter', hose:getHoseDiameter())
            xmlFile:setValue(hoseKey .. '#connectorTypeId', hose:getHoseConnectorTypeId())
        end
    end
)

UmbilicalReelDrum.updateStartHose = Utils.overwrittenFunction(UmbilicalReelDrum.updateStartHose,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    function (self, superFunc)
        superFunc(self)

        if self.vehicle.isClient and self.startHose ~= nil then
            local hose = self.hoses[1]

            if hose ~= nil then
                self.startHose:setConnectorTypeId(hose:getHoseConnectorTypeId())
                return
            elseif self.hasAttachedHose then
                local connectorHose = self.vehicle:getUmbilicalHose(self.connectorIndex)

                if connectorHose ~= nil then
                    self.startHose:setConnectorTypeId(connectorHose:getHoseConnectorTypeId())
                    return
                end
            end

            self.startHose:setConnectorTypeId(PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)
        end
    end
)
UmbilicalReelDrum.updateEndHose = Utils.overwrittenFunction(UmbilicalReelDrum.updateEndHose,
    ---@param self UmbilicalReelDrum
    ---@param superFunc function
    ---@param isActive? boolean
    function (self, superFunc, isActive)
        if isActive ~= nil then
            superFunc(self, isActive)
        end

        if self.vehicle.isClient and self.endHose ~= nil then
            local hose = self.hoses[#self.hoses]

            if hose ~= nil then
                self.endHose:setConnectorTypeId(hose:getHoseConnectorTypeId())
                return
            elseif self.hasAttachedHose then
                local connectorHose = self.vehicle:getUmbilicalHose(self.connectorIndex)

                if connectorHose ~= nil then
                    self.endHose:setConnectorTypeId(connectorHose:getHoseConnectorTypeId())
                    return
                end
            end

            self.endHose:setConnectorTypeId(PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)
        end
    end
)
