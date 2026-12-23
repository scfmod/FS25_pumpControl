---@class SetLinkedPlaceableEvent : Event
---@field vehicle Vehicle
---@field placeable? Placeable
SetLinkedPlaceableEvent = {}

local SetLinkedPlaceableEvent_mt = Class(SetLinkedPlaceableEvent, Event)

InitEventClass(SetLinkedPlaceableEvent, 'SetLinkedPlaceableEvent')

---@return SetLinkedPlaceableEvent
---@nodiscard
function SetLinkedPlaceableEvent.emptyNew()
    local self = Event.new(SetLinkedPlaceableEvent_mt)
    return self
end

---@param vehicle Vehicle
---@param placeable? Placeable
---@return SetLinkedPlaceableEvent
---@nodiscard
function SetLinkedPlaceableEvent.new(vehicle, placeable)
    local self = SetLinkedPlaceableEvent.emptyNew()

    self.vehicle = vehicle
    self.placeable = placeable

    return self
end

function SetLinkedPlaceableEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(self.vehicle)
    NetworkUtil.writeNodeObject(self.placeable)
end

function SetLinkedPlaceableEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.placeable = NetworkUtil.readNodeObject(streamId)

    self:run(connection)
end

---@param connection Connection
function SetLinkedPlaceableEvent:run(connection)
    if not connection:getIsServer() then
        g_server:broadcastEvent(self, nil, connection, self.vehicle)
    end

    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() and self.vehicle.setLinkedPlaceable ~= nil then
        self.vehicle:setLinkedPlaceable(self.placeable, true)
    end
end

---@param vehicle Vehicle
---@param placeable? Placeable
---@param noEventSend? boolean
function SetLinkedPlaceableEvent.sendEvent(vehicle, placeable, noEventSend)
    if not noEventSend then
        local event = SetLinkedPlaceableEvent.new(vehicle, placeable)

        if g_server ~= nil then
            g_server:broadcastEvent(event, nil, nil, vehicle)
        else
            g_client:getServerConnection():sendEvent(event)
        end
    end
end
