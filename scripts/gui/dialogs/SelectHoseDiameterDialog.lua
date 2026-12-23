---@class SelectHoseDiameterDialog : OptionDialog
---@field superClass fun(): OptionDialog
---@field optionElement MultiTextOptionElement
SelectHoseDiameterDialog = {}
SelectHoseDiameterDialog.CLASS_NAME = 'SelectHoseDiameterDialog'
SelectHoseDiameterDialog.XML_FILENAME = 'dataS/gui/dialogs/OptionDialog.xml'

local SelectHoseDiameterDialog_mt = Class(SelectHoseDiameterDialog, OptionDialog)

---@return SelectHoseDiameterDialog
---@nodiscard
function SelectHoseDiameterDialog.new()
    ---@type SelectHoseDiameterDialog
    local self = OptionDialog.new(nil, SelectHoseDiameterDialog_mt)

    return self
end

function SelectHoseDiameterDialog:delete()
    FocusManager.guiFocusData[SelectHoseDiameterDialog.CLASS_NAME] = {
        idToElementMapping = {}
    }
end

function SelectHoseDiameterDialog:load()
    g_gui:loadGui(SelectHoseDiameterDialog.XML_FILENAME, SelectHoseDiameterDialog.CLASS_NAME, self)
end

function SelectHoseDiameterDialog:onGuiSetupFinished()
    SelectHoseDiameterDialog:superClass().onGuiSetupFinished(self)

    ---@type string[]
    local options = {}

    for _, size in ipairs(PumpControl.HOSE_DIAMETERS) do
        table.insert(options, string.format('%d"', size))
    end

    self.options = options
    self.optionElement:setTexts(options)

    self:setTitle(g_i18n:getText('ui_selectHoseDiameter'))
end

---@param selectedDiameter number
function SelectHoseDiameterDialog:show(selectedDiameter)
    local index

    for i, size in ipairs(PumpControl.HOSE_DIAMETERS) do
        if size == selectedDiameter then
            index = i
            break
        end
    end

    self.optionElement:setState(index or 1)

    g_gui:showDialog(SelectHoseDiameterDialog.CLASS_NAME)
end

function SelectHoseDiameterDialog:onClickOk()
    self:sendCallback(PumpControl.HOSE_DIAMETERS[self.optionElement:getState()])
    return false
end

function SelectHoseDiameterDialog:onClickBack(forceBack, usedMenuButton)
    self:sendCallback()
    return false
end

function SelectHoseDiameterDialog:sendCallback(value)
    if self.inputDelay < self.time then
        self:close()
        if self.callbackFunc ~= nil then
            if self.target ~= nil then
                self.callbackFunc(self.target, value, self.callbackArgs)
            else
                self.callbackFunc(value, self.callbackArgs)
            end
        end
        self.callbackArgs = nil
        return false
    else
        return true
    end
end
