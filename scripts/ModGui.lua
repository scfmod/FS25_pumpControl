---@class ModGui
ModGui = {}

-- ModGui.PROFILES_FILENAME = g_modDirectory .. 'data/xml/guiProfiles.xml'

local ModGui_mt = Class(ModGui)

---@return ModGui
---@nodiscard
function ModGui.new()
    ---@type ModGui
    local self = setmetatable({}, ModGui_mt)

    addConsoleCommand('pcReloadGui', '', 'consoleReloadGui', self)

    return self
end

function ModGui:delete()
    if g_selectFillTypeDialog.isOpen then
        g_selectFillTypeDialog:close()
    end

    if g_selectHoseDiameterDialog.isOpen then
        g_selectHoseDiameterDialog:close()
    end

    if g_hoseActionMenu.isOpen then
        g_hoseActionMenu:close()
    end

    if g_spawnHoseDialog.isOpen then
        g_spawnHoseDialog:close()
    end

    g_selectFillTypeDialog:delete()
    g_selectHoseDiameterDialog:delete()
    g_spawnHoseDialog:delete()

    g_pumpHud:delete()
    g_wrenchHud:delete()
    g_hoseActionMenu:delete()
end

function ModGui:load()
    g_gui.currentlyReloading = true

    g_overlayManager.textureConfigs['pumpControl'] = nil
    g_overlayManager:addTextureConfigFile(g_modDirectory .. 'data/textures/ui_elements.xml', 'pumpControl', nil)

    self:loadProfiles()
    self:loadDialogs()
    self:loadHud()

    g_gui.currentlyReloading = false
end

function ModGui:reload()
    self:delete()
    self:load()
end

function ModGui:loadProfiles()
    -- g_gui:loadProfiles(ModGui.PROFILES_FILENAME)
end

function ModGui:loadDialogs()
    ---@diagnostic disable-next-line: lowercase-global
    g_selectFillTypeDialog = SelectFillTypeDialog.new()
    g_selectFillTypeDialog:load()

    ---@diagnostic disable-next-line: lowercase-global
    g_selectHoseDiameterDialog = SelectHoseDiameterDialog.new()
    g_selectHoseDiameterDialog:load()

    ---@diagnostic disable-next-line: lowercase-global
    g_spawnHoseDialog = SpawnHoseDialog.new()
    g_spawnHoseDialog:load()
end

function ModGui:loadHud()
    ---@diagnostic disable-next-line: lowercase-global
    g_pumpHud = PumpHUD.new()
    g_pumpHud:load()

    ---@diagnostic disable-next-line: lowercase-global
    g_wrenchHud = WrenchHUD.new()
    g_wrenchHud:load()

    ---@diagnostic disable-next-line: lowercase-global
    g_hoseActionMenu = HoseActionMenu.new()
    g_hoseActionMenu:load()
end

function ModGui:consoleReloadGui()
    self:reload()
    return 'Reloaded GUI'
end

---@diagnostic disable-next-line: lowercase-global
g_modGui = ModGui.new()
