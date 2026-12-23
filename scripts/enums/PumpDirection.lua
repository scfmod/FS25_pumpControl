---@enum PumpDirection
PumpDirection = {
    FORWARD = 1,
    REVERSE = 2
}

---@type table<PumpDirection, string>
PumpDirectionToString = {
    [PumpDirection.FORWARD] = 'Forward',
    [PumpDirection.REVERSE] = 'Reverse'
}
