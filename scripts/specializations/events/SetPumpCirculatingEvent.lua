---@class SetPumpCirculatingEvent : Event
---@field vehicle Pump
---@field pumpIsCirculating boolean
SetPumpCirculatingEvent = {}

local SetPumpCirculatingEvent_mt = Class(SetPumpCirculatingEvent, Event)

InitEventClass(SetPumpCirculatingEvent, 'SetPumpCirculatingEvent')

---@return SetPumpCirculatingEvent
---@nodiscard
function SetPumpCirculatingEvent.emptyNew()
    local self = Event.new(SetPumpCirculatingEvent_mt)
    return self
end

---@param vehicle Pump
---@param pumpIsCirculating boolean
---@return SetPumpCirculatingEvent
---@nodiscard
function SetPumpCirculatingEvent.new(vehicle, pumpIsCirculating)
    local self = SetPumpCirculatingEvent.emptyNew()

    self.vehicle = vehicle
    self.pumpIsCirculating = pumpIsCirculating

    return self
end

---@param streamId number
---@param connection Connection
function SetPumpCirculatingEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.vehicle)
    streamWriteBool(streamId, self.pumpIsCirculating)
end

---@param streamId number
---@param connection Connection
function SetPumpCirculatingEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.pumpIsCirculating = streamReadBool(streamId)

    self:run(connection)
end

---@param connection Connection
function SetPumpCirculatingEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection, self.vehicle)
    end

    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() then
        self.vehicle:setIsPumpCirculating(self.pumpIsCirculating, true)
    end
end

---@param vehicle Pump
---@param pumpIsCirculating boolean
---@param noEventSend? boolean
function SetPumpCirculatingEvent.sendEvent(vehicle, pumpIsCirculating, noEventSend)
    if not noEventSend then
        local event = SetPumpCirculatingEvent.new(vehicle, pumpIsCirculating)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, vehicle)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
