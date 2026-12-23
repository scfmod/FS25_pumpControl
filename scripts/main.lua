local dlcName = 'pdlc_pumpsAndHosesPack'

---@diagnostic disable-next-line: lowercase-global
g_modName = g_currentModName
---@diagnostic disable-next-line: lowercase-global
g_modDirectory = g_currentModDirectory

if g_modIsLoaded[dlcName] then
    source(g_modDirectory .. 'scripts/ModUtils.lua')
    source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/init.lua')

    source(g_modDirectory .. 'scripts/enums/PumpDirection.lua')
    source(g_modDirectory .. 'scripts/enums/UmbilicalWrenchAction.lua')

    source(g_modDirectory .. 'scripts/events/RequestDeleteHoseEvent.lua')
    source(g_modDirectory .. 'scripts/events/RequestDrainHoseEvent.lua')
    source(g_modDirectory .. 'scripts/events/RequestSetHoseColorEvent.lua')
    source(g_modDirectory .. 'scripts/events/RequestSetHoseDiameterEvent.lua')
    source(g_modDirectory .. 'scripts/events/RequestSpawnHoseEvent.lua')

    source(g_modDirectory .. 'scripts/debug/PumpDebug.lua')
    -- source(g_modDirectory .. 'scripts/debug/WaterSourceDebug.lua')
    source(g_modDirectory .. 'scripts/helpers/GestureShape.lua')

    source(g_modDirectory .. 'scripts/gui/dialogs/SelectHoseDiameterDialog.lua')
    source(g_modDirectory .. 'scripts/gui/dialogs/SelectFillTypeDialog.lua')
    source(g_modDirectory .. 'scripts/gui/dialogs/SpawnHoseDialog.lua')

    source(g_modDirectory .. 'scripts/gui/elements/HUDAnimationElement.lua')
    source(g_modDirectory .. 'scripts/gui/elements/HUDProgressBarElement.lua')
    source(g_modDirectory .. 'scripts/gui/elements/RadialMenuElement.lua')

    source(g_modDirectory .. 'scripts/gui/ActionMenu.lua')
    source(g_modDirectory .. 'scripts/gui/HoseActionMenu.lua')
    source(g_modDirectory .. 'scripts/gui/PumpHUD.lua')
    source(g_modDirectory .. 'scripts/gui/WrenchHUD.lua')

    source(g_modDirectory .. 'scripts/ModGui.lua')

    source(g_modDirectory .. 'scripts/PumpControl.lua')

    source(g_modDirectory .. 'scripts/extensions/ColorPickerDialogExtension.lua')
    source(g_modDirectory .. 'scripts/extensions/GuiOverlayExtension.lua')
    source(g_modDirectory .. 'scripts/extensions/InteractiveControlExtension.lua')

    g_pumpControl:initialize()
else
    Logging.warning('[%s] DLC "%s" is not loaded', g_currentModName, dlcName)
end

g_specializationManager:addSpecialization('waterFloat', 'WaterFloat', g_modDirectory .. 'scripts/specializations/WaterFloat.lua', g_modName)
g_placeableSpecializationManager:addSpecialization('placeableOnWater', 'PlaceableOnWater', g_modDirectory .. 'scripts/placeableSpecializations/PlaceableOnWater.lua', g_modName)
