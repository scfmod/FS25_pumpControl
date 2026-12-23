---@class RequestSpawnHoseEvent : Event
---@field length number
---@field diameter number
---@field color number[]
---@field connectorTypeId string
RequestSpawnHoseEvent = {}

local RequestSpawnHoseEvent_mt = Class(RequestSpawnHoseEvent, Event)

InitEventClass(RequestSpawnHoseEvent, 'RequestSpawnHoseEvent')

---@return RequestSpawnHoseEvent
---@nodiscard
function RequestSpawnHoseEvent.emptyNew()
    local self = Event.new(RequestSpawnHoseEvent_mt)
    return self
end

---@param length number
---@param diameter? number
---@param color? number[]
---@param connectorTypeId? string
---@return RequestSpawnHoseEvent
---@nodiscard
function RequestSpawnHoseEvent.new(length, diameter, color, connectorTypeId)
    local self = RequestSpawnHoseEvent.emptyNew()

    self.length = length
    self.diameter = diameter or PumpControl.DEFAULT_HOSE_DIAMETER
    self.color = color or {}
    self.connectorTypeId = connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR

    return self
end

function RequestSpawnHoseEvent:writeStream(streamId, connection)
    streamWriteFloat32(streamId, self.length)
    streamWriteFloat32(streamId, self.diameter)
    streamWriteString(streamId, self.connectorTypeId)
    local color = self.color
    Color.writeStreamRGB(streamId, color[1] or 0.025, color[2] or 0.025, color[3] or 0.025)
end

function RequestSpawnHoseEvent:readStream(streamId, connection)
    self.length = streamReadFloat32(streamId)
    self.diameter = streamReadFloat32(streamId)
    self.connectorTypeId = streamReadString(streamId)
    self.color = table.pack(Color.readStreamRGB(streamId))

    self:run(connection)
end

---@param connection Connection
function RequestSpawnHoseEvent:run(connection)
    if not connection:getIsServer() then
        ModUtils.spawnUmbilicalHose(self.length, self.diameter, self.color, self.connectorTypeId, connection)
    end
end

---@param length number
---@param diameter? number
---@param color? number[]
function RequestSpawnHoseEvent.sendEvent(length, diameter, color, connectorTypeId)
    if g_server == nil then
        local event = RequestSpawnHoseEvent.new(length, diameter, color, connectorTypeId)
        g_client:getServerConnection():sendEvent(event)
    end
end
