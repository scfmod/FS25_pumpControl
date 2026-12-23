local dlcName = 'pdlc_pumpsAndHosesPack'
local dlcEnv = _G[dlcName]

---@type string[]
local dlcGlobalEntries = {
    -- Global variables
    'g_pumpsAndHoses',

    -- Main class
    'PumpsAndHoses',

    -- Enums
    'UmbilicalEndpointType',
    'UmbilicalReelDirection',

    -- Events
    'UmbilicalReelInstantOverloadEvent',
    'UmbilicalReelLengthEvent',
    'UmbilicalReelUnloadEvent',

    -- Hose
    'HoseBase',
    'UmbilicalHose',
    'UmbilicalHoseConnector',
    'UmbilicalHoseOrchestrator',
    'UmbilicalHosePBDSkeleton',
    'UmbilicalHosePoint',
    'UmbilicalHoseWrench',

    -- Reel
    'UmbilicalReel',
    'UmbilicalReelDrum',
    'UmbilicalReelEndHose',
    'UmbilicalReelHose',
    'UmbilicalReelOverload',
    'UmbilicalReelStartHose',
}

for _, name in ipairs(dlcGlobalEntries) do
    local class = dlcEnv[name]

    if class ~= nil then
        _G[name] = dlcEnv[name]
    else
        Logging.error('DLC "%s" entry "%s" not found!', dlcName, name)
    end
end

source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/vehicleConfigurations/HoseConnectorTypeConfigurationItem.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/vehicleConfigurations/HoseDiameterConfigurationItem.lua')

source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/HoseBase.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalHose.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalHoseConnector.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalHoseOrchestrator.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalHosePBDSkeleton.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalHosePoint.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReel.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReelEndHose.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReelDrum.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReelHose.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReelLengthEvent.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReelOverload.lua')
source(g_modDirectory .. 'scripts/extensions/pumpsAndHosesPack/UmbilicalReelStartHose.lua')
