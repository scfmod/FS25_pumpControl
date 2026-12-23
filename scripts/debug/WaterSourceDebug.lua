---@class WaterSourceDebug
---@field vehicle? LiquidSource
WaterSourceDebug = {}

local WaterSourceDebug_mt = Class(WaterSourceDebug)

function WaterSourceDebug.new()
    ---@type WaterSourceDebug
    local self = setmetatable({}, WaterSourceDebug_mt)

    addModEventListener(self)

    return self
end

function WaterSourceDebug:update(dt)
    if g_currentMission ~= nil and g_currentMission.vehicleSystem ~= nil then
        local vehicles = g_currentMission.vehicleSystem.vehicles

        for _, vehicle in ipairs(vehicles) do
            ---@cast vehicle LiquidSource
            if vehicle.spec_liquidSource ~= nil and not vehicle.isDeleted and not vehicle.isDeleting then
                self.vehicle = vehicle
                return
            end
        end

        self.vehicle = nil
    end
end

function WaterSourceDebug:draw(dt)
    local vehicle = self.vehicle
    local x, y = 0.6, 0.6

    local function text(str, ...)
        renderText(x, y, 0.014, string.format(str, ...))
        y = y - 0.015
    end

    if vehicle ~= nil then
        local spec = vehicle.spec_liquidSource

        text('raycastOffsetY: %*', spec.raycastOffsetY)
        text('raycastMaxDistance: %*', spec.raycastMaxDistance)
        text('waterplaneId: %*', spec.waterplaneId)
        text('prevRaycastTime: %*', spec.prevRaycastTime)
        ---@diagnostic disable-next-line: missing-parameter, param-type-mismatch
        text('fillLevel: %*', vehicle:getFillUnitFillLevel(1))
        ---@diagnostic disable-next-line: missing-parameter, param-type-mismatch
        text('fillTypeIndex: %*', vehicle:getFillUnitFillType(1))

        local r, g, b = 0.8, 0.5, 0.9
        local sx, sy, sz = getWorldTranslation(spec.raycastNode)
        sy = sy + spec.raycastOffsetY
        local tx, ty, tz = sx, sy - spec.raycastMaxDistance, sz

        drawDebugLine(sx, sy, sz, r, g, b, tx, ty, tz, r, g, b, false)
    else
        text('vehicle = nil')
    end
end

---@diagnostic disable-next-line: lowercase-global
g_waterSourceDebug = WaterSourceDebug.new()
