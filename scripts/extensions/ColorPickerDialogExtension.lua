---@param self ColorPickerDialog
local function inj_ColorPickerDialog_updateButtonVisibility(self)
    local subCategoryIndex = self.pageSelector:getState()
    local isFavorites = subCategoryIndex == ColorPickerDialog.CATEGORY_FAVORITES
    local hasColors = self.colors ~= nil and #self.colors > 0
    self.addToFavoritesButton:setVisible(subCategoryIndex == ColorPickerDialog.CATEGORY_CUSTOM and #self.customColors < ColorPickerDialog.MAX_NUM_CUSTOM_COLORS)
    self.okButton:setVisible(not isFavorites or hasColors)
    self.deleteButton:setVisible(isFavorites and hasColors)
    self.renameButton:setVisible(isFavorites and hasColors)
    self.buttonsBox:invalidateLayout()
end

ColorPickerDialog.updateButtonVisibility = Utils.overwrittenFunction(ColorPickerDialog.updateButtonVisibility, inj_ColorPickerDialog_updateButtonVisibility)
