---@class SpawnHoseDialog : YesNoDialog
---@field superClass fun(): YesNoDialog
---@field diameterOptionElement MultiTextOptionElement
---@field lengthOptionElement MultiTextOptionElement
---@field typeOptionElement MultiTextOptionElement
---@field colorElement BitmapElement
---@field lengths number[]
---@field color number[]
---@field connectorTypes string[]
SpawnHoseDialog = {}
SpawnHoseDialog.CLASS_NAME = 'SpawnHoseDialog'
SpawnHoseDialog.XML_FILENAME = g_modDirectory .. 'data/xml/SpawnHoseDialog.xml'
SpawnHoseDialog.L10N_STRING = {
    FORMAT_METERS = g_i18n:getText('ui_formatMeters'),
    FORMAT_INCHES = g_i18n:getText('ui_formatInches'),
}

local SpawnHoseDialog_mt = Class(SpawnHoseDialog, YesNoDialog)

---@return SpawnHoseDialog
---@nodiscard
function SpawnHoseDialog.new()
    ---@type SpawnHoseDialog
    local self = YesNoDialog.new(nil, SpawnHoseDialog_mt)

    self.lengths = {}
    for i = 10, 100, 5 do
        table.insert(self.lengths, i)
    end

    self.color = { 0.025, 0.025, 0.025, 1 }

    return self
end

function SpawnHoseDialog:delete()
    FocusManager.guiFocusData[SpawnHoseDialog.CLASS_NAME] = {
        idToElementMapping = {}
    }
end

function SpawnHoseDialog:load()
    g_gui:loadGui(SpawnHoseDialog.XML_FILENAME, SpawnHoseDialog.CLASS_NAME, self)
end

function SpawnHoseDialog:onGuiSetupFinished()
    SpawnHoseDialog:superClass().onGuiSetupFinished(self)

    ---@type string[]
    local diameterOptions = {}

    for _, size in ipairs(PumpControl.HOSE_DIAMETERS) do
        table.insert(diameterOptions, string.format('%d"', size))
    end

    self.diameterOptionElement:setTexts(diameterOptions)

    local lengthOptions = {}

    for _, length in ipairs(self.lengths) do
        table.insert(lengthOptions, string.format(SpawnHoseDialog.L10N_STRING.FORMAT_METERS, length))
    end

    self.lengthOptionElement:setTexts(lengthOptions)

    local color = self.color
    self.colorElement:setImageColor(nil, color[1], color[2], color[3])
end

function SpawnHoseDialog:show()
    g_gui:showDialog(SpawnHoseDialog.CLASS_NAME)
end

function SpawnHoseDialog:onOpen()
    if self.connectorTypes == nil then
        self.connectorTypes = {}
        local connectorTexts = {
            'Default',
        }
        table.insert(self.connectorTypes, PumpsAndHoses.SHAPE_POOL_KEY.CONNECTOR)

        for _, connectorType in pairs(g_pumpControl.connectorTypes) do
            table.insert(self.connectorTypes, connectorType.uniqueId)
            table.insert(connectorTexts, connectorType.name)
        end

        self.typeOptionElement:setTexts(connectorTexts)
    end

    SpawnHoseDialog:superClass().onOpen(self)
end

---@param color number[]
function SpawnHoseDialog:setColor(color)
    self.color = table.clone(color)
    self.colorElement:setImageColor(nil, color[1], color[2], color[3])
end

function SpawnHoseDialog:onClickPickColor()
    local colors = { { 0.025, 0.025, 0.025, 1 } }
    ColorPickerDialog.show(self.onPickHoseColorCallback,
        self, nil, colors, nil, nil, self.color, true, false, true
    )
end

---@param arg? {customColor: number[]}
---@param noUpdate? boolean
function SpawnHoseDialog:onPickHoseColorCallback(_, _, arg, noUpdate)
    if not noUpdate and arg ~= nil then
        self:setColor(arg.customColor)
    end
end

function SpawnHoseDialog:onClickOk()
    local arg = {
        length = self.lengths[self.lengthOptionElement.state],
        color = table.clone(self.color),
        diameter = PumpControl.HOSE_DIAMETERS[self.diameterOptionElement.state],
        connectorTypeId = self.connectorTypes[self.typeOptionElement.state]
    }
    self:sendCallback(arg)
    return false
end

function SpawnHoseDialog:onClickBack(forceBack, usedMenuButton)
    self:sendCallback()
    return false
end
