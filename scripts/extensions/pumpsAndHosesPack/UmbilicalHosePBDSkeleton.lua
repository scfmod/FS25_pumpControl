-- UmbilicalHosePBDSkeleton.STRETCH_TOLERANCE = 0.05

-- UmbilicalHosePBDSkeleton.ENDPOINT_STRETCH_SLACK_SEGMENTS = 1 -- original
-- UmbilicalHosePBDSkeleton.ENDPOINT_STRETCH_SLACK_SEGMENTS = 0.25 -- tested, but seems to be a bit bugged out on some occations

-- UmbilicalHosePBDSkeleton.DISTANCE_STIFFNESS = 0.45
UmbilicalHosePBDSkeleton.DISTANCE_STIFFNESS = 0.3

-- UmbilicalHosePBDSkeleton.TAUT_DISTANCE_STIFFNESS = 1
UmbilicalHosePBDSkeleton.TAUT_DISTANCE_STIFFNESS = 0.75

-- UmbilicalHosePBDSkeleton.COMPRESSION_STIFFNESS = 0.12
-- UmbilicalHosePBDSkeleton.DAMPING = 0.8
-- UmbilicalHosePBDSkeleton.HOSE_EMPTY_KG_PER_METER = 1.96
-- UmbilicalHosePBDSkeleton.HOSE_FULL_KG_PER_METER = 22
-- UmbilicalHosePBDSkeleton.GROUND_FRICTION_COEFFICIENT = 0.6

-- UmbilicalHosePBDSkeleton.WRENCH_PULL_FORCE = 400
UmbilicalHosePBDSkeleton.WRENCH_PULL_FORCE = 2400

-- UmbilicalHosePBDSkeleton.GROUND_COLLISION_MASK = bit32.bor(CollisionFlag.TERRAIN, CollisionFlag.ROAD, CollisionFlag.STATIC_OBJECT, CollisionFlag.BUILDING)
UmbilicalHosePBDSkeleton.GROUND_COLLISION_MASK = bit32.bor(CollisionFlag.TERRAIN, CollisionFlag.TERRAIN_DELTA, CollisionFlag.TERRAIN_DISPLACEMENT, CollisionFlag.ROAD, CollisionFlag.STATIC_OBJECT, CollisionFlag.BUILDING)

---@class UmbilicalHosePBDSkeletonExtension
---@field useCustomCollisionMask boolean
UmbilicalHosePBDSkeletonExtension = {}

local UmbilicalHosePBDSkeletonExtension_mt = Class(UmbilicalHosePBDSkeletonExtension)

function UmbilicalHosePBDSkeletonExtension.new()
    local self = setmetatable({}, UmbilicalHosePBDSkeletonExtension_mt)

    self.useCustomCollisionMask = true

    addConsoleCommand('pcToggleGroundCollision', '', 'consoleToggleGroundCollision', self)

    return self
end

function UmbilicalHosePBDSkeletonExtension:consoleToggleGroundCollision()
    if self.useCustomCollisionMask then
        UmbilicalHosePBDSkeleton.GROUND_COLLISION_MASK = bit32.bor(CollisionFlag.TERRAIN, CollisionFlag.ROAD, CollisionFlag.STATIC_OBJECT, CollisionFlag.BUILDING)
        self.useCustomCollisionMask = false
        return 'Reverted to original collision mask'
    else
        UmbilicalHosePBDSkeleton.GROUND_COLLISION_MASK = bit32.bor(CollisionFlag.TERRAIN, CollisionFlag.TERRAIN_DELTA, CollisionFlag.TERRAIN_DISPLACEMENT, CollisionFlag.ROAD, CollisionFlag.STATIC_OBJECT, CollisionFlag.BUILDING)
        self.useCustomCollisionMask = true
        return 'Using custom collision mask'
    end
end

local extension = UmbilicalHosePBDSkeletonExtension.new()
