---@class SetPumpDirectionEvent : Event
---@field vehicle Pump
---@field direction PumpDirection
SetPumpDirectionEvent = {}

local SetPumpDirectionEvent_mt = Class(SetPumpDirectionEvent, Event)

InitEventClass(SetPumpDirectionEvent, 'SetPumpDirectionEvent')

---@return SetPumpDirectionEvent
---@nodiscard
function SetPumpDirectionEvent.emptyNew()
    local self = Event.new(SetPumpDirectionEvent_mt)
    return self
end

---@param vehicle Pump
---@param direction PumpDirection
---@return SetPumpDirectionEvent
---@nodiscard
function SetPumpDirectionEvent.new(vehicle, direction)
    local self = SetPumpDirectionEvent.emptyNew()

    self.vehicle = vehicle
    self.direction = direction

    return self
end

---@param streamId number
---@param connection Connection
function SetPumpDirectionEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.vehicle)
    streamWriteUIntN(streamId, self.direction, 2)
end

---@param streamId number
---@param connection Connection
function SetPumpDirectionEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.direction = streamReadUIntN(streamId, 2)

    self:run(connection)
end

---@param connection Connection
function SetPumpDirectionEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection, self.vehicle)
    end

    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() then
        self.vehicle:setPumpDirection(self.direction, true)
    end
end

---@param vehicle Pump
---@param direction PumpDirection
---@param noEventSend? boolean
function SetPumpDirectionEvent.sendEvent(vehicle, direction, noEventSend)
    if not noEventSend then
        local event = SetPumpDirectionEvent.new(vehicle, direction)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, vehicle)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
