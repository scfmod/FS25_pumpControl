---@class PumpDebug
---@field textX number
---@field textY number
---@field textSize number
---@field textHeight number
---@field currentTextY number
---@field enabled boolean
---@field vehicle? Pump
---@field debugLineWidth number
---@field debugLineHeight number
PumpDebug = {}

PumpDebug.COLOR = {
    ERROR = { 1, 0, 0, 1 },
    WARNING = { 0.9, 0.2, 0.2, 1 },
    LEVEL_BAR_BORDER = { 1, 1, 1, 0.9 },
    LEVEL_BAR_FILL = { 0.1, 0.2, 0.9, 0.9 },
    FLOW_BAR_FILL = { 0.9, 0.4, 0.4, 0.9 },
    FLOW_BAR_BORDER = { 1, 1, 1, 0.9 },
}

local PumpDebug_mt = Class(PumpDebug)

---@return PumpDebug
---@nodiscard
function PumpDebug.new()
    local self = setmetatable({}, PumpDebug_mt)

    self.textX = 0.75
    self.textY = 0.85
    self.textSize = 0.014
    self.textHeight = self.textSize * 1.1
    self.currentTextY = self.textY
    self.enabled = true
    self.debugLineWidth, self.debugLineHeight = getNormalizedScreenValues(1.5, 1.5)

    if g_dedicatedServer == nil then
        addModEventListener(self)
    end

    return self
end

---@param object? Pump
function PumpDebug:setActiveTarget(object)
    self.vehicle = self.vehicle ~= object and object or nil
end

-- function PumpDebug:consoleSetPumpDebug()
--     ---@type Pump?
--     local vehicle = g_localPlayer:getCurrentVehicle()

--     if vehicle ~= nil then
--         if vehicle[Pump.SPEC_NAME] ~= nil then
--             self.vehicle = vehicle
--             return
--         end
--         local selectedVehicle = vehicle:getSelectedVehicle()

--         if selectedVehicle ~= nil and selectedVehicle[Pump.SPEC_NAME] ~= nil then
--             self.vehicle = selectedVehicle
--             return
--         end

--         ---@type Vehicle
--         local rootVehicle = vehicle:getRootVehicle()

--         for _, childVehicle in ipairs(rootVehicle:getChildVehicles()) do
--             ---@cast childVehicle Pump

--             if childVehicle[Pump.SPEC_NAME] ~= nil then
--                 self.vehicle = childVehicle
--                 return
--             end
--         end
--     end

--     self.vehicle = nil
-- end

---@param str string
---@param ... any
function PumpDebug:drawText(str, ...)
    renderText(self.textX, self.currentTextY, self.textSize, string.format(str, ...))
    self.currentTextY = self.currentTextY - self.textHeight
end

---@param color number[]
---@param str string
---@param ... any
function PumpDebug:drawColorText(color, str, ...)
    local r, g, b, a = unpack(color)

    setTextColor(r, g, b, a or 1)
    self:drawText(str, ...)
    setTextColor(1, 1, 1, 1)
end

---@param x number
---@param y number
---@param widthStr string
---@param heightStr string
---@param pct number [0, 1]
---@param fillColor? number[]
---@param borderColor? number[]
---@param paddingStr? string
function PumpDebug:drawBar(x, y, widthStr, heightStr, pct, fillColor, borderColor, paddingStr)
    paddingStr = paddingStr or '2px'
    widthStr = widthStr or '12px'
    heightStr = heightStr or '48px'

    local width = GuiUtils.getNormalizedXValue(widthStr)
    local height = GuiUtils.getNormalizedYValue(heightStr)
    local paddingX = GuiUtils.getNormalizedXValue(paddingStr)
    local paddingY = GuiUtils.getNormalizedYValue(paddingStr)

    local r, g, b, a = table.unpack(borderColor or PumpDebug.COLOR.LEVEL_BAR_BORDER)
    drawOutlineRect(x, y, width, height, self.debugLineWidth, self.debugLineHeight, r, g, b, a)

    width = width - paddingX * 2
    height = height - paddingY * 2

    x = x + paddingX
    y = y + paddingY

    r, g, b, a = table.unpack(fillColor or PumpDebug.COLOR.LEVEL_BAR_FILL)

    drawFilledRect(x, y, width, height * pct, r, g, b, a)
end

function PumpDebug:draw()
    local vehicle = self.vehicle

    if vehicle == nil or vehicle.isDeleted or vehicle.isDeleting then
        self.vehicle = nil
        return
    end

    self.textX = 0.75
    self.currentTextY = self.textY

    setTextAlignment(RenderText.ALIGN_LEFT)
    setTextBold(false)
    setTextColor(1, 1, 1, 1)

    self:drawPumpInfo(vehicle)
    self:drawObjectsInfo(vehicle)
