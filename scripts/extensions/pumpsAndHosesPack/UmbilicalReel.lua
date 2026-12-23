UmbilicalReel.registerReelXMLPaths = Utils.appendedFunction(UmbilicalReel.registerReelXMLPaths,
    function (schema, baseName)
        schema:register(XMLValueType.FLOAT, baseName .. '.hose#diameter', 'Hose diameter in inches (initial hose / while empty)', PumpControl.DEFAULT_HOSE_DIAMETER)
        schema:register(XMLValueType.STRING, baseName .. '.hose#connectorTypeId', 'Hose connecto type id', PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)
    end
)

UmbilicalReel.initSpecialization = Utils.appendedFunction(UmbilicalReel.initSpecialization,
    function ()
        Vehicle.xmlSchemaSavegame:register(XMLValueType.FLOAT, 'vehicles.vehicle(?).pdlc_pumpsAndHosesPack.umbilicalReel.reels.reel(?).hose(?)#diameter', 'Hose diameter in inches', PumpControl.DEFAULT_HOSE_DIAMETER)
        Vehicle.xmlSchemaSavegame:register(XMLValueType.STRING, 'vehicles.vehicle(?).pdlc_pumpsAndHosesPack.umbilicalReel.reels.reel(?).hose(?)#connectorTypeId', 'Hose connector type ID', PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)
    end
)

---@param reel UmbilicalReelDrum
---@param sourceHose? UmbilicalHoseOrchestrator
---@param allocateCapacity? boolean
---@param windDirection? number
---@return UmbilicalReelHose?
---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReel:getReelHose(reel, sourceHose, allocateCapacity, windDirection)
    allocateCapacity = allocateCapacity or false

    if windDirection ~= UmbilicalReelDirection.WIND then
        return reel:arrogateHose()
    elseif sourceHose == nil then
        return
    end

    local hose = UmbilicalReel.getWindTargetHose(self, reel, sourceHose)

    if hose == nil then
        if not self.isServer then
            return reel:arrogateHose()
        end

        local r, g, b = sourceHose:getColor()
        hose = self:addReelHose(reel.id, 0, { r, g, b }, nil, allocateCapacity and sourceHose:getLength() or nil, sourceHose:getDamageAmount(), sourceHose:getHoseDiameter(), sourceHose:getHoseConnectorTypeId())
    end

    ---@cast hose UmbilicalReelHose

    if self.isServer and sourceHose.setDrumHose ~= nil then
        sourceHose:setDrumHose(self, reel.id, hose:getId())
    end

    reel:setColor(sourceHose:getColor())
    hose:setDamageAmount(sourceHose:getDamageAmount())

    return hose
end

---@param streamId number
---@param connection Connection
---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReel:onWriteStream(streamId, connection)
    if not connection:getIsServer() then
        local spec = self.spec_umbilicalReel
        streamWriteBool(streamId, self:isReelWinding())
        for _, reel in ipairs(spec.reels) do
            streamWriteBool(streamId, reel.isActive)
            local amountOfHoses = reel:getAmountOfHoses()
            streamWriteInt8(streamId, amountOfHoses)
            if 0 < amountOfHoses then
                for _, hose in ipairs(reel:getHoses()) do
                    streamWriteFloat32(streamId, hose.length)
                    streamWriteFloat32(streamId, hose.capacity)
                    streamWriteFloat32(streamId, hose.damage)
                    streamWriteFloat32(streamId, hose:getHoseDiameter())
                    streamWriteString(streamId, hose:getHoseConnectorTypeId())
                    local color = hose.color or {}
                    Color.writeStreamRGB(streamId, color[1] or HoseBase.COLOR_DEFAULT_RED,
                        color[2] or HoseBase.COLOR_DEFAULT_GREEN, color[3] or HoseBase.COLOR_DEFAULT_BLUE)
                end
            end
        end
    end
end

---@param streamId number
---@param connection Connection
---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReel:onReadStream(streamId, connection)
    if connection:getIsServer() then
        local spec = self.spec_umbilicalReel
        local reelDirection = streamReadBool(streamId) and UmbilicalReelDirection.WIND or UmbilicalReelDirection.UNWIND
        self:setReelDirection(reelDirection, true)
        for _, reel in ipairs(spec.reels) do
            reel:deleteHoses()
            local isActive = streamReadBool(streamId)
            local amountOfHoses = streamReadInt8(streamId)
            if 0 < amountOfHoses then
                for _ = 1, amountOfHoses do
                    local length = streamReadFloat32(streamId)
                    local capacity = streamReadFloat32(streamId)
                    local damage = streamReadFloat32(streamId)
                    local diameter = streamReadFloat32(streamId)
                    local connectorTypeId = streamReadString(streamId)
                    local r, g, b = Color.readStreamRGB(streamId)
                    local color = { r, g, b }
                    self:addReelHose(reel.id, length, color, true, capacity, damage, diameter, connectorTypeId)
                end
            end
            if isActive then
                self:setIsReelActive(reel.id, true, true, true)
            end
        end
    end
end

