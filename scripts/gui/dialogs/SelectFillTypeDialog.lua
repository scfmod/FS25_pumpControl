---@class SelectFillTypeDialog : MessageDialog
---@field superClass fun(): MessageDialog
---@field fillTypes FillTypeObject[]
---@field list SmoothListElement
---@field selectCallbackFunction? function
---@field selectCallbackTarget? table
SelectFillTypeDialog = {}
SelectFillTypeDialog.CLASS_NAME = 'SelectFillTypeDialog'
SelectFillTypeDialog.XML_FILENAME = g_modDirectory .. 'data/xml/SelectFillTypeDialog.xml'

local SelectFillTypeDialog_mt = Class(SelectFillTypeDialog, MessageDialog)

---@return SelectFillTypeDialog
---@nodiscard
function SelectFillTypeDialog.new()
    ---@type SelectFillTypeDialog
    local self = MessageDialog.new(nil, SelectFillTypeDialog_mt)

    self.fillTypes = {}

    return self
end

function SelectFillTypeDialog:delete()
    FocusManager.guiFocusData[SelectFillTypeDialog.CLASS_NAME] = {
        idToElementMapping = {}
    }
end

function SelectFillTypeDialog:load()
    g_gui:loadGui(SelectFillTypeDialog.XML_FILENAME, SelectFillTypeDialog.CLASS_NAME, self)
end

function SelectFillTypeDialog:onGuiSetupFinished()
    SelectFillTypeDialog:superClass().onGuiSetupFinished(self)

    self.list:setDataSource(self)
end

---@param fn? function
---@param target? table
function SelectFillTypeDialog:setSelectCallback(fn, target)
    self.selectCallbackFunction = fn
    self.selectCallbackTarget = target
end

---@param availableFillTypes number[]
---@param selectedFillTypeIndex? number
function SelectFillTypeDialog:show(availableFillTypes, selectedFillTypeIndex)
    g_gui:showDialog(SelectFillTypeDialog.CLASS_NAME)

    self:setAvailableFillTypes(availableFillTypes)
    self:setSelectedItem(selectedFillTypeIndex)
end

---@param availableFillTypes number[]
function SelectFillTypeDialog:setAvailableFillTypes(availableFillTypes)
    self.fillTypes = {}

    for _, fillTypeIndex in ipairs(availableFillTypes) do
        local fillType = g_fillTypeManager:getFillTypeByIndex(fillTypeIndex)

        if fillType ~= nil then
            table.insert(self.fillTypes, fillType)
        end
    end

    table.sort(self.fillTypes, function (a, b)
        return a.title:upper() < b.title:upper()
    end)

    self.list:reloadData()
end

---@param fillTypeIndex number?
function SelectFillTypeDialog:setSelectedItem(fillTypeIndex)
    if fillTypeIndex ~= nil then
        for index, fillType in ipairs(self.fillTypes) do
            if fillType.index == fillTypeIndex then
                self.list:setSelectedIndex(index)
                return
            end
        end
    end

    self.list:setSelectedIndex(1)
end

function SelectFillTypeDialog:getNumberOfItemsInSection()
    return #self.fillTypes
end

---@param list SmoothListElement
---@param section number
---@param index number
---@param cell ListItemElement
function SelectFillTypeDialog:populateCellForItemInSection(list, section, index, cell)
    local fillType = self.fillTypes[index]

    if fillType ~= nil then
        cell:getAttribute('image'):setImageFilename(fillType.hudOverlayFilename)
        cell:getAttribute('name'):setText(fillType.title)
    end
end

---@param list SmoothListElement
---@param section number
---@param index number
---@param cell ListItemElement
function SelectFillTypeDialog:onItemDoubleClick(list, section, index, cell)
    self:sendCallback(index, true)
end

function SelectFillTypeDialog:onClickApply()
    self:sendCallback(self.list:getSelectedIndexInSection(), true)
end

---@param index number?
---@param clickOk boolean
function SelectFillTypeDialog:sendCallback(index, clickOk)
    local item = self.fillTypes[index]

    self:close()

    if self.selectCallbackFunction ~= nil then
        if self.selectCallbackTarget ~= nil then
            self.selectCallbackFunction(self.selectCallbackTarget, item and item.index, clickOk)
        else
            self.selectCallbackFunction(item and item.index, clickOk)
        end
    end

    self.selectCallbackFunction = nil
    self.selectCallbackTarget = nil
end

function SelectFillTypeDialog:onClickBack(forceBack, usedMenuButton)
    if (self.isCloseAllowed or forceBack) and not usedMenuButton then
        self:sendCallback(nil, false)

        return false
    else
        return true
    end
end
