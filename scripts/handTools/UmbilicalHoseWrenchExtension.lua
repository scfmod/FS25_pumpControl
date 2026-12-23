---@class UmbilicalHoseQueryInfo
---@field hose? UmbilicalHoseOrchestrator
---@field node number
---@field type UmbilicalEndpointType
---@field distanceSq number

---@class UmbilicalHoseConnectorQueryInfo
---@field object? UmbilicalHoseConnector
---@field connectorId number
---@field node number
---@field hose UmbilicalHoseOrchestrator
---@field connectorType UmbilicalEndpointType
---@field distanceSq number

---@class UmbilicalHoseWrench_spec
---@field activateActionEventId? string
---@field umbilicalHose? UmbilicalHoseOrchestrator
---@field connectorType? UmbilicalEndpointType
---@field activatePressed boolean
---@field connectionNode number
---
---@field umbilicalHoseQueryInfo UmbilicalHoseQueryInfo
---@field umbilicalHoseBufferQuery table
---@field umbilicalHoseConnectorQueryInfo UmbilicalHoseConnectorQueryInfo
---@field umbilicalHoseConnectorBufferQuery table

----------------------------------

---@class UmbilicalWrenchQueryData
---@field action UmbilicalWrenchAction
---@field node? number
---@field name? string
---@field diameter? number
---@field isAllowed boolean

---@class UmbilicalHoseWrenchExtension_spec
---@field actionEvents table
---@field dropHoseActionEventId? string
---@field queryData UmbilicalWrenchQueryData
---@field pump? Pump

---@class UmbilicalHoseWrenchExtension : HandTool, UmbilicalHoseWrench
---@field spec_umbilicalHoseWrench UmbilicalHoseWrench_spec
---@field spec_hoseWrenchExtension UmbilicalHoseWrenchExtension_spec
UmbilicalHoseWrenchExtension = {}
UmbilicalHoseWrenchExtension.SPEC_NAME = string.format('spec_%s.umbilicalHoseWrenchExtension', g_modName)

UmbilicalHoseWrenchExtension.ACTION_CONTEXT_MENU = 'WRENCH_CONTEXT_MENU'
UmbilicalHoseWrenchExtension.ACTION_DROP_HOSE = 'WRENCH_DROP_HOSE'
UmbilicalHoseWrenchExtension.L10N_STRING = {
    CONTEXT_MENU = g_i18n:getText('action_wrenchContextMenu'),
    DROP_HOSE = g_i18n:getText('action_dropHose')
}

---@type table<UmbilicalWrenchAction, string>
UmbilicalHoseWrenchExtension.L10N_ACTION_STRING = {
    [UmbilicalWrenchAction.NONE] = 'NONE',

    [UmbilicalWrenchAction.HOSE_ATTACH_CONNECTOR] = g_i18n:getText('action_attachConnector'),
    [UmbilicalWrenchAction.HOSE_DETACH_CONNECTOR] = g_i18n:getText('action_detachConnector'),

    [UmbilicalWrenchAction.HOSE_ATTACH_HOSE] = g_i18n:getText('action_connectHoses'),
    [UmbilicalWrenchAction.HOSE_DETACH_HOSE] = g_i18n:getText('action_detachConnector'),

    [UmbilicalWrenchAction.HOSE_DISCONNECT_CONNECTOR] = 'HOSE_DISCONNECT_CONNECTOR',
    [UmbilicalWrenchAction.HOSE_DISCONNECT_HOSE] = 'HOSE_DISCONNECT_HOSE',

    [UmbilicalWrenchAction.HOSE_PICKUP] = g_i18n:getText('action_pickUpHose'),
    [UmbilicalWrenchAction.CONNECTOR_INFO] = g_i18n:getText('ui_connector'),
}

function UmbilicalHoseWrenchExtension.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(UmbilicalHoseWrench, specializations)
end