UmbilicalReel.onWriteUpdateStream = Utils.overwrittenFunction(UmbilicalReel.onWriteUpdateStream,
    ---@param self UmbilicalReel
    ---@param superFunc function
    ---@param streamId number
    ---@param connection Connection
    ---@param dirtyMask number
    function (self, superFunc, streamId, connection, dirtyMask)
        superFunc(self, streamId, connection, dirtyMask)

        if not connection:getIsServer() then
            local spec = self.spec_umbilicalReel
            local reel = self:getCurrentReel()
            local updateHoseDiameter = reel ~= nil and bit32.band(dirtyMask, spec.dirtyFlag) ~= 0

            if streamWriteBool(streamId, updateHoseDiameter) then
                streamWriteFloat32(streamId, reel:getHoseDiameter())
                streamWriteString(streamId, reel:getHoseConnectorTypeId())
            end
        end
    end
)

UmbilicalReel.onReadUpdateStream = Utils.overwrittenFunction(UmbilicalReel.onReadUpdateStream,
    ---@param self UmbilicalReel
    ---@param superFunc function
    ---@param streamId number
    ---@param timestamp number
    ---@param connection Connection
    function (self, superFunc, streamId, timestamp, connection)
        superFunc(self, streamId, timestamp, connection)

        if connection:getIsServer() then
            if streamReadBool(streamId) then
                local reel = self:getCurrentReel()
                local hoseDiameter = streamReadFloat32(streamId)
                local connectorTypeId = streamReadString(streamId)

                if reel ~= nil then
                    reel:setHoseDiameter(hoseDiameter)
                    reel:setHoseConnectorTypeId(connectorTypeId)
                end
            end
        end
    end
)

UmbilicalReel.finishUmbilicalHose = Utils.overwrittenFunction(UmbilicalReel.finishUmbilicalHose,
    ---@param self UmbilicalReel
    ---@param superFunc function
    ---@param reelId? number
    ---@param umbilicalHose? UmbilicalHoseOrchestrator
    function (self, superFunc, reelId, umbilicalHose)
        local spec = self.spec_umbilicalReel
        local reel = spec.reels[reelId]

        if reel ~= nil and umbilicalHose ~= nil then
            local source = spec.activeHose or reel:arrogateHose()

            if source ~= nil then
                umbilicalHose:setHoseDiameter(source:getHoseDiameter())
                umbilicalHose:setHoseConnectorTypeId(source:getHoseConnectorTypeId())
            else
                umbilicalHose:setHoseDiameter(reel:getHoseDiameter())
                umbilicalHose:setHoseConnectorTypeId(reel:getHoseConnectorTypeId())
            end
        end

        superFunc(self, reelId, umbilicalHose)
    end
)

UmbilicalReel.onAttachUmbilicalHose = Utils.overwrittenFunction(UmbilicalReel.onAttachUmbilicalHose,
    ---@param self UmbilicalReel
    ---@param superFunc function
    ---@param umbilicalHose? UmbilicalHoseOrchestrator
    ---@param type UmbilicalEndpointType
    ---@param connectorId? number
    ---@param isFromSavegame? boolean
    function (self, superFunc, umbilicalHose, type, connectorId, isFromSavegame)
        superFunc(self, umbilicalHose, type, connectorId, isFromSavegame)

        if self.isServer and connectorId ~= nil and umbilicalHose ~= nil then
            ---@type UmbilicalReelDrum?
            local reel = self:getReelByConnectorIndex(connectorId)

            if reel ~= nil then
                if reel:setHoseDiameter(umbilicalHose:getHoseDiameter()) then
                    self:raiseDirtyFlags(self.spec_umbilicalReel.dirtyFlag)
                end
            end
        end
    end
)

---@param reelId number
---@param length number
---@param color? number[]
---@param noEventSend? boolean
---@param capacity? number
---@param damage? number
---@param diameter? number
---@param connectorTypeId? string
---@return UmbilicalReelHose?
---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReel:addReelHose(reelId, length, color, noEventSend, capacity, damage, diameter, connectorTypeId)
    ---@type UmbilicalReelDrum?
    local reel = self.spec_umbilicalReel.reels[reelId]

    if reel ~= nil then
        diameter = diameter or reel:getHoseDiameter()
        connectorTypeId = connectorTypeId or reel:getHoseConnectorTypeId()

        UmbilicalReelLengthEvent.sendEvent(self, reelId, false, noEventSend, length, color, capacity, damage, diameter, connectorTypeId)

        ---@type UmbilicalReelHose
        local hose = reel:allocateHose(capacity or length, length, nil, diameter, connectorTypeId)

        hose:setDamageAmount(damage or 0)
        hose:setHoseDiameter(diameter)
        hose:setHoseConnectorTypeId(connectorTypeId)

        color = color or {}
        reel:setColor(color[1], color[2], color[3])
        reel:updateHosesDiameter()

        reel:updateStartHose()
        reel:updateEndHose()

        if self.isServer then
            hose.lengthSent = length
        end

        if self.setMassDirty ~= nil then
            self:setMassDirty()
        end

        return hose
    end
end
