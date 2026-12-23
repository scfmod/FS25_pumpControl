---@class AttachableMotorized : Vehicle, Attachable, Motorized, TurnOnVehicle
AttachableMotorized = {}

function AttachableMotorized.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(Attachable, specializations)
end

function AttachableMotorized.registerOverwrittenFunctions(vehicleType)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getIsPowered', AttachableMotorized.getIsPowered)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, 'getCanToggleTurnedOn', AttachableMotorized.getCanToggleTurnedOn)
end

---@return boolean
---@return string? warningText
function AttachableMotorized:getIsPowered(superFunc)
    local motorState = self:getMotorState()
    if motorState ~= MotorState.STARTING and motorState ~= MotorState.ON then
        if self:getCanMotorRun() then
            return false, g_i18n:getText("warning_motorNotStarted")
        else
            return false, self:getMotorNotAllowedWarning()
        end
    end

    return true
end

---@return boolean
function AttachableMotorized:getCanToggleTurnedOn(superFunc)
    ---@diagnostic disable-next-line: undefined-field
    local spec = self.spec_turnOnVehicle

    if spec.isAlwaysTurnedOn then
        return false
    end

    if not self:getIsPowered() then
        return false
    else
        return true
    end
end