function UmbilicalHoseWrenchExtension.registerFunctions(handToolType)
    SpecializationUtil.registerFunction(handToolType, 'getWrenchQueryData', UmbilicalHoseWrenchExtension.getWrenchQueryData)
    SpecializationUtil.registerFunction(handToolType, 'updateWrenchQueryData', UmbilicalHoseWrenchExtension.updateWrenchQueryData)
end

function UmbilicalHoseWrenchExtension.registerEventListeners(handToolType)
    SpecializationUtil.registerEventListener(handToolType, 'onLoad', UmbilicalHoseWrenchExtension)
    SpecializationUtil.registerEventListener(handToolType, 'onUpdate', UmbilicalHoseWrenchExtension)
    SpecializationUtil.registerEventListener(handToolType, 'onDraw', UmbilicalHoseWrenchExtension)
    SpecializationUtil.registerEventListener(handToolType, 'onHeldEnd', UmbilicalHoseWrenchExtension)
    SpecializationUtil.registerEventListener(handToolType, 'onRegisterActionEvents', UmbilicalHoseWrenchExtension)
end

function UmbilicalHoseWrenchExtension.registerOverwrittenFunctions(handToolType)
    SpecializationUtil.registerOverwrittenFunction(handToolType, 'searchConnector', UmbilicalHoseWrenchExtension.searchConnector)
    SpecializationUtil.registerOverwrittenFunction(handToolType, 'handleInteraction', UmbilicalHoseWrenchExtension.handleInteraction)
    SpecializationUtil.registerOverwrittenFunction(handToolType, 'attachUmbilicalHose', UmbilicalHoseWrenchExtension.attachUmbilicalHose)
end

function UmbilicalHoseWrenchExtension:onLoad()
    self.spec_hoseWrenchExtension = self[UmbilicalHoseWrenchExtension.SPEC_NAME]
    local spec = self.spec_hoseWrenchExtension

    spec.queryData = {
        action = UmbilicalWrenchAction.NONE,
        diameter = PumpControl.DEFAULT_HOSE_DIAMETER,
        isAllowed = false
    }
end

---@return UmbilicalWrenchQueryData
---@nodiscard
function UmbilicalHoseWrenchExtension:getWrenchQueryData()
    return self.spec_hoseWrenchExtension.queryData
end

