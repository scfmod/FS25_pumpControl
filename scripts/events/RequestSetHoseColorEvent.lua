---@class RequestSetHoseColorEvent : Event
---@field hose UmbilicalHoseOrchestrator
---@field color number[]
RequestSetHoseColorEvent = {}

local RequestSetHoseColorEvent_mt = Class(RequestSetHoseColorEvent, Event)

InitEventClass(RequestSetHoseColorEvent, 'RequestSetHoseColorEvent')

---@return RequestSetHoseColorEvent
---@nodiscard
function RequestSetHoseColorEvent.emptyNew()
    local self = Event.new(RequestSetHoseColorEvent_mt)
    return self
end

---@param hose UmbilicalHoseOrchestrator
---@param color number[]
function RequestSetHoseColorEvent.new(hose, color)
    local self = RequestSetHoseColorEvent.emptyNew()

    self.hose = hose
    self.color = color or {}

    return self
end

function RequestSetHoseColorEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.hose)
    local color = self.color
    Color.writeStreamRGB(streamId, color[1] or 0.025, color[2] or 0.025, color[3] or 0.025)
end

function RequestSetHoseColorEvent:readStream(streamId, connection)
    self.hose     = NetworkUtil.readNodeObject(streamId)
    local r, g, b = Color.readStreamRGB(streamId)
    self.color    = table.pack(r, g, b)

    self:run(connection)
end

---@param connection Connection
function RequestSetHoseColorEvent:run(connection)
    if not connection:getIsServer() and self.hose ~= nil then
        local color = self.color
        self.hose:setColor(color[1], color[2], color[3])
    end
end

---@param hose UmbilicalHoseOrchestrator
---@param color number[]
---@param noEventSend? boolean
function RequestSetHoseColorEvent.sendEvent(hose, color, noEventSend)
    if not noEventSend and g_server == nil then
        local event = RequestSetHoseColorEvent.new(hose, color)
        g_client:getServerConnection():sendEvent(event)
    end
end
