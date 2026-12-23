---@class SetPumpFillTypeEvent : Event
---@field vehicle Pump
---@field fillTypeIndex number
SetPumpFillTypeEvent = {}

local SetPumpFillTypeEvent_mt = Class(SetPumpFillTypeEvent, Event)

InitEventClass(SetPumpFillTypeEvent, 'SetPumpFillTypeEvent')

---@return SetPumpFillTypeEvent
---@nodiscard
function SetPumpFillTypeEvent.emptyNew()
    local self = Event.new(SetPumpFillTypeEvent_mt)
    return self
end

---@param vehicle Pump
---@param fillTypeIndex number
---@return SetPumpFillTypeEvent
function SetPumpFillTypeEvent.new(vehicle, fillTypeIndex)
    local self = SetPumpFillTypeEvent.emptyNew()

    self.vehicle = vehicle
    self.fillTypeIndex = fillTypeIndex

    return self
end

function SetPumpFillTypeEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.vehicle)
    streamWriteUIntN(streamId, self.fillTypeIndex, FillTypeManager.SEND_NUM_BITS)
end

function SetPumpFillTypeEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.fillTypeIndex = streamReadUIntN(streamId, FillTypeManager.SEND_NUM_BITS)

    self:run(connection)
end

---@param connection Connection
function SetPumpFillTypeEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection, self.vehicle)
    end

    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() then
        self.vehicle:setPumpFillType(self.fillTypeIndex, true)
    end
end

---@param vehicle Pump
---@param fillTypeIndex number
---@param noEventSend? boolean
function SetPumpFillTypeEvent.sendEvent(vehicle, fillTypeIndex, noEventSend)
    if not noEventSend then
        local event = SetPumpFillTypeEvent.new(vehicle, fillTypeIndex)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, vehicle)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