function UmbilicalHoseWrenchExtension:updateWrenchQueryData()
    local spec = self.spec_umbilicalHoseWrench
    local queryData = self:getWrenchQueryData()

    queryData.action = UmbilicalWrenchAction.NONE
    queryData.diameter = nil
    queryData.name = nil
    queryData.node = nil
    queryData.isAllowed = false

    local umbilicalHose = spec.umbilicalHose
    local hoseQuery = spec.umbilicalHoseQueryInfo
    local connectorQuery = spec.umbilicalHoseConnectorQueryInfo
    local connectorObject = connectorQuery.object

    if hoseQuery.hose == nil and connectorObject == nil then
        return
    end

    if umbilicalHose ~= nil then
        local hoseDiameter = umbilicalHose:getHoseDiameter()

        if connectorObject ~= nil and connectorQuery.distanceSq < hoseQuery.distanceSq then
            local connector = connectorObject:getUmbilicalHoseConnector(connectorQuery.connectorId)

            queryData.action = UmbilicalWrenchAction.HOSE_ATTACH_CONNECTOR
            queryData.node = connectorQuery.node

            if connector ~= nil then
                queryData.name = connector.name
                queryData.diameter = connector.diameter or PumpControl.DEFAULT_HOSE_DIAMETER

                ---@diagnostic disable-next-line: undefined-field
                if connectorObject.getReelByConnectorIndex ~= nil then
                    ---@cast connectorObject UmbilicalReel
                    local reel = connectorObject:getReelByConnectorIndex(connectorQuery.connectorId)

                    if reel ~= nil then
                        if reel:isEmpty() then
                            queryData.diameter = hoseDiameter
                        else
                            queryData.diameter = reel:getHoseDiameter()
                        end

                        local hose = connectorObject:getUmbilicalHose(connectorQuery.connectorId)

                        if hose ~= nil then
                            queryData.diameter = hose:getHoseDiameter()
                            queryData.isAllowed = false
                        else
                            queryData.isAllowed = ModUtils.isDiametersCompatible(queryData.diameter, hoseDiameter)
                        end
                    end
                elseif connectorObject:isAttachUmbilicalHoseAllowed(umbilicalHose) and connectorObject:getUmbilicalHoseConnectorAcceptsDiameter(connectorQuery.connectorId, hoseDiameter) then
                    queryData.isAllowed = not connectorObject:getIsUmbilicalHoseConnected(connectorQuery.connectorId)
                end
            end
        elseif hoseQuery.hose ~= nil and not hoseQuery.hose.isDeleted and hoseQuery.hose.hose ~= nil then
            queryData.action = UmbilicalWrenchAction.HOSE_ATTACH_HOSE
            queryData.node = hoseQuery.hose:getConnectorNodeByType(hoseQuery.type)
            queryData.diameter = hoseQuery.hose:getHoseDiameter()

            if ModUtils.isDiametersCompatible(hoseDiameter, queryData.diameter) then
                queryData.isAllowed = true
            end
        end
    else
        if connectorObject ~= nil and connectorQuery.distanceSq < hoseQuery.distanceSq then
            local connector = connectorObject:getUmbilicalHoseConnector(connectorQuery.connectorId)

            if connector ~= nil and connectorObject:getIsUmbilicalHoseConnected(connectorQuery.connectorId) then
                queryData.node = connectorQuery.node
                queryData.name = connector.name
                queryData.diameter = connector.diameter or PumpControl.DEFAULT_HOSE_DIAMETER
                queryData.isAllowed = connectorObject:isDetachUmbilicalHoseAllowed()
                queryData.action = UmbilicalWrenchAction.HOSE_DETACH_CONNECTOR

                ---@cast connectorObject UmbilicalReel
                if connectorObject.getReelByConnectorIndex ~= nil then
                    ---@type UmbilicalReelDrum?
                    local reel = connectorObject:getReelByConnectorIndex(connectorQuery.connectorId)

                    if reel ~= nil then
                        if not reel:isEmpty() then
                            queryData.diameter = reel:getHoseDiameter()
                        else
                            local hose = connectorObject:getUmbilicalHose(connectorQuery.connectorId)

                            if hose ~= nil then
                                queryData.diameter = hose:getHoseDiameter()
                            end
                        end
                    end
                end

                return
            end
        end

        if hoseQuery.hose ~= nil and not hoseQuery.hose.isDeleted and hoseQuery.hose.hose ~= nil then
            queryData.node = hoseQuery.hose:getConnectorNodeByType(hoseQuery.type)
            queryData.diameter = hoseQuery.hose:getHoseDiameter()
            queryData.isAllowed = true

            ---@type UmbilicalHoseConnectorInfoData?
            local connectorInfo = hoseQuery.hose.connectorsInfo[hoseQuery.type]

            if hoseQuery.hose:isHoseConnection(connectorInfo) then
                queryData.action = UmbilicalWrenchAction.HOSE_DETACH_HOSE
            else
                queryData.action = UmbilicalWrenchAction.HOSE_PICKUP
            end
        elseif connectorObject ~= nil then
            local connector = connectorObject:getUmbilicalHoseConnector(connectorQuery.connectorId)

            if connector ~= nil then
                queryData.node = connectorQuery.node
                queryData.action = UmbilicalWrenchAction.CONNECTOR_INFO
                queryData.isAllowed = true
                queryData.name = connector.name
                queryData.diameter = connector.diameter

                ---@cast connectorObject UmbilicalReel
                if connectorObject.getReelByConnectorIndex ~= nil then
                    local reel = connectorObject:getReelByConnectorIndex(connectorQuery.connectorId)

                    if reel ~= nil then
                        if reel:isEmpty() then
                            queryData.diameter = nil
                        else
                            queryData.diameter = reel:getHoseDiameter()
                        end
                    end
                end
            end
        end
    end
