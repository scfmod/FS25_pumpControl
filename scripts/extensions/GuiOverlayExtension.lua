local lookupTable = {
    ['g_actionMenuMaskFilename'] = g_modDirectory .. 'data/textures/actionMenu/mask.png',
    ['g_actionMenuSelectorFilename'] = g_modDirectory .. 'data/textures/actionMenu/selector.png',
    ['g_actionMenuCircleFilename'] = g_modDirectory .. 'data/textures/actionMenu/circle.png',
}

local function inj_GuiOverlay_loadOverlay(self, superFunc, overlay, ...)
    ---@type Overlay
    local result_overlay = superFunc(self, overlay, ...)

    if overlay ~= nil and result_overlay ~= nil then
        local maskFile = lookupTable[overlay.maskFilename]

        if maskFile ~= nil then
            result_overlay.maskFilename = maskFile
        end

        local imageFile = lookupTable[overlay.filename]

        if imageFile ~= nil then
            result_overlay.filename = imageFile
        end
    end

    return result_overlay
end

GuiOverlay.loadOverlay = Utils.overwrittenFunction(GuiOverlay.loadOverlay, inj_GuiOverlay_loadOverlay)
