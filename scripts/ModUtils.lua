---@class ModUtils
ModUtils = {}

function ModUtils.drawDebugNode(node, text, alignToGround, offsetY)
    offsetY = offsetY or 0
    local x, y, z = getWorldTranslation(node)
    local upX, upY, upZ = localDirectionToWorld(node, 0, 1, 0)
    local dirX, dirY, dirZ = localDirectionToWorld(node, 0, 0, 1)
    ModUtils.drawDebugGizmoAtWorldPos(x, y + offsetY, z, dirX, dirY, dirZ, upX, upY, upZ, text, alignToGround)
end

function ModUtils.drawDebugGizmoAtWorldPos(x, y, z, dirX, dirY, dirZ, upX, upY, upZ, text, alignToGround, color)
    local sideX, sideY, sideZ = MathUtil.crossProduct(upX, upY, upZ, dirX, dirY, dirZ)
    if alignToGround then
        y = getTerrainHeightAtWorldPos(g_terrainNode, x, 0, z) + 0.1
    end
    drawDebugLine(x, y, z, 1, 0, 0, x + sideX * 0.3, y + sideY * 0.3, z + sideZ * 0.3, 1, 0, 0, false)
    drawDebugLine(x, y, z, 0, 1, 0, x + upX * 0.3, y + upY * 0.3, z + upZ * 0.3, 0, 1, 0, false)
    drawDebugLine(x, y, z, 0, 0, 1, x + dirX * 0.3, y + dirY * 0.3, z + dirZ * 0.3, 0, 0, 1, false)
    if text ~= nil then
        Utils.renderTextAtWorldPosition(x, y, z, tostring(text), getCorrectTextSize(0.012), 0, color)
    end
end

---@param x number
---@param y number
---@return number x
---@return number y
function ModUtils.getHUDNormalizedValues(x, y)
    return ModUtils.getHUDNormalizedXValue(x), ModUtils.getHUDNormalizedYValue(y)
end

---@param number number
---@return number
function ModUtils.getHUDNormalizedXValue(number)
    local screenSizeValue = g_referenceScreenWidth
    local scalingValue = g_aspectScaleX
    local uiScale = g_gameSettings:getValue(GameSettings.SETTING.UI_SCALE)

    local value = number / screenSizeValue * scalingValue * uiScale

    return value
end

---@param number number
---@return number
function ModUtils.getHUDNormalizedYValue(number)
    local screenSizeValue = g_referenceScreenHeight
    local scalingValue = g_aspectScaleY
    local uiScale = g_gameSettings:getValue(GameSettings.SETTING.UI_SCALE)

    local value = number / screenSizeValue * scalingValue * uiScale

    return value
end

---@param object UmbilicalHoseWrench?
---@return boolean
function ModUtils.getIsUmbilicalHoseWrench(object)
    return object ~= nil and object.getIsUmbilicalHoseWrench ~= nil and object:getIsUmbilicalHoseWrench()
end

---@param vehicle Vehicle
---@return string?
---@nodiscard
function ModUtils.getConfiguredConnectorType(vehicle)
    if vehicle.configurations ~= nil then
        local configurationId = vehicle.configurations[HoseConnectorTypeConfigurationItem.XML_CONFIG_NAME]

        if configurationId ~= nil then
            ---@type HoseConnectorTypeConfigurationItem?
            local item = ConfigurationUtil.getConfigItemByConfigId(vehicle.configFileName, HoseConnectorTypeConfigurationItem.XML_CONFIG_NAME, configurationId)

            if item ~= nil then
                return item.connectorTypeId
            end
        end
    end
end

---@param vehicle Vehicle
---@return number?
---@nodiscard
function ModUtils.getConfiguredHoseDiameter(vehicle)
    if vehicle.configurations ~= nil then
        local configurationId = vehicle.configurations[HoseDiameterConfigurationItem.XML_CONFIG_NAME]

        if configurationId ~= nil then
            ---@type HoseDiameterConfigurationItem?
            local item = ConfigurationUtil.getConfigItemByConfigId(vehicle.configFileName, HoseDiameterConfigurationItem.XML_CONFIG_NAME, configurationId)

            if item ~= nil then
                return item.diameter
            end
        end
    end
end

---@param diameter? number
---@return number
---@nodiscard
function ModUtils.normalizeDiameter(diameter)
    ---@diagnostic disable-next-line: param-type-mismatch
    diameter = tonumber(diameter)
    if diameter == nil or diameter <= 0 then
        return PumpControl.DEFAULT_HOSE_DIAMETER
    end
    return diameter
end

---@param value? number
---@param defaultValue? number
function ModUtils.getHoseDiameterScale(value, defaultValue)
    return value ~= nil and (value / PumpControl.DEFAULT_HOSE_DIAMETER) or defaultValue
