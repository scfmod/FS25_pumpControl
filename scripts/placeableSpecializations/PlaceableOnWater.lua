---@class PlaceableOnWater : Placeable
PlaceableOnWater = {}

function PlaceableOnWater.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(PlaceablePlacement, specializations)
end

function PlaceableOnWater.registerFunctions(placeableType)
    SpecializationUtil.registerFunction(placeableType, 'getIsPlacedOnWater', PlaceableOnWater.getIsPlacedOnWater)
end

function PlaceableOnWater.registerOverwrittenFunctions(placeableType)
    SpecializationUtil.registerOverwrittenFunction(placeableType, 'isValidOverlapNode', PlaceableOnWater.isValidOverlapNode)
    -- SpecializationUtil.registerOverwrittenFunction(placeableType, 'getCanBePlacedAt', PlaceableOnWater.getCanBePlacedAt)
    SpecializationUtil.registerOverwrittenFunction(placeableType, 'getCanBePlacedInWater', PlaceableOnWater.getCanBePlacedInWater)
    SpecializationUtil.registerOverwrittenFunction(placeableType, 'getIsAreaBlocked', PlaceableOnWater.getIsAreaBlocked)
    SpecializationUtil.registerOverwrittenFunction(placeableType, 'getPlacementOverlapMask', PlaceableOnWater.getPlacementOverlapMask)
    SpecializationUtil.registerOverwrittenFunction(placeableType, 'getHasOverlapWithDensityHeight', PlaceableOnWater.getHasOverlapWithDensityHeight)
    SpecializationUtil.registerOverwrittenFunction(placeableType, 'getIsOnOwnedFarmland', PlaceableOnWater.getIsOnOwnedFarmland)
end

---@return boolean
function PlaceableOnWater:getIsPlacedOnWater()
    return true
end

---@param superFunc function
---@param node number
---@return boolean
function PlaceableOnWater:isValidOverlapNode(superFunc, node)
    return bit32.btest(getCollisionFilterGroup(node), CollisionFlag.WATER)
end

-- ---@return boolean
-- function PlaceableOnWater:getCanBePlacedAt()
-- end

---@return boolean
function PlaceableOnWater:getCanBePlacedInWater()
    return true
end

---@return boolean
function PlaceableOnWater:getIsAreaBlocked()
    return false
end

---@return number
function PlaceableOnWater:getPlacementOverlapMask()
    return CollisionMask.ALL - CollisionFlag.WATER
end

---@return boolean
function PlaceableOnWater:getHasOverlapWithDensityHeight()
    return false
end

---@return boolean
function PlaceableOnWater:getIsOnOwnedFarmland()
    return true
end
