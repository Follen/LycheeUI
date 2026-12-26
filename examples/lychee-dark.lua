-- Optional consumer palette for LycheeUI 1.0.2. Load before creating the context.
-- Lychee launcher 8dedfb3, addon/Lychee/UI/Theme.lua. Keep shared colors read-only.
local _, ns = ...
local window = {0.055, 0.055, 0.063, 1}
local text = {0.940, 0.932, 0.910, 1}

ns.LycheeDark = {
    surface = window,
    surfaceContainer = window,
    surfaceLow = {0.075, 0.078, 0.088, 1},
    surfaceHigh = {0.085, 0.085, 0.095, 1},
    secondaryContainer = {0.085, 0.085, 0.085, 1},
    onSecondaryContainer = text,
    outline = {0.285, 0.290, 0.315, 1},
    outlineVariant = {0.110, 0.110, 0.125, 1},

    text = text,
    muted = {0.710, 0.705, 0.690, 1},
    dim = {0.590, 0.580, 0.590, 1},
    disabled = {0.400, 0.400, 0.420, 1},
    primary = {0.835, 0.235, 0.285, 1},
    brand = {0.950, 0.350, 0.400, 1},
    good = {0.310, 0.690, 0.455, 1},
    warning = {0.880, 0.645, 0.250, 1},
}