end

---@param diameterA? number
---@param diameterB? number
---@return boolean
---@nodiscard
function ModUtils.isDiametersCompatible(diameterA, diameterB)
    return math.abs(ModUtils.normalizeDiameter(diameterA) - ModUtils.normalizeDiameter(diameterB)) < 0.01
end

---@param diameter? number
---@return string
---@nodiscard
function ModUtils.formatInches(diameter)
    diameter = ModUtils.normalizeDiameter(diameter)
    if diameter == math.floor(diameter) then
        return string.format("%d\"", diameter)
    end
    return string.format("%.1f\"", diameter)
end

---@param node number
---@param scale number
function ModUtils.scaleConnectorNode(node, scale)
    if node ~= nil and entityExists(node) then
        setScale(node, scale, scale, scale)
    end
end

---@param sourceDiameter number
---@param targetDiameter number
---@return string
---@nodiscard
function ModUtils.formatIncompatibleHoseDiameters(sourceDiameter, targetDiameter)
    return string.format(g_i18n:getText('ui_formatIncompatibleDiameters'), sourceDiameter, targetDiameter)
end

function ModUtils.showMismatchWarning(hoseDiameter, targetDiameter)
    if g_currentMission ~= nil and g_currentMission.showBlinkingWarning ~= nil then
        g_currentMission:showBlinkingWarning(string.format('%s hose does not fit a %s fitting', ModUtils.formatInches(hoseDiameter), ModUtils.formatInches(targetDiameter)), 2000)
    end
end

---@param node number
---@param scale number
function ModUtils.setHoseShaderParameter(node, scale)
    if node ~= nil and entityExists(node) then
        if getHasShaderParameter(node, HoseBase.FLAT_SHAPE_SHADER_PARAMETER) then
            setShaderParameter(node, HoseBase.FLAT_SHAPE_SHADER_PARAMETER, 0.3, 1.52 * scale, 0, 1, false)
        end
    end
end

---@param length number
---@param diameter? number
---@param color? number[]
---@param connectorTypeId? string
---@param connection? Connection
---@return UmbilicalHoseOrchestrator?
function ModUtils.spawnUmbilicalHose(length, diameter, color, connectorTypeId, connection)
    length = length or 10
    diameter = diameter or 5
    connectorTypeId = connectorTypeId or PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR

    ---@type Player?
    local player

    if connection ~= nil then
        player = g_currentMission:getPlayerByConnection(connection)
    else
        player = g_localPlayer
    end

    if player == nil then
        return nil
    end

    local farmId = player:getFarmId() or AccessHandler.EVERYONE

    ---@type UmbilicalHoseOrchestrator
    local umbilicalHose = g_pumpsAndHoses:createUmbilicalHose()
    local maxLength = UmbilicalHose.MAX_LENGTH
    local requestedLength = length
    local controlPointDistance = umbilicalHose.hose.controlPointDistance
    local maxSegments = math.max(math.floor(maxLength / controlPointDistance), 1)
    local numSegments = math.clamp(math.floor(requestedLength / controlPointDistance + 0.5), 1, maxSegments)

    length = numSegments * controlPointDistance

    umbilicalHose:setOwnerFarmId(farmId, true)
    umbilicalHose:setCapacity(length)
    umbilicalHose:addLength(length)
    local x, y, z = player:getPosition()
    local dirX, dirZ = player:getCurrentFacingDirection()

    for i = 0, numSegments - 1 do
        local offset = i * controlPointDistance
        local px = x + dirX * offset
        local pz = z + dirZ * offset
        local py = umbilicalHose.hose:getTerrainLimitedYPosition(px, y, pz)
        umbilicalHose:addAtWorldPosition(px, py, pz, true)
    end
    umbilicalHose:finalize()
    umbilicalHose:register()

    umbilicalHose:setHoseDiameter(diameter)
    umbilicalHose:setHoseConnectorTypeId(connectorTypeId, true)

    if color ~= nil then
        umbilicalHose:setColor(color[1], color[2], color[3])
    end

    return umbilicalHose
end

---@param hose? UmbilicalHoseOrchestrator
---@return boolean
---@nodiscard
function ModUtils.getIsHoseSafeToDelete(hose)
    if hose ~= nil and not hose.isDeleted then
        local head = hose:getConnectorInfoByType(UmbilicalEndpointType.HEAD)
        local tail = hose:getConnectorInfoByType(UmbilicalEndpointType.TAIL)

        return head == nil and tail == nil
    end

    return false
end

---@param vehicleType table
---@param funcName string
---@param func function
function ModUtils.registerOverwrittenFunction(vehicleType, funcName, func)
    vehicleType.functions[funcName] = Utils.overwrittenFunction(vehicleType.functions[funcName], func)
end
