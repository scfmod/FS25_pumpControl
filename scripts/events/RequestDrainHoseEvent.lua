---@class RequestDrainHoseEvent : Event
---@field hose UmbilicalHoseOrchestrator
RequestDrainHoseEvent = {}

local RequestDrainHoseEvent_mt = Class(RequestDrainHoseEvent, Event)

InitEventClass(RequestDrainHoseEvent, 'RequestDrainHoseEvent')

---@return RequestDrainHoseEvent
---@nodiscard
function RequestDrainHoseEvent.emptyNew()
    local self = Event.new(RequestDrainHoseEvent_mt)
    return self
end

---@param hose UmbilicalHoseOrchestrator
function RequestDrainHoseEvent.new(hose)
    local self = RequestDrainHoseEvent.emptyNew()

    self.hose = hose

    return self
end

function RequestDrainHoseEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.hose)
end

function RequestDrainHoseEvent:readStream(streamId, connection)
    self.hose = NetworkUtil.readNodeObject(streamId)

    self:run(connection)
end

---@param connection Connection
function RequestDrainHoseEvent:run(connection)
    if not connection:getIsServer() and self.hose ~= nil then
        self.hose:drainHoseLiquid()
    end
end

---@param hose UmbilicalHoseOrchestrator
---@param noEventSend? boolean
function RequestDrainHoseEvent.sendEvent(hose, noEventSend)
    if not noEventSend and g_server == nil then
        local event = RequestDrainHoseEvent.new(hose)
        g_client:getServerConnection():sendEvent(event)
    end
end
