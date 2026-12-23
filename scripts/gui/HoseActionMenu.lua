---@class HoseActionMenu : ActionMenu
---@field superClass fun(): ActionMenu
HoseActionMenu = {}
HoseActionMenu.CLASS_NAME = 'HoseActionMenu'

HoseActionMenu.ITEM = {
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    HOSE_COLOR = {},
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    HOSE_DIAMETER = {},
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    DRAIN_HOSE = {},
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    DISCONNECT_HOSE = {},
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    SPAWN_HOSE = {},
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    DELETE_HOSE = {},
    ---@type RadialMenuItem
    ---@diagnostic disable-next-line: missing-fields
    PUMP_DEBUG = {},
}

local HoseActionMenu_mt = Class(HoseActionMenu, ActionMenu)

---@return HoseActionMenu
---@nodiscard
function HoseActionMenu.new()
    local self = ActionMenu.new(HoseActionMenu_mt)
    ---@cast self HoseActionMenu

    self:createMenuItems()

    return self
end

function HoseActionMenu:load()
    g_gui:loadGui(ActionMenu.XML_FILENAME, 'HoseActionMenu', self)
end

function HoseActionMenu:onGuiSetupFinished()
    HoseActionMenu:superClass().onGuiSetupFinished(self)
end

function HoseActionMenu:delete()
    HoseActionMenu:superClass().delete(self)

    FocusManager.guiFocusData[HoseActionMenu.CLASS_NAME] = {
        idToElementMapping = {}
    }
end

---@param hose? UmbilicalHoseOrchestrator
---@param hoseQueryInfo UmbilicalHoseQueryInfo
---@param connectorQueryInfo UmbilicalHoseConnectorQueryInfo
---@param pump? Pump
function HoseActionMenu:show(hose, hoseQueryInfo, connectorQueryInfo, pump)
    self:updateMenuItems(hose, hoseQueryInfo, connectorQueryInfo, pump)

    g_gui:showDialog(HoseActionMenu.CLASS_NAME)
end

function HoseActionMenu:onOpen()
    HoseActionMenu:superClass().onOpen(self)

    self.itemImage:setImageSlice(nil, 'pumpControl.icon_hose')
end

function HoseActionMenu:onClose()
    HoseActionMenu:superClass().onClose(self)
end

---@param id string
---@param hose? UmbilicalHoseOrchestrator
function HoseActionMenu:handleAction(id, hose)
end

---@param item? RadialMenuItem
---@param index? number
function HoseActionMenu:onMenuSelectionChanged(item, index)
    if item and not item.disabled and not item.hidden then
        self.itemText:setText(item and item.text or '')

        if item.id == 'pump.debug' then
            self.itemImage:setImageSlice(nil, 'pumpControl.icon_pump')
        else
            self.itemImage:setImageSlice(nil, 'pumpControl.icon_hose')
        end
    else
        self.itemText:setText('')
        self.itemImage:setImageSlice(nil, 'pumpControl.icon_hose')
    end
end

function HoseActionMenu:createMenuItems()
    HoseActionMenu.ITEM.DRAIN_HOSE = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'hose.drain',
        iconSliceId = 'pumpControl.icon_drain',
        text = g_i18n:getText('ui_drainLiquid'),
        callbackFunction = self.callbackDrainHose,
    }

    HoseActionMenu.ITEM.HOSE_COLOR = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'hose.color',
        iconSliceId = 'pumpControl.icon_color',
        text = g_i18n:getText('button_changeColor'),
        callbackFunction = self.callbackSetHoseColor,
    }

    HoseActionMenu.ITEM.HOSE_DIAMETER = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'hose.diameter',
        iconSliceId = 'pumpControl.icon_diameter',
        text = g_i18n:getText('ui_changeDiameter'),
        callbackFunction = self.callbackSetHoseDiameter,
    }

    HoseActionMenu.ITEM.DISCONNECT_HOSE = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'hose.disconnect',
        iconSliceId = 'pumpControl.icon_disconnect',
        text = g_i18n:getText('ui_disconnectHose'),
        callbackFunction = self.callbackDisconnectHose,
    }

    HoseActionMenu.ITEM.SPAWN_HOSE = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'hose.spawn',
        iconSliceId = 'pumpControl.icon_spawnHose',
        text = g_i18n:getText('ui_spawnHose'),
        callbackFunction = self.callbackSpawnHose,
    }

    HoseActionMenu.ITEM.DELETE_HOSE = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'hose.delete',
        iconSliceId = 'pumpControl.icon_delete',
        text = 'Delete hose',
        callbackFunction = self.callbackDeleteHose,
    }


    HoseActionMenu.ITEM.PUMP_DEBUG = {
        type = RadialMenuElement.ITEM_TYPE.ACTION,
        id = 'pump.debug',
        iconSliceId = 'pumpControl.icon_pump',
        text = 'Toggle pump debug',
        callbackFunction = self.callbackPumpDebug
    }
