---@class InteractiveFunctions
---@field addFunction fun(name: string, params: InteractiveFunctionsParams)

---@class InteractiveFunctionsParams
---@field posFunc fun(target: Pump, data: any, noEventSend: boolean?)
---@field negFunc? fun(target: Pump, data: any, noEventSend: boolean?)
---@field updateFunc? fun(target: Pump): boolean?
---@field isBlockedFunc? fun(target: Pump, data: any): boolean?
---@field loadFunc? fun(xmlFile: XMLFile, key: string, data: table): boolean

---@class InteractiveControlExtension
---@field interactiveFunctions InteractiveFunctions
InteractiveControlExtension = {}

local InteractiveControlExtension_mt = Class(InteractiveControlExtension)

---@return InteractiveControlExtension
---@nodiscard
function InteractiveControlExtension.new()
    ---@type InteractiveControlExtension
    local self = setmetatable({}, InteractiveControlExtension_mt)

    return self
end

function InteractiveControlExtension:onModsLoaded()
    local modName = 'FS25_interactiveControl'

    if g_modIsLoaded[modName] then
        local modEnv = _G[modName]
        self.interactiveFunctions = modEnv['InteractiveFunctions']

        if self.interactiveFunctions ~= nil then
            g_pumpControl:debug('"FS25_interactiveControl" mod is active, adding new functions')

            self:registerFunction('PUMP_ACTIVATE', InteractiveControlExtension.pumpActivateFunction)
            self:registerFunction('PUMP_DEACTIVATE', InteractiveControlExtension.pumpDeactivateFunction)
            self:registerFunction('PUMP_TOGGLE_ACTIVE', InteractiveControlExtension.pumpToggleActiveFunction)
            self:registerFunction('PUMP_SELECT_FILLTYPE', InteractiveControlExtension.pumpSelectFilltypeFunction)
            self:registerFunction('PUMP_SET_INTERNAL_FILLUNIT', InteractiveControlExtension.pumpSetInternalFillUnit)

            self:registerFunction('CONNECTOR_DETACH', InteractiveControlExtension.connectorDetachFunction)
        end
    end
end

---@param name any
---@param fn fun(): InteractiveFunctionsParams
function InteractiveControlExtension:registerFunction(name, fn)
    if self.interactiveFunctions.addFunction(name, fn()) then
        g_pumpControl:debug('  Registered interactiveControl function "%s"', name)
    end
end

---@return InteractiveFunctionsParams
---@nodiscard
function InteractiveControlExtension.pumpToggleActiveFunction()
    ---@type InteractiveFunctionsParams
    return {
        posFunc = function (target, data, noEventSend)
            if noEventSend then
                return
            end

            local spec = target.spec_pump

            if spec ~= nil then
                Pump.actionEventTogglePump(target)
            end
        end,
        isBlockedFunc = function (target)
            local spec = target.spec_pump

            if spec ~= nil then
                return spec.isAllowed
            end
        end
    }
end

---@return InteractiveFunctionsParams
---@nodiscard
function InteractiveControlExtension.pumpActivateFunction()
    ---@type InteractiveFunctionsParams
    return {
        posFunc = function (target, data, noEventSend)
            if noEventSend then
                return
            end

            local spec = target.spec_pump

            if spec ~= nil and not spec.isActive then
                Pump.actionEventTogglePump(target)
            end
        end,
        isBlockedFunc = function (target)
            local spec = target.spec_pump

            if spec ~= nil then
                return spec.isAllowed
            end
        end
    }
end

---@return InteractiveFunctionsParams
---@nodiscard
function InteractiveControlExtension.pumpDeactivateFunction()
    ---@type InteractiveFunctionsParams
    return {
        posFunc = function (target, data, noEventSend)
            if noEventSend then
                return
            end

            local spec = target.spec_pump

            if spec ~= nil and spec.isActive then
                Pump.actionEventTogglePump(target)
            end
        end,
        isBlockedFunc = function (target)
            local spec = target.spec_pump

            if spec ~= nil then
                return spec.isAllowed
            end
        end
    }
end

---@return InteractiveFunctionsParams
---@nodiscard
function InteractiveControlExtension.pumpSelectFilltypeFunction()
    ---@type InteractiveFunctionsParams
    return {
        posFunc = function (target, data, noEventSend)
            if noEventSend then
                return
            end

            if target.spec_pump ~= nil then
                Pump.actionEventSelectPumpFillType(target)
            end
        end,
        isBlockedFunc = function (target)
            local spec = target.spec_pump

            if spec ~= nil then
                return #spec.supportedFillTypes > 1
            end
        end
    }
end

---@return InteractiveFunctionsParams
---@nodiscard
function InteractiveControlExtension.connectorDetachFunction()
    ---@type InteractiveFunctionsParams
    return {
        posFunc = function (target, data, noEventSend)
            if noEventSend then
                return
            end

            if target.spec_umbilicalHoseConnector ~= nil and data.index ~= nil then
                target:detachUmbilicalHose(data.index)
            end
        end,
        isBlockedFunc = function (target, data)
            if target.spec_umbilicalHoseConnector ~= nil then
                return target:getIsUmbilicalHoseConnected(data.index)
            end
        end,
        loadFunc = function (xmlFile, key, data)
            data.index = xmlFile:getUInt(key .. '.connector#index')

            return data.index ~= nil
        end
    }
end

---@return InteractiveFunctionsParams
---@nodiscard
function InteractiveControlExtension:pumpSetInternalFillUnit()
    ---@type InteractiveFunctionsParams
    return {
        posFunc = function (target, data, noEventSend)
            if noEventSend then
                return
            end

            if target.spec_pump ~= nil then
                target:setPumpInternalFillUnit(data.index, data.fillUnit)
            end
        end,
        isBlockedFunc = function (target, data)
            if target.spec_pump ~= nil then
                local connector = target:getPumpConnectorByIndex(data.index)
                if connector ~= nil then
                    return connector.connectorId == nil and connector.object == target and connector.fillUnit ~= data.fillUnit
                end
            end
        end,
        loadFunc = function (xmlFile, key, data)
            if xmlFile:hasProperty(key .. '.input') then
                data.index = 1
                data.fillUnit = xmlFile:getUInt(key .. '.input#fillUnit')
            elseif xmlFile:hasProperty(key .. '.output') then
                data.index = xmlFile:getUInt(key .. '.output#index')
                data.fillUnit = xmlFile:getUInt(key .. '.output#fillUnit')

                if data.index ~= nil then
                    data.index = data.index + 1
                end
            end

            return data.index ~= nil and data.fillUnit ~= nil
        end
    }
end

---@diagnostic disable-next-line: lowercase-global
g_interactiveControlExtension = InteractiveControlExtension.new()
