---@class RequestSetHoseDiameterEvent : Event
---@field hose UmbilicalHoseOrchestrator
---@field diameter number
RequestSetHoseDiameterEvent = {}

local RequestSetHoseDiameterEvent_mt = Class(RequestSetHoseDiameterEvent, Event)

InitEventClass(RequestSetHoseDiameterEvent, 'RequestSetHoseDiameterEvent')

---@return RequestSetHoseDiameterEvent
---@nodiscard
function RequestSetHoseDiameterEvent.emptyNew()
    local self = Event.new(RequestSetHoseDiameterEvent_mt)
    return self
end

---@param hose UmbilicalHoseOrchestrator
---@param diameter number
---@return RequestSetHoseDiameterEvent
---@nodiscard
function RequestSetHoseDiameterEvent.new(hose, diameter)
    local self = RequestSetHoseDiameterEvent.emptyNew()

    self.hose = hose
    self.diameter = diameter

    return self
end

function RequestSetHoseDiameterEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.hose)
    streamWriteFloat32(streamId, self.diameter)
end

function RequestSetHoseDiameterEvent:readStream(streamId, connection)
    self.hose = NetworkUtil.readNodeObject(streamId)
    self.diameter = streamReadFloat32(streamId)

    self:run(connection)
end

---@param connection Connection
function RequestSetHoseDiameterEvent:run(connection)
    if self.hose ~= nil and not self.hose.isDeleted then
        self.hose:setHoseDiameter(self.diameter)
    end
end

---@param hose UmbilicalHoseOrchestrator
---@param diameter number
function RequestSetHoseDiameterEvent.sendEvent(hose, diameter)
    if g_server == nil then
        local event = RequestSetHoseDiameterEvent.new(hose, diameter)
        g_client:getServerConnection():sendEvent(event)
    end
end