end

function UmbilicalHoseWrenchExtension:onHeldEnd()
    local queryData = self:getWrenchQueryData()

    queryData.action = UmbilicalWrenchAction.NONE
    queryData.node = nil

    g_pumpControl.gestureShape:setIsVisible(false)
end

---@param dt number
function UmbilicalHoseWrenchExtension:onUpdate(dt)
    local queryData = self:getWrenchQueryData()
    local shape = g_pumpControl.gestureShape

    if self:getIsActiveForInput(true) then
        self:updateWrenchQueryData()

        if queryData.node ~= nil then
            shape:setPositionAndRotation(queryData.node)
            shape:setScale((queryData.diameter or PumpControl.DEFAULT_HOSE_DIAMETER) / PumpControl.BASE_HOSE_DIAMETER)
            shape:setShapeTypeByQueryData(queryData)
            shape:setColorByQueryData(queryData)
            shape:setIsVisible(true)
        else
            shape:setIsVisible(false)
        end

        UmbilicalHoseWrenchExtension.updateActionEvents(self)
    else
        queryData.node = nil
        shape:setIsVisible(false)
    end
end

function UmbilicalHoseWrenchExtension:onDraw()
    if self:getIsActiveForInput(true) then
        g_wrenchHud:draw(self:getWrenchQueryData())
    end
end

function UmbilicalHoseWrenchExtension:onRegisterActionEvents()
    local spec = self.spec_hoseWrenchExtension

    if self:getIsActiveForInput(true) then
        local _, actionEventId = self:addActionEvent(UmbilicalHoseWrenchExtension.ACTION_CONTEXT_MENU, self, UmbilicalHoseWrenchExtension.actionEventContextMenu, false, true, false, true)
        ---@cast actionEventId string

        g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_VERY_HIGH)
        g_inputBinding:setActionEventText(actionEventId, UmbilicalHoseWrenchExtension.L10N_STRING.CONTEXT_MENU)


        _, actionEventId = self:addActionEvent(UmbilicalHoseWrenchExtension.ACTION_DROP_HOSE, self, UmbilicalHoseWrenchExtension.actionEventDropHose, false, true, false, true)
        ---@cast actionEventId string

        g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_VERY_HIGH)
        g_inputBinding:setActionEventText(actionEventId, UmbilicalHoseWrenchExtension.L10N_STRING.DROP_HOSE)

        spec.dropHoseActionEventId = actionEventId

        UmbilicalHoseWrenchExtension.updateActionEvents(self)
    end
end

function UmbilicalHoseWrenchExtension:updateActionEvents()
    local spec = self.spec_umbilicalHoseWrench

    if self:getIsActiveForInput(true) then
        local actionEventId = self.spec_hoseWrenchExtension.dropHoseActionEventId

        if actionEventId ~= nil then
            g_inputBinding:setActionEventActive(actionEventId, spec.umbilicalHose ~= nil and spec.connectorType ~= nil and not spec.umbilicalHose.isDeleted)
        end

        actionEventId = spec.activateActionEventId

        if actionEventId ~= nil then
            local queryData = self.spec_hoseWrenchExtension.queryData

            if queryData.action ~= UmbilicalWrenchAction.NONE and queryData.action ~= UmbilicalWrenchAction.CONNECTOR_INFO then
                self:setPlayerInputText(UmbilicalHoseWrenchExtension.L10N_ACTION_STRING[queryData.action] or 'N/A')
                g_inputBinding:setActionEventActive(actionEventId, true)
            else
                g_inputBinding:setActionEventActive(actionEventId, false)
            end
        end
    end
end

