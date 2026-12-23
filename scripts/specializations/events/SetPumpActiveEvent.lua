---@class SetPumpActiveEvent : Event
---@field vehicle Pump
---@field active boolean
SetPumpActiveEvent = {}

local SetPumpActiveEvent_mt = Class(SetPumpActiveEvent, Event)

InitEventClass(SetPumpActiveEvent, 'SetPumpActiveEvent')

---@return SetPumpActiveEvent
---@nodiscard
function SetPumpActiveEvent.emptyNew()
    local self = Event.new(SetPumpActiveEvent_mt)
    return self
end

---@param vehicle Pump
---@param active boolean
---@return SetPumpActiveEvent
---@nodiscard
function SetPumpActiveEvent.new(vehicle, active)
    local self = SetPumpActiveEvent.emptyNew()

    self.vehicle = vehicle
    self.active = active

    return self
end

---@param streamId number
---@param connection Connection
function SetPumpActiveEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.vehicle)
    streamWriteBool(streamId, self.active)
end

---@param streamId number
---@param connection Connection
function SetPumpActiveEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.active = streamReadBool(streamId)

    self:run(connection)
end

---@param connection Connection
function SetPumpActiveEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection, self.vehicle)
    end

    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() then
        self.vehicle:setIsPumpActive(self.active, true)
    end
end

---@param vehicle Pump
---@param active boolean
---@param noEventSend? boolean
function SetPumpActiveEvent.sendEvent(vehicle, active, noEventSend)
    if not noEventSend then
        local event = SetPumpActiveEvent.new(vehicle, active)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, vehicle)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