end

---@param hose? UmbilicalHoseOrchestrator Held hose
---@param hoseQuery UmbilicalHoseQueryInfo
---@param connectorQuery UmbilicalHoseConnectorQueryInfo
---@param pump? Pump
function HoseActionMenu:updateMenuItems(hose, hoseQuery, connectorQuery, pump)
    local targetHose = hose ~= nil and hose or hoseQuery.hose
    local disableHoseItems = targetHose == nil

    HoseActionMenu.ITEM.DRAIN_HOSE.disabled = disableHoseItems
    HoseActionMenu.ITEM.DRAIN_HOSE.callbackArg = targetHose

    HoseActionMenu.ITEM.HOSE_COLOR.disabled = disableHoseItems
    HoseActionMenu.ITEM.HOSE_COLOR.callbackArg = targetHose

    HoseActionMenu.ITEM.HOSE_DIAMETER.disabled = disableHoseItems
    HoseActionMenu.ITEM.HOSE_DIAMETER.callbackArg = targetHose

    HoseActionMenu.ITEM.DISCONNECT_HOSE.disabled = true

    if hose == nil then
        local connectorObject = connectorQuery.object

        -- if connectorObject ~= nil and connectorObject:isDetachUmbilicalHoseAllowed() then
        if connectorObject ~= nil and connectorObject:isDetachUmbilicalHoseAllowed() and connectorObject:getIsUmbilicalHoseConnected(connectorQuery.connectorId) then
            HoseActionMenu.ITEM.DISCONNECT_HOSE.disabled = false
            HoseActionMenu.ITEM.DISCONNECT_HOSE.callbackFunction = self.callbackDisconnectObjectConnector
            HoseActionMenu.ITEM.DISCONNECT_HOSE.callbackArg = {
                object = connectorObject,
                connectorId = connectorQuery.connectorId
            }
            targetHose = connectorQuery.object:getUmbilicalHose(connectorQuery.connectorId)
        elseif hoseQuery.hose ~= nil and hoseQuery.hose:isHoseConnection(hoseQuery.hose.connectorsInfo[hoseQuery.type]) then
            HoseActionMenu.ITEM.DISCONNECT_HOSE.disabled = false
            HoseActionMenu.ITEM.DISCONNECT_HOSE.callbackFunction = self.callbackDisconnectHose
            HoseActionMenu.ITEM.DISCONNECT_HOSE.callbackArg = {
                hose = hoseQuery.hose,
                connectorType = hoseQuery.type
            }
        end
    end

    HoseActionMenu.ITEM.DELETE_HOSE.disabled = hose ~= nil or not ModUtils.getIsHoseSafeToDelete(hoseQuery.hose)
    HoseActionMenu.ITEM.DELETE_HOSE.callbackArg = hoseQuery.hose

    if targetHose ~= nil then
        self.itemTitle:setText(string.format('%s %d"', g_i18n:getText('ui_hose'), targetHose:getHoseDiameter()))
    else
        self.itemTitle:setText('')
    end

    HoseActionMenu.ITEM.PUMP_DEBUG.disabled = pump == nil
    HoseActionMenu.ITEM.PUMP_DEBUG.hidden = pump == nil
    HoseActionMenu.ITEM.PUMP_DEBUG.callbackArg = pump
end