function UmbilicalHoseWrenchExtension:actionEventContextMenu()
    local spec = self.spec_umbilicalHoseWrench

    g_hoseActionMenu:show(spec.umbilicalHose, spec.umbilicalHoseQueryInfo, spec.umbilicalHoseConnectorQueryInfo, self.spec_hoseWrenchExtension.pump)

    if spec.umbilicalHose == nil then
        UmbilicalHoseWrenchExtension.resetQueryAndBuffer(self)
    end
end

function UmbilicalHoseWrenchExtension:actionEventDropHose()
    local spec = self.spec_umbilicalHoseWrench

    if spec.umbilicalHose ~= nil and spec.connectorType ~= nil and not spec.umbilicalHose.isDeleted then
        self:detachUmbilicalHose(spec.connectorType)
    end
end

function UmbilicalHoseWrenchExtension:resetQueryAndBuffer()
    local spec = self.spec_umbilicalHoseWrench

    self:resetQuery(spec.umbilicalHoseQueryInfo)
    self:resetConnectorQuery(spec.umbilicalHoseConnectorQueryInfo)

    local hoseBuffer = spec.umbilicalHoseBufferQuery
    hoseBuffer.hose = nil
    hoseBuffer.node = nil
    hoseBuffer.type = nil
    hoseBuffer.distanceSq = math.huge

    local connectorBuffer = spec.umbilicalHoseConnectorBufferQuery
    connectorBuffer.object = nil
    connectorBuffer.connectorId = nil
    connectorBuffer.node = nil
    connectorBuffer.hose = nil
    connectorBuffer.connectorType = nil
    connectorBuffer.distanceSq = nil
end

---@param superFunc fun(self)
function UmbilicalHoseWrenchExtension:handleInteraction(superFunc)
    local spec = self.spec_umbilicalHoseWrench

    local hoseQuery = spec.umbilicalHoseQueryInfo
    local connectorQuery = spec.umbilicalHoseConnectorQueryInfo
    local umbilicalHose = spec.umbilicalHose
    local connectorType = spec.connectorType
    local connectorObject = connectorQuery.object

    if umbilicalHose ~= nil then
        local hoseDiameter = umbilicalHose:getHoseDiameter()

        if connectorObject ~= nil and connectorQuery.distanceSq < hoseQuery.distanceSq then
            if not connectorObject:isAttachUmbilicalHoseAllowed(umbilicalHose) or connectorObject:getIsUmbilicalHoseConnected(connectorQuery.connectorId) then
                g_currentMission:showBlinkingWarning(g_i18n:getText("info_attachUmbilicalHoseNotAllowed", self.customEnvironment))
                return
            elseif not connectorObject:getUmbilicalHoseConnectorAcceptsDiameter(connectorQuery.connectorId, hoseDiameter) then
                local targetDiameter = connectorObject:getUmbilicalHoseConnectorDiameter(connectorQuery.connectorId)
                g_currentMission:showBlinkingWarning(ModUtils.formatIncompatibleHoseDiameters(hoseDiameter, targetDiameter))
                return
            else
                self:detachUmbilicalHose(connectorType)
                connectorQuery.object:attachUmbilicalHose(umbilicalHose, connectorQuery.connectorId, connectorType)
                return
            end
        end

        if hoseQuery.hose ~= nil then
            local targetDiameter = hoseQuery.hose:getHoseDiameter()

            if not ModUtils.isDiametersCompatible(hoseDiameter, targetDiameter) then
                g_currentMission:showBlinkingWarning(ModUtils.formatIncompatibleHoseDiameters(hoseDiameter, targetDiameter))
            else
                self:detachUmbilicalHose(connectorType)
                self:connect(umbilicalHose, hoseQuery.hose, connectorType, hoseQuery.type)
            end
        else
            self:detachUmbilicalHose(connectorType)
        end
    else
        if connectorObject ~= nil and connectorQuery.distanceSq < hoseQuery.distanceSq then
            if connectorObject:getIsUmbilicalHoseConnected(connectorQuery.connectorId) then
                if connectorObject:isDetachUmbilicalHoseAllowed() then
                    connectorObject:detachUmbilicalHose(connectorQuery.connectorId)
                    self:attachUmbilicalHose(connectorQuery.hose, UmbilicalEndpointType.HEAD, connectorQuery.connectorType)
                    return
                else
                    g_currentMission:showBlinkingWarning(g_i18n:getText('function_umbilical_wrench', self.customEnvironment))
                    return
                end
            end
        end

        if hoseQuery.hose ~= nil then
            if hoseQuery.hose:isHoseConnection(hoseQuery.hose.connectorsInfo[hoseQuery.type]) then
                self:disconnect(hoseQuery.hose, hoseQuery.type)
                self:attachUmbilicalHose(hoseQuery.hose, UmbilicalEndpointType.HEAD, hoseQuery.type)
                return
            else
                self:attachUmbilicalHose(hoseQuery.hose, UmbilicalEndpointType.HEAD, hoseQuery.type)
                return
            end
        end
        g_currentMission:showBlinkingWarning(g_i18n:getText('function_umbilical_wrench', self.customEnvironment))
    end
