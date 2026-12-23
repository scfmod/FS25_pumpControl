---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelLengthEvent.new(object, reelId, isDelete, length, color, capacity, damage, diameter, connectorTypeId)
    local self = UmbilicalReelLengthEvent.emptyNew()
    self.object = object
    self.reelId = reelId
    self.isDelete = isDelete
    self.length = length
    self.color = color
    self.capacity = capacity
    self.damage = damage
    self.diameter = diameter or PumpControl.DEFAULT_HOSE_DIAMETER
    self.connectorTypeId = connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR
    return self
end

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelLengthEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.object)

    streamWriteUIntN(streamId, self.reelId - 1, 2)
    streamWriteBool(streamId, self.isDelete)

    if not self.isDelete then
        local color = self.color or {}

        streamWriteFloat32(streamId, self.length)
        Color.writeStreamRGB(streamId, color[1] or 0.05, color[2] or 0.05, color[3] or 0.05)
        streamWriteFloat32(streamId, self.damage or 0)
        streamWriteFloat32(streamId, self.diameter)
        streamWriteString(streamId, self.connectorTypeId)

        if streamWriteBool(streamId, self.capacity ~= nil) then
            streamWriteFloat32(streamId, self.capacity)
        end
    end
end

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelLengthEvent:readStream(streamId, connection)
    self.object = NetworkUtil.readNodeObject(streamId)
    self.reelId = streamReadUIntN(streamId, 2) + 1
    self.isDelete = streamReadBool(streamId)

    if not self.isDelete then
        self.length = streamReadFloat32(streamId)
        local r, g, b = Color.readStreamRGB(streamId)
        self.color = { r, g, b }
        self.damage = streamReadFloat32(streamId)
        self.diameter = streamReadFloat32(streamId)
        self.connectorTypeId = streamReadString(streamId)

        if streamReadBool(streamId) then
            self.capacity = streamReadFloat32(streamId)
        end
    end

    self:run(connection)
end

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelLengthEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, false, connection, self.object)
    end

    if self.object == nil or not self.object:getIsSynchronized() then
        return
    end

    if self.isDelete then
        self.object:removeReelHose(self.reelId, true)
    else
        self.object:addReelHose(self.reelId, self.length, self.color, true, self.capacity, self.damage, self.diameter, self.connectorTypeId)
    end
end

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelLengthEvent.sendEvent(object, reelId, isDelete, noEventSend, length, color, capacity, damage, diameter, connectorTypeId)
    if not noEventSend then
        local event = UmbilicalReelLengthEvent.new(object, reelId, isDelete, length, color, capacity, damage, diameter, connectorTypeId)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, object, false, nil, true)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