end

---@param vehicle Pump
function PumpDebug:drawPumpInfo(vehicle)
    ---@type Pump_spec
    local spec = vehicle[Pump.SPEC_NAME]

    setTextBold(true)
    self:drawText('PUMP DEBUG: %s', self.vehicle:getName())
    setTextBold(false)

    ---@type FillTypeObject?
    local fillType = g_fillTypeManager:getFillTypeByIndex(spec.fillTypeIndex)

    if fillType ~= nil then
        self:drawText('  fillType: %s (%i)', fillType.name, spec.fillTypeIndex)
    else
        self:drawText('  fillType: INVALID FILLTYPE! (%i)', spec.fillTypeIndex)
    end

    self:drawText('  litersPerSecond (max): %i', spec.litersPerSecond)
    self:drawText('  isAllowed: %*', spec.isAllowed)
    self:drawText('  isActive: %*', spec.isActive)
    self:drawText('  hasThroughput: %*', spec.hasThroughput)

    if spec.hasLoad then
        self:drawText('  currentLoad: %.2f', spec.currentLoad)
    end

    if spec.allowCirculation then
        self:drawText('  isCirculating: %*', spec.isCirculating)
    end

    local barPosX = self.textX - GuiUtils.getNormalizedXValue('40px')
    local barPosY = self.currentTextY + 0.02
    local barFillColor = PumpDebug.COLOR.FLOW_BAR_FILL
    local loadPct = 0

    if spec.isActive then
        if spec.isCirculating then
            barFillColor = { 1, 0, 0, 1 }
            -- loadPct = 1
        else
            -- loadPct = data.currentThroughputPct
        end
        loadPct = spec.currentLoad
    end

    self:drawBar(barPosX, barPosY, '12px', '48px', loadPct, barFillColor, PumpDebug.COLOR.FLOW_BAR_BORDER, '2px')

    self:drawText('')
end

---@param vehicle Pump
function PumpDebug:drawObjectsInfo(vehicle)
    self:drawObjectInfo(vehicle, vehicle.spec_pump.input, true)

    for _, output in ipairs(vehicle.spec_pump.outputs) do
        self:drawObjectInfo(vehicle, output)
    end

    -- self:drawObjectInfo(vehicle, PumpEndType.SOURCE)
    -- self:drawObjectInfo(vehicle, PumpEndType.TARGET)
end

---@param connector PumpConnector
---@param vehicle Pump
---@param isInput? boolean
function PumpDebug:drawObjectInfo(vehicle, connector, isInput)
    setTextBold(true)
    self:drawText('Connector')
    setTextBold(false)

    if connector.connectorId ~= nil and vehicle:getUmbilicalHose(connector.connectorId) == nil then
        self:drawColorText(PumpDebug.COLOR.WARNING, 'No hose connected')
    end

    self:drawText('  connectorId: %s', tostring(connector.connectorId))
    self:drawText('  objectConnectorId: %s', tostring(connector.objectConnectorId))
    self:drawText('  fillUnitIndex: %s', connector.fillUnit ~= nil and string.format('%i', connector.fillUnit) or 'nil')

    if connector.object ~= nil then
        self:drawText('  Vehicle: %*', connector.object:getName())

        if connector.fillUnit ~= nil then
            local fillLevel = connector.object:getFillUnitFillLevel(connector.fillUnit)
            local fillTypeIndex = connector.object:getFillUnitFillType(connector.fillUnit)
            ---@type FillTypeObject?
            local fillType = g_fillTypeManager:getFillTypeByIndex(fillTypeIndex)

            self:drawText('  FillLevel: %i', fillLevel)
            local barPosY = self.currentTextY
            self:drawText('  FillType: %s', fillType ~= nil and fillType.name or '?')

            if not isInput then
                self:drawText('  allowsFillType: %*', connector.object:getFillUnitAllowsFillType(connector.fillUnit, vehicle.spec_pump.fillTypeIndex))
            end

            local fillLevelPct = connector.object:getFillUnitFillLevelPercentage(connector.fillUnit)
            ---@cast fillLevelPct number

            local barPosX = self.textX - GuiUtils.getNormalizedXValue('40px')

            self:drawBar(barPosX, barPosY, '12px', '48px', fillLevelPct)
        end
    else
        self:drawColorText(PumpDebug.COLOR.WARNING, '  No object found')
    end

    self:drawText('')
end

---@diagnostic disable-next-line: lowercase-global
g_pumpDebug = PumpDebug.new()
