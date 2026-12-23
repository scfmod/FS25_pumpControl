---@class ActionVehicle : Vehicle, Motorized

---@class ActionMenu : MessageDialog
---@field superClass fun(): MessageDialog
---@field itemImage BitmapElement
---@field itemTitle TextElement
---@field itemText TextElement
---@field radialMenu RadialMenuElement
---@field currentSubcategory? string
---@field subCategoryItems table<string, RadialMenuItem> -- or something ..
ActionMenu = {}
ActionMenu.XML_FILENAME = g_modDirectory .. 'data/xml/ActionMenu.xml'
ActionMenu.INPUT_CONTEXT = 'ActionMenu'

local ActionMenu_mt = Class(ActionMenu, MessageDialog)

---@param customMt table
---@return ActionMenu
---@nodiscard
function ActionMenu.new(customMt)
    ---@type ActionMenu
    local self = MessageDialog.new(nil, customMt)

    self.disableOpenSound = true

    return self
end

function ActionMenu:onOpen()
    ActionMenu:superClass().onOpen(self)

    g_inputBinding:setContext(self.INPUT_CONTEXT)

    self:registerActionEvents()

    self.radialMenu:reloadData()
    self.radialMenu:activate()
end

function ActionMenu:onClose()
    self:removeActionEvents()
    self.radialMenu:deactivate()
    self.radialMenu:clearMenuItems()

    g_messageCenter:unsubscribeAll(self)
    g_inputBinding:revertContext()

    self.currentSubcategory = nil
    self.itemTitle:setText('')
    self.itemText:setText('')

    ActionMenu:superClass().onClose(self)
end

function ActionMenu:registerActionEvents()
    local _, eventId = g_inputBinding:registerActionEvent(InputAction.MENU_BACK, self, self.onButtonBack, false, true, false, true)
    self.backButtonEvent = eventId

    _, eventId = g_inputBinding:registerActionEvent(UmbilicalHoseWrenchExtension.ACTION_CONTEXT_MENU, self, self.onButtonBack, false, true, false, true)
    self.backButtonContextEvent = eventId

    _, eventId = g_inputBinding:registerActionEvent(InputAction.CONSTRUCTION_ACTION_SECONDARY, self, self.onButtonSecondary, false, true, false, true)
    self.secondaryButtonEvent = eventId
end

function ActionMenu:removeActionEvents()
    g_inputBinding:removeActionEventsByTarget(self)
end

function ActionMenu:onButtonSecondary()
    if self.radialMenu.isMouseMode then
        self:onButtonBack()
    end
end

function ActionMenu:onButtonBack()
    if self.currentSubcategory == nil then
        self:close()
    else
        self:setSubcategory(nil)
    end
end

---@param id? string
function ActionMenu:setSubcategory(id)
    if self.currentSubcategory ~= id then
        self.currentSubcategory = id
        self.radialMenu:reloadData()
        self.radialMenu:setSelectedIndex(nil, true, false)
    end
end

---@param item? RadialMenuItem
---@param index? number
function ActionMenu:onClickMenuItem(item, index)
    -- g_modController:debug('ActionMenu:onClickMenuItem() %s (%s)', item and item.id or 'nil', index and tostring(index) or 'nil')
    if item ~= nil and self.radialMenu:getIsValidMenuItem(item) then
        if item.type == RadialMenuElement.ITEM_TYPE.CATEGORY then
            self:setSubcategory(item.id)
        else
            self:close()
            if item.callbackFunction ~= nil then
                if item.callbackTarget ~= nil then
                    item.callbackFunction(item.callbackTarget, item.id, item.callbackArg)
                else
                    item.callbackFunction(self, item.id, item.callbackArg)
                end
                item.callbackArg = nil
            else
                self:handleAction(item.id, item.callbackArg)
            end
        end
    end
end

---@param id string
---@param vehicle? Vehicle
function ActionMenu:handleAction(id, vehicle)
end

---@return RadialMenuItem[]
function ActionMenu:getActiveMenuItems()
    return {}
end

---@param item? RadialMenuItem
---@param index? number
function ActionMenu:onMenuSelectionChanged(item, index)
end
