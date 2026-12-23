---@param self UmbilicalReelOverload
---@param from? UmbilicalReel
---@return boolean
---@nodiscard
local function canReceiveFrom(self, from)
    if from == nil then
        return true
    end

    local target = self:getInteractiveReel()
    local source = from:getInteractiveReel()

    if target == nil or source == nil or target.acceptsHoseDiameter == nil then
        return true
    end

    return target:acceptsHoseDiameter(source:getHoseDiameter())
end

UmbilicalReelOverload.canOverloadFrom = Utils.overwrittenFunction(UmbilicalReelOverload.canOverloadFrom,
    ---@param self UmbilicalReelOverload
    ---@param superFunc function
    ---@param from? UmbilicalReel
    ---@return boolean
    function (self, superFunc, from)
        if not canReceiveFrom(self, from) then
            return false
        end
        return superFunc(self, from)
    end
)

---@param from? UmbilicalReelOverload
---@param noEventSend? boolean
---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelOverload:overload(from, noEventSend)
    if from ~= nil then
        UmbilicalReelInstantOverloadEvent.sendEvent(self, from, noEventSend)

        local fromReel = from:getInteractiveReel()
        local toReel = self:getInteractiveReel()

        if fromReel == nil or toReel == nil then
            return
        end

        local targetHose = fromReel:arrogateHose()

        if targetHose ~= nil then
            local r, g, b = targetHose:getColor()

            self:addReelHose(toReel.id, targetHose:getLength(), { r, g, b }, true, nil, nil, targetHose:getHoseDiameter(), targetHose:getHoseConnectorTypeId())
            from:removeReelHose(fromReel.id, true)

            if self.isServer and (from:isRemovedWhenEmpty() and fromReel:isEmpty()) then
                from:delete()
            end
        end
    end
end

---@diagnostic disable-next-line: duplicate-set-field
function UmbilicalReelOverload:unloadReel()
    if not self.isServer then
        UmbilicalReelUnloadEvent.sendEvent(self)
        return
    end
    local reel = self:getInteractiveReel()
    if reel == nil or reel:isEmpty() then
        return
    end
    local spec = self.spec_umbilicalReelOverload
    local places = {}
    local usedPlaces = {}
    local getPlace = function (node, width, height)
        local place = {}
        place.startX, place.startY, place.startZ = localToWorld(node, width * 0.5, 0, height)
        place.rotX, place.rotY, place.rotZ = getWorldRotation(node)
        place.dirX, place.dirY, place.dirZ = localDirectionToWorld(node, 1, 0, 0)
        place.dirPerpX, place.dirPerpY, place.dirPerpZ = localDirectionToWorld(node, 0, 0, 1)
        place.maxWidth = math.huge
        place.maxLength = math.huge
        place.maxHeight = math.huge
        place.yOffset = 1
        place.width = width
        return place
    end
    table.insert(places, getPlace(spec.unloadNode or reel.linkNode, spec.unloadWidth, spec.unloadHeight))

    local umbilicalHoseFillType = g_fillTypeManager:getFillTypeByIndex(FillType.UMBILICAL_HOSE)
    local palletFilename = umbilicalHoseFillType.palletFilename

    if palletFilename ~= nil then
        local configurations = { [UmbilicalReel.CONFIG_NAME_REEL] = UmbilicalReelOverload.HOSE_PALLET_UMBILICAL_REEL_CONFIG }
        local unloadHoseToPallet = function (pallet)
            if pallet.addReelHose == nil then
                return false
            else
                local palletReel = pallet:getCurrentReel()
                local hose = reel:arrogateHose()
                if palletReel == nil or hose == nil then
                    return false
                end
                local r, g, b = hose:getColor()
                pallet:addReelHose(palletReel.id, hose:getLength(), { r, g, b }, nil, nil, nil, hose:getHoseDiameter(), hose:getHoseConnectorTypeId())
                self:removeReelHose(reel.id)
                return true
            end
        end
        local function unloadNextHoseToPallet()
            if reel:isEmpty() then
                return
            end
            local data = VehicleLoadingData.new()
            data:setFilename(palletFilename)
            data:setConfigurations(configurations)
            if not data:setLoadingPlace(places, usedPlaces, 0.5, true) then
                return
            else
                data:setPropertyState(VehiclePropertyState.OWNED)
                data:setOwnerFarmId(self:getOwnerFarmId())
                data:load(function (_, vehicles, vehicleLoadState)
                    if vehicleLoadState ~= VehicleLoadingState.OK then
                        return
                    else
                        for _, vehicle in ipairs(vehicles) do
                            if unloadHoseToPallet(vehicle) then
                                unloadNextHoseToPallet()
                                return
                            end
                        end
                    end
                end)
            end
        end
        unloadNextHoseToPallet()
    end
end
