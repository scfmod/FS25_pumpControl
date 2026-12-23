---@class UmbilicalHoseWrenchDebug_spec
---@field raycastMaxDistance number
---@field racyastCollisionMask number

---@class UmbilicalHoseWrenchDebug : HandTool, UmbilicalHoseWrench
---@field spec_umbilicalHoseWrench UmbilicalHoseWrench_spec
---@field spec_hoseWrenchDebug UmbilicalHoseWrenchDebug_spec
---@field spec_hoseWrenchExtension UmbilicalHoseWrenchExtension_spec
UmbilicalHoseWrenchDebug = {}

UmbilicalHoseWrenchDebug.SPEC_NAME = string.format('spec_%s.umbilicalHoseWrenchDebug', g_modName)

function UmbilicalHoseWrenchDebug.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(UmbilicalHoseWrench, specializations)
end

function UmbilicalHoseWrenchDebug.registerEventListeners(handToolType)
    SpecializationUtil.registerEventListener(handToolType, 'onLoad', UmbilicalHoseWrenchDebug)
    SpecializationUtil.registerEventListener(handToolType, 'onUpdate', UmbilicalHoseWrenchDebug)
    SpecializationUtil.registerEventListener(handToolType, 'onHeldEnd', UmbilicalHoseWrenchDebug)
end

function UmbilicalHoseWrenchDebug:onLoad()
    self.spec_hoseWrenchDebug = self[UmbilicalHoseWrenchDebug.SPEC_NAME]
    local spec = self.spec_hoseWrenchDebug

    spec.raycastMaxDistance = 5
    spec.racyastCollisionMask = CollisionFlag.VEHICLE

    if g_dedicatedServer ~= nil then
        SpecializationUtil.removeEventListener(self, 'onUpdate', UmbilicalHoseWrenchDebug)
    end
end

function UmbilicalHoseWrenchDebug:onHeldEnd()
    self.spec_hoseWrenchExtension.pump = nil
end

function UmbilicalHoseWrenchDebug:onUpdate()
    local spec = self.spec_hoseWrenchDebug

    if self:getIsActiveForInput(true) and g_localPlayer ~= nil then
        local x, y, z, dx, dy, dz = g_localPlayer.targeter:getLastLookRay()

        local hitObjectId = RaycastUtil.raycastClosest(x, y, z, dx, dy, dz, spec.raycastMaxDistance, spec.racyastCollisionMask)

        ---@type Pump?
        local object = g_currentMission.nodeToObject[hitObjectId]

        if object ~= nil and object[Pump.SPEC_NAME] ~= nil then
            self.spec_hoseWrenchExtension.pump = object
        else
            self.spec_hoseWrenchExtension.pump = nil
        end
    end
end

g_pumpControl:registerTypeInjection('handTool', 'pdlc_pumpsAndHosesPack.hoseWrench', 'umbilicalHoseWrenchDebug')
