---@class SetVehicleWaterPlaneEvent : Event
---@field vehicle WaterFloat
---@field waterPlaneHeight number
---@field waterPlaneId? number
SetVehicleWaterPlaneEvent = {}

local SetVehicleWaterPlaneEvent_mt = Class(SetVehicleWaterPlaneEvent, Event)

InitEventClass(SetVehicleWaterPlaneEvent, 'SetVehicleWaterPlaneEvent')

---@return SetVehicleWaterPlaneEvent
---@nodiscard
function SetVehicleWaterPlaneEvent.emptyNew()
    local self = Event.new(SetVehicleWaterPlaneEvent_mt)
    return self
end

---@param vehicle WaterFloat
---@param waterPlaneHeight number
---@param waterPlaneId? number
---@return SetVehicleWaterPlaneEvent
---@nodiscard
function SetVehicleWaterPlaneEvent.new(vehicle, waterPlaneId, waterPlaneHeight)
    local self = SetVehicleWaterPlaneEvent.emptyNew()

    self.vehicle = vehicle
    self.waterPlaneId = waterPlaneId
    self.waterPlaneHeight = waterPlaneHeight

    return self
end

function SetVehicleWaterPlaneEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self)
    streamWriteFloat32(streamId, self.waterPlaneHeight)

    if streamWriteBool(streamId, self.waterPlaneId ~= nil) then
        streamWriteFloat32(streamId, self.waterPlaneId)
    end
end

function SetVehicleWaterPlaneEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    self.waterPlaneHeight = streamReadFloat32(streamId)

    if streamReadBool(streamId) then
        self.waterPlaneId = streamReadFloat32(streamId)
    else
        self.waterPlaneId = nil
    end

    self:run(connection)
end

---@param connection Connection
function SetVehicleWaterPlaneEvent:run(connection)
    -- if connection:getIsServer() then
    if self.vehicle ~= nil and self.vehicle:getIsSynchronized() then
        self.vehicle:setWaterHeight(self.waterPlaneHeight)
        self.vehicle:setWaterHeight(self.waterPlaneId)
    end
    -- end
end
