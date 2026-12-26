local _, ns = ...
ns.Materials = {
 assets = {
  card = {file="Interface\\AddOns\\StudioKit\\Art\\Card.tga", slice={64,64,16,16,16,16}},
  satin = {file="Interface\\AddOns\\StudioKit\\Swatches\\Satin.tga"},
  silk = {file="Interface\\AddOns\\StudioKit\\Swatches\\Silk.tga"},
  grain = {file="Interface\\AddOns\\StudioKit\\Swatches\\Grain.tga"},
  haze = {file="Interface\\AddOns\\StudioKit\\Swatches\\Haze.tga"},
  rim = {file="Interface\\AddOns\\StudioKit\\Swatches\\Rim.tga"},
  press = {file="Interface\\AddOns\\StudioKit\\Swatches\\Press.tga"},
  rail = {file="Interface\\AddOns\\StudioKit\\Swatches\\Rail.tga"},
  frost = {file="Interface\\AddOns\\StudioKit\\Swatches\\Frost.tga", tint=false},
  ink = {file="Interface\\AddOns\\StudioKit\\Swatches\\Ink.tga"},
  confirm = {sprite="mono-confirm",tint="primary"},
 },
 defaults = {surface="@satin"},
 Panel = {surface="@card"},
 Button = {surface="@silk",states={
  hover={surface="@rim"}, pressed={surface="@press"}, selected={surface="@grain"},
  ["selected:hover"]={surface="@haze"}, disabled={surface="@ink"},
 }},
 Badge = {surface="@haze"},
 ListRow = {hover="@rim",selected="@satin"},
 ProgressBar = {fill="@silk",track="@rail"},
 Check = {thumb="@frost",track="@ink"},
}