end

---@param superFunc any
---@param buffer any
---@param query any
---@param requireUmbilicalHose boolean
function UmbilicalHoseWrenchExtension:searchConnector(superFunc, buffer, query, requireUmbilicalHose)
    superFunc(self, buffer, query, nil)
end

function UmbilicalHoseWrenchExtension:attachUmbilicalHose(superFunc, umbilicalHose, type, connectorType, noEventSend)
    local spec = self.spec_umbilicalHoseWrench

    if umbilicalHose ~= nil then
        local scaleOffsetY = 0.1 - umbilicalHose:getHoseDiameter() / PumpControl.BASE_HOSE_DIAMETER * 0.1
        setTranslation(spec.connectionNode, 0, scaleOffsetY, 0.52)
        superFunc(self, umbilicalHose, type, connectorType, noEventSend)
    end
end

UmbilicalHoseWrench.onUpdate = Utils.overwrittenFunction(UmbilicalHoseWrench.onUpdate,
    ---@param self UmbilicalHoseWrench
    ---@param superFunc function
    ---@param dt number
    function (self, superFunc, dt)
        local spec = self.spec_umbilicalHoseWrench

        if self:getIsActiveForInput(true) then
            if spec.activatePressed and spec.interactionDelay <= 0 then
                self:handleInteraction()
                spec.interactionDelay = UmbilicalHoseWrench.INTERACTION_DELAY
            end
        end

        spec.interactionDelay = spec.interactionDelay - dt
        spec.activatePressed = false

        if spec.umbilicalHose ~= nil and (spec.connectorType ~= nil and (self.isServer and spec.umbilicalHose:hasControlPoints())) then
            local _, movementIsValid = spec.umbilicalHose:updatePositionByNode(spec.connectionNode, 0, true, spec.connectorType, false, false)
            if not movementIsValid then
                self:detachUmbilicalHose(spec.connectorType)
            end
        end
    end
)

UmbilicalHoseWrench.onRegisterActionEvents = Utils.overwrittenFunction(UmbilicalHoseWrench.onRegisterActionEvents,
    function (self, superFunc)
        if not self:getIsActiveForInput(true) then
            return
        else
            local spec = self.spec_umbilicalHoseWrench
            local _, actionEventId = self:addActionEvent(InputAction.ACTIVATE_HANDTOOL, self, UmbilicalHoseWrench.onActivateAction, false, true, false, true)
            spec.activateActionEventId = actionEventId
            g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_VERY_HIGH)
            g_inputBinding:setActionEventText(actionEventId, g_i18n:getText('action_attachUmbilicalHose', self.customEnvironment))
        end
    end
)

UmbilicalHoseWrench.INTERACTION_DELAY = 120

g_pumpControl:registerTypeInjection('handTool', 'pdlc_pumpsAndHosesPack.hoseWrench', 'umbilicalHoseWrenchExtension')
