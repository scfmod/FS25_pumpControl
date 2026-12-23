---@class RequestDeleteHoseEvent : Event
---@field hose UmbilicalHoseOrchestrator
RequestDeleteHoseEvent = {}

local RequestDeleteHoseEvent_mt = Class(RequestDeleteHoseEvent, Event)

InitEventClass(RequestDeleteHoseEvent, 'RequestDeleteHoseEvent')

---@return RequestDeleteHoseEvent
---@nodiscard
function RequestDeleteHoseEvent.emptyNew()
    local self = Event.new(RequestDeleteHoseEvent_mt)
    return self
end

---@param hose UmbilicalHoseOrchestrator
---@return RequestDeleteHoseEvent
---@nodiscard
function RequestDeleteHoseEvent.new(hose)
    local self = RequestDeleteHoseEvent.emptyNew()

    self.hose = hose

    return self
end

function RequestDeleteHoseEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.hose)
end

function RequestDeleteHoseEvent:readStream(streamId, connection)
    self.hose = NetworkUtil.readNodeObject(streamId)

    self:run(connection)
end

---@param connection Connection
function RequestDeleteHoseEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection)
    end

    if self.hose ~= nil and not self.hose.isDeleted then
        g_pumpsAndHoses:deleteUmbilicalHose(self.hose)
    end
end

---@param hose UmbilicalHoseOrchestrator
function RequestDeleteHoseEvent.sendEvent(hose)
    if not hose.isDeleted then
        local event = RequestDeleteHoseEvent.new(hose)
        if g_server ~= nil then
            g_server:broadcastEvent(event)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
