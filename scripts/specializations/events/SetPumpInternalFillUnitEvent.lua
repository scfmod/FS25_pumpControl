---@class SetPumpInternalFillUnitEvent : Event
---@field vehicle Pump
---@field index number
---@field fillUnit number
SetPumpInternalFillUnitEvent = {}

local SetPumpInternalFillUnitEvent_mt = Class(SetPumpInternalFillUnitEvent, Event)

InitEventClass(SetPumpInternalFillUnitEvent, 'SetPumpInternalFillUnitEvent')

---@return SetPumpInternalFillUnitEvent
---@nodiscard
function SetPumpInternalFillUnitEvent.emptyNew()
    local self = Event.new(SetPumpInternalFillUnitEvent_mt)
    return self
end

---@param vehicle Pump
---@param index number
---@param fillUnit number
---@return SetPumpInternalFillUnitEvent
---@nodiscard
function SetPumpInternalFillUnitEvent.new(vehicle, index, fillUnit)
    local self = SetPumpInternalFillUnitEvent.emptyNew()

    self.vehicle = vehicle
    self.index = index
    self.fillUnit = fillUnit

    return self
end

---@param streamId number
---@param connection Connection
function SetPumpInternalFillUnitEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.vehicle)
    streamWriteUInt8(streamId, self.index)
    streamWriteUInt8(streamId, self.fillUnit)
end

---@param streamId number
---@param connection Connection
function SetPumpInternalFillUnitEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.index = streamReadUInt8(streamId)
    self.fillUnit = streamReadUInt8(streamId)

    self:run(connection)
end

---@param connection Connection
function SetPumpInternalFillUnitEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection, self.vehicle)
    end

    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() then
        self.vehicle:setPumpInternalFillUnit(self.index, self.fillUnit, true)
    end
end

---@param vehicle Pump
---@param index number
---@param fillUnit number
---@param noEventSend? boolean
function SetPumpInternalFillUnitEvent.sendEvent(vehicle, index, fillUnit, noEventSend)
    if not noEventSend then
        local event = SetPumpInternalFillUnitEvent.new(vehicle, index, fillUnit)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, vehicle)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
