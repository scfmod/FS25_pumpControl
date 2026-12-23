---@meta

---@class UmbilicalHoseConnectorData
---@field name? string
---@field fillUnits? number[]
---@field autoFillUnit boolean
---@field isConnected boolean
---@field connectedObjectChanges? table
---@field diameter? number
---@field linkAttachNodeVisbility boolean
---
---@field attachNode number
---@field attachNodeFunction? function
---@field targetNode? number
---@field createGuide boolean
---@field requiresDelayedNode boolean
---@field groundEndpointToTerrain? boolean
---@field guideHoseType string
---@field attachRange number
---@field umbilicalHose? UmbilicalHoseOrchestrator
---@field connectorType? UmbilicalEndpointType
---@field connectorNodes table
---@field guideHose? HoseBase

---@class UmbilicalHoseConnectorInfoData
---@field object? any
---@field objectConnectorId? number
---@field objectConnectorType? UmbilicalEndpointType
---@field connectionType UmbilicalConnectionType

---@class SavegameObject
---@field resetVehicles boolean
---@field key string
---@field xmlFile XMLFile

---@class Mod
---@field id number
---@field title string
---@field version string
---@field modName string
---@field modDir string

-- TODO  temp type fix
---@enum LoadI3DFailedReason
LoadI3DFailedReason = {
    NONE = 0,
}

---@type TypeManager
---@diagnostic disable-next-line: missing-fields
g_vehicleTypeManager = {}

---@type TypeManager
---@diagnostic disable-next-line: missing-fields
g_handToolTypeManager = {}

---@type PumpsAndHoses
---@diagnostic disable-next-line: missing-fields
g_pumpsAndHoses = {}

---@type MPLoadingScreen
---@diagnostic disable-next-line: missing-fields
g_mpLoadingScreen = {}

---@type SpecializationManager
g_specializationManager = {}
---@type SpecializationManager
g_placeableSpecializationManager = {}
---@type SpecializationManager
g_handToolSpecializationManager = {}