---@return RadialMenuItem[]
function HoseActionMenu:getActiveMenuItems()
    ---@type RadialMenuItem[]
    local items = {}

    items[8] = HoseActionMenu.ITEM.DRAIN_HOSE
    items[1] = HoseActionMenu.ITEM.HOSE_COLOR
    items[2] = HoseActionMenu.ITEM.HOSE_DIAMETER
    items[3] = HoseActionMenu.ITEM.DISCONNECT_HOSE
    items[5] = HoseActionMenu.ITEM.SPAWN_HOSE
    items[7] = HoseActionMenu.ITEM.DELETE_HOSE

    items[6] = HoseActionMenu.ITEM.PUMP_DEBUG

    return items
end

---@param id string
---@param pump Pump
function HoseActionMenu:callbackPumpDebug(id, pump)
    if pump ~= nil then
        g_pumpDebug:setActiveTarget(pump)
    end
end

---@param id string
---@param arg {hose: UmbilicalHoseOrchestrator, connectorType: UmbilicalEndpointType}
function HoseActionMenu:callbackDisconnectHose(id, arg)
    if arg ~= nil then
        arg.hose:detachUmbilicalHose(arg.connectorType, false)
    end
end

---@param id string
---@param arg {object: UmbilicalHoseConnector, connectorId: number}
function HoseActionMenu:callbackDisconnectObjectConnector(id, arg)
    if arg ~= nil then
        arg.object:detachUmbilicalHose(arg.connectorId)
    end
end

---@param id string
function HoseActionMenu:callbackSpawnHose(id)
    g_spawnHoseDialog:setCallback(self.onSpawnHoseOptionsCallback, self)
    g_spawnHoseDialog:show()
end

---@param arg? {length: number, diameter: number, color: number[], connectorTypeId: string}
function HoseActionMenu:onSpawnHoseOptionsCallback(arg)
    if arg ~= nil then
        if g_server ~= nil then
            ModUtils.spawnUmbilicalHose(arg.length, arg.diameter, arg.color, arg.connectorTypeId)
        else
            RequestSpawnHoseEvent.sendEvent(arg.length, arg.diameter, arg.color, arg.connectorTypeId)
        end
    end
end

---@param id string
---@param hose UmbilicalHoseOrchestrator
function HoseActionMenu:callbackDeleteHose(id, hose)
    if ModUtils.getIsHoseSafeToDelete(hose) then
        RequestDeleteHoseEvent.sendEvent(hose)
        g_pumpsAndHoses:deleteUmbilicalHose(hose)
    end
end

---@param id string
---@param hose UmbilicalHoseOrchestrator
function HoseActionMenu:callbackDrainHose(id, hose)
    if not hose.isDeleted then
        if g_server ~= nil then
            hose:drainHoseLiquid()
        else
            RequestDrainHoseEvent.sendEvent(hose)
        end
    end
end

---@param id string
---@param hose UmbilicalHoseOrchestrator
function HoseActionMenu:callbackSetHoseDiameter(id, hose)
    local diameter = hose:getHoseDiameter()

    g_selectHoseDiameterDialog:setCallback(self.onPickHoseDiameterCallback, self, hose)
    g_selectHoseDiameterDialog:show(diameter)
end

---@param diameter? number
---@param hose UmbilicalHoseOrchestrator
function HoseActionMenu:onPickHoseDiameterCallback(diameter, hose)
    if diameter ~= nil and not hose.isDeleted then
        if g_server ~= nil then
            hose:setHoseDiameter(diameter)
        else
            RequestSetHoseDiameterEvent.sendEvent(hose, diameter)
        end
    end
end

---@param id string
---@param hose UmbilicalHoseOrchestrator
function HoseActionMenu:callbackSetHoseColor(id, hose)
    local customColor = hose.hose.color
    ColorPickerDialog.show(self.onPickHoseColorCallback,
        self, { hose = hose }, {}, nil, nil, customColor, true, nil, true
    )
end

---@param colorIndex? number
---@param args {hose: UmbilicalHoseOrchestrator}
---@param customColor? {customColor: number[]}
---@param noUpdate? boolean
function HoseActionMenu:onPickHoseColorCallback(colorIndex, args, customColor, noUpdate)
    if not noUpdate and customColor ~= nil then
        local color = customColor.customColor
        local hose = args.hose

        if not hose.isDeleted then
            if g_server ~= nil then
                args.hose:setColor(color[1], color[2], color[3])
            else
                RequestSetHoseColorEvent.sendEvent(args.hose, color)
            end
        end
    end
end
