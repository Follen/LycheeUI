local _,private=...
local Library=private.LycheeUILoad
if not Library then return end
local function RGB(hex,alpha)
 return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,alpha or 1}
end
local function RGBA(r,g,b,a,out)
 if not out then return {r,g,b,a} end
 out[1],out[2],out[3],out[4]=r,g,b,a
 return out
end
local function Buffer(buffers,key)
 if not buffers then return end
 local value=buffers[key]
 if not value then value={};buffers[key]=value end
 return value
end
local function WhiteState(color,alpha,out)
 return RGBA(color[1]+(1-color[1])*alpha,color[2]+(1-color[2])*alpha,color[3]+(1-color[3])*alpha,1,out)
end
local window={.055,.055,.063,1}
local text={.940,.932,.910,1}
local T={
 captionFontSize=12,captionLineHeight=16,labelFontSize=14,labelLineHeight=20,
 bodyFontSize=16,bodyLineHeight=22,titleFontSize=18,titleLineHeight=24,headingFontSize=24,headingLineHeight=32,
 disabledAlpha=.38,iconIdleAlpha=.72,iconHoverAlpha=.9,iconIdleTint=.9,iconHoverTint=.98,
 actionHoverAlpha=.14,actionPressedAlpha=.22,selectedPressAlpha=.14,
 feedbackDuration=.12,selectionDuration=.10,buttonSelectionDuration=.14,selectionMoveDuration=.16,
 revealDuration=.18,menuRevealDuration=.16,menuRevealOffset=8,scrollDuration=.14,switchDuration=.18,
 presenceDuration=.42,presenceFadeDuration=.10,presenceOffset=64,
 spinPeriod=.9,busyPeriod=.9,busyAlpha=.35,waitingPeriod=1.2,waitingAlpha=.65,
 waitingWidth=.035,waitingHeight=.025,waitingOffset=3,
 buttonWidth=100,buttonFontSize=14,buttonLineHeight=20,buttonInset=12,
 iconButtonSize=20,buttonMarkSize=5,checkboxSize=32,checkboxBoxSize=18,checkboxRadius=5,
 switchKnobSize=16,switchActiveKnobSize=20,switchInset=5,switchActiveX=21,switchLabelX=56,switchRadius=13,
 scrollbarThumbHeight=28,selectionRadius=8,selectionMarkWidth=3,selectionMarkInset=4,
 listRowHeight=64,listRadius=12,listTextInset=18,listTextTop=8,listTextReserve=48,listDotSize=6,
 listMarkHeight=30,listMarkMin=12,listMarkMax=36,collectionRowHeight=36,
 tableHeight=30,tablePadding=10,tableHandleWidth=10,tableLineHeight=10,tableLineWidth=1,tableActiveLineWidth=2,tableIdleAlpha=.22,tableHoverAlpha=.7,
 searchRadius=24,fieldRing=1,editInset=12,editVerticalInset=4,editMultilineInset=10,editScrollStep=28,
 choiceInset=14,choiceReserve=46,choiceArrowWidth=5,choiceArrowThickness=1.5,choiceArrowOuter=20,choiceArrowInner=16,
 sliderHeight=40,sliderHitHeight=24,sliderTrackHeight=4,sliderTrackRadius=2,sliderThumbWidth=14,sliderThumbHeight=14,
 segmentPadding=3,segmentGap=4,segmentRadius=8,segmentTextInset=6,
 navigationHeight=48,navigationRadius=12,navigationFontSize=16,navigationLineHeight=22,
 navigationInset=16,navigationIconTextInset=52,
 menuPadding=4,menuRowHeight=40,menuMaxHeight=400,menuMinWidth=216,menuFontSize=16,menuLineHeight=22,menuTextInset=12,menuIconInset=12,menuIconSize=20,menuSelectInset=32,menuIconTextInset=40,menuScreenInset=16,
 menuScreenReserve=48,menuPopupGap=8,menuCursorOffset=4,menuCheckInset=8,checkMarkWidth=16,checkMarkHeight=20,
 tooltipWidth=300,tooltipPadding=16,tooltipBottom=12,tooltipLineGap=4,tooltipOffset=8,tooltipFontSize=12,tooltipLineHeight=18,
 modalWidth=480,modalHeight=300,confirmHeight=208,modalPadding=24,modalContentTop=80,modalTitleReserve=96,modalCloseSize=40,modalScrimAlpha=.48,modalScrim={0,0,0,.48},shadowExtent=24,
 noticeHeight=40,noticeRadius=12,noticeInset=12,noticeTextReserve=52,noticeVerticalPadding=16,noticeCloseSize=24,noticeCloseInset=8,
 nativeFontSize=14,nativeButtonMinWidth=96,nativeButtonPadding=40,nativeButtonHeight=40,nativeButtonRadius=20,
 surface=window,surfaceLow={.075,.078,.088,1},surfaceContainer=window,
 surfaceHigh={.085,.085,.095,1},control=RGB("25252A"),controlOff=RGB("414148"),inputSurface=RGB("1D1D21"),
 primary={.835,.235,.285,1},onPrimary=RGB("FFFFFF"),
 primaryContainer={.175,.115,.125,1},onPrimaryContainer=text,
 secondaryContainer=RGB("291E23"),onSecondaryContainer=text,
 outline={.285,.290,.315,1},outlineVariant={.110,.110,.125,1},
 text=text,muted={.710,.705,.690,1},dim={.590,.580,.590,1},brand={.950,.350,.400,1},
 good={.310,.690,.455,1},warning={.880,.645,.250,1},danger={.895,.300,.315,1},blue=RGB("AAC7FF"),
 match=RGB("FF9AA2"),track={.215,.215,.230,1},rowHighlight={.09,.09,.09,1},
 roleTank=RGB("90CAFF"),roleHealer=RGB("8AE9AE"),roleDamage=RGB("FFAD89"),
 breakXs=320,breakSm=480,breakMd=640,breakLg=860,breakXl=1080,break2xl=1320,
 borderWidth=1,shadowSmallAlpha=.4,shadowMediumAlpha=.65,shadowLargeAlpha=.9,
 glowTint=.16,glowSpeed=1,glowIntensity=1,glowRadius=8,glowDuration=1.35,glowPulseDuration=.58,
 progressHeight=8,progressWidth=160,ringSize=80,badgeHeight=24,badgeInset=10,badgeGap=5,badgeIconSize=14,badgeRadius=12,badgeCountInset=5,
 stepperWidth=128,stepperButtonWidth=32,partyIconSize=20,partyIconGap=4,
 emptyHeight=120,stepGap=4,sectionGap=8,
 imageSize=48,avatarSize=36,slotSize=40,slotBorder=2,statusSize=8,chartHeight=72,chartBarGap=1,
 wheelSize=168,wheelCursor=18,wheelRail=12,
 controlGap=8,controlInset=12,chipHeight=28,chipMinWidth=64,swatchSize=24,gridCellSize=40,gridGap=4,treeIndent=16,
 viewportWidth=320,viewportHeight=240,feedbackHeight=96,sectionHeight=36,chartColumns=40,chartStroke=2,gridCellLimit=512,logCapacity=500,
 rowAlternate={1,1,1,3/255},rowHover={1,1,1,13/255},pressed={1,1,1,20/255},
 selectHover={1,1,1,13/255},selectPressed={1,1,1,20/255},
 transparent={0,0,0,0},disabled={.4,.4,.42,1},
 floatingSurface={0,0,0,.60},
 font=Library._ClientFont(),gap=16,
 railIconSize=24,selectionMarkHeight=18,
 buttonHeight=40,fieldHeight=44,fieldRadius=8,buttonRadius=20,
 panelRadius=24,windowRadius=28,menuRadius=12,tooltipRadius=16,
 segmentHeight=36,segmentItemHeight=30,switchWidth=44,switchHeight=26,
 compactHeight=30,compactRadius=8,compactSize=13,compactLineHeight=20,floatingRadius=16,
 scrollWidth=6,scrollGap=12,iconCrop=.06,iconRadius=.22,
 bodySize=14,metaSize=14,titleSize=24,headingSize=18,
 fontSizeDelta=0,lineHeightDelta=0,
 listTitleSize=18,listTitleLineHeight=24,listMetaSize=14,listMetaLineHeight=20,
 media=Library.media,
}
local levels={50,100,200,300,400,500,600,700,800,900,950}
local ramps={
 neutral="F9F9FAF1F1F3E3E3E7CECED5A5A5AF7C7C8870707D51515D35353F2020270E0E10",
 brand="FFF3F4FFE6E9FFCDD4FFA4B1FF7588F25966D53C49B72A3E95233A7D2036310E18",
 success="EFFCF4D9F9E5B5F1CE81E3AE51CC8F30B6761D925F14744F135C41104B3606231B",
 warning="FFFAEDFFF1CCFFE19AFACB69F3B343E59A2AC4741C9C541C80451D69391B381B0B",
 danger="FFF4F0FFE8DFFFD0BDFFA28AFD775CF4503BDD382AB82A219325207A211D410D0B",
 info="F1F8FFDEEEFFBEDFFFA0CBFF78ABFF548AF83B69DD2C51BC274297233B75102041",
 violet="F8F5FFF0E9FFE4D9FFCEBCFFB198FF9578EF7B57DA643DB74F32913F2C73211642",
 cyan="EEFDFFD1F8FBA6EFF575E3F147C9D92BAAB917899A166E7F155967104B59082934",
}
local offsets={}
for i,n in ipairs(levels) do offsets[tostring(n)]=(i-1)*6+1 end
local swatchCache={}
local function Palette(_,key)
 if type(key)~="string" then return end
 local cached=swatchCache[key]
 if cached then return cached end
 local family,level=key:match("^(%a+)(%d+)$")
 local row,pos=ramps[family],offsets[level]
 if row and pos then
  local color=RGB(row:sub(pos,pos+5));swatchCache[key]=color
  return color
 end
end
local paletteMeta={__index=Palette}
setmetatable(T,paletteMeta)
function Library:GetPaletteCatalog()
 local result={}
 for family in pairs(ramps) do result[family]={unpack(levels)} end
 return result
end
function Library._PaletteToken(name)
 local family,level=name:match("^(%a+)%-(%d+)$")
 if ramps[family] and offsets[level] then return family..level end
end
local TextStyles={
 caption={fontSize="captionFontSize",lineHeight="captionLineHeight"},label={fontSize="labelFontSize",lineHeight="labelLineHeight"},
 body={fontSize="bodyFontSize",lineHeight="bodyLineHeight"},title={fontSize="titleFontSize",lineHeight="titleLineHeight"},heading={fontSize="headingFontSize",lineHeight="headingLineHeight"},
}
local TypographyAliases={
 captionFontSize={role="caption",unit="font",representative="font12",aliases={"font12"}},
 labelFontSize={role="label",unit="font",representative="font14",aliases={"font14","font13","font15"}},
 bodyFontSize={role="body",unit="font",representative="font16",aliases={"font16"}},
 titleFontSize={role="title",unit="font",representative="font18",aliases={"font18","font17","font20"}},
 headingFontSize={role="heading",unit="font",representative="font24",aliases={"font24"}},
 captionLineHeight={role="caption",unit="line",representative="line16",aliases={"line16","line14"}},
 labelLineHeight={role="label",unit="line",representative="line20",aliases={"line20","line18","line19"}},
 bodyLineHeight={role="body",unit="line",representative="line22",aliases={"line22","line21"}},
 titleLineHeight={role="title",unit="line",representative="line24",aliases={"line24","line28"}},
 headingLineHeight={role="heading",unit="line",representative="line32",aliases={"line32"}},
}
local typography={bodySize="labelFontSize",metaSize="labelFontSize",titleSize="headingFontSize",headingSize="titleFontSize",compactSize="labelFontSize",compactLineHeight="labelLineHeight",
 listTitleSize="titleFontSize",listTitleLineHeight="titleLineHeight",listMetaSize="labelFontSize",listMetaLineHeight="labelLineHeight",buttonFontSize="labelFontSize",buttonLineHeight="labelLineHeight",
 navigationFontSize="bodyFontSize",navigationLineHeight="bodyLineHeight",menuFontSize="bodyFontSize",menuLineHeight="bodyLineHeight",tooltipFontSize="captionFontSize",tooltipLineHeight="captionLineHeight",nativeFontSize="labelFontSize"}
for canonical,group in pairs(TypographyAliases) do for _,alias in ipairs(group.aliases) do T[alias]=T[canonical] end end
for key,source in pairs(typography) do T[key]=T[source] end
Library.TextStyles,Library.TypographyAliases=TextStyles,TypographyAliases
local colorAliases={bg="surface",panel="surfaceContainer",field="surfaceHigh",fieldFocus="surfaceHigh",
 raised="surfaceHigh",hover="surfaceHighest",surfaceHover="rowHover",accent="primary",
 border="outlineVariant",focusBorder="brand",notice="primaryContainer",
 noticeText="onPrimaryContainer",selectBackground="surface"}
local function SelectedColor(theme,out)
 local c,s=theme.primary,theme.surfaceLow
 return RGBA(s[1]*.68+c[1]*.32,s[2]*.68+c[2]*.32,s[3]*.68+c[3]*.32,1,out)
end
T.selected=SelectedColor(T)
T.selectedText=T.text
local colorStates={
 glowColor={"primary","glowTint","white"},
 selectedHover={"selected","rowHover","white"},selectedPressed={"selected","selectedPressAlpha","white"},
 surfaceHighest={"surfaceHigh","rowHover","white"},surfaceLowHover={"surfaceLow","rowHover","white"},surfaceLowPressed={"surfaceLow","pressed","white"},
 refreshHover={"secondaryContainer","rowHover","white"},secondaryPressed={"secondaryContainer","pressed","white"},
 primaryHover={"primary","rowHover","white"},primaryPressed={"primary","pressed","black"},
 positiveHover={"good","actionHoverAlpha","tint"},positivePressed={"good","actionPressedAlpha","tint"},
 negativeHover={"primary","actionHoverAlpha","tint"},negativePressed={"primary","actionPressedAlpha","tint"},
 floatingHover={"floatingSurface","rowHover","floating","actionHoverAlpha"},
}
local function StateColor(theme,source,out)
 local color,alpha=theme[source[1]],theme[source[2]]
 alpha=type(alpha)=="table" and alpha[4] or alpha
 if source[3]=="white" then return WhiteState(color,alpha,out)
 elseif source[3]=="floating" then local result=WhiteState(color,alpha,out);local baseAlpha=color[4] or 1;result[4]=baseAlpha+(1-baseAlpha)*theme[source[4]];return result
 elseif source[3]=="black" then return RGBA(color[1]*(1-alpha),color[2]*(1-alpha),color[3]*(1-alpha),color[4] or 1,out)
 else return RGBA(color[1],color[2],color[3],alpha,out) end
end
-- These are composited interaction results, never additional resting surfaces.
for key,source in pairs(colorStates) do T[key]=StateColor(T,source) end
T.bg=T.surface;T.panel=T.surfaceContainer;T.field=T.surfaceHigh;T.fieldFocus=T.surfaceHigh
T.raised=T.surfaceHigh;T.hover=T.surfaceHighest;T.surfaceHover=T.rowHover
T.accent=T.primary;T.border=T.outlineVariant
T.focusBorder=T.brand;T.notice=T.primaryContainer;T.noticeText=T.onPrimaryContainer
T.selectBackground=T.surface
Library.Theme=T
Library.RGB=RGB
local function ResolveColors(theme,overrides,extraDefaults,buffers)
 if (not buffers or rawget(theme,"modalScrim")) and (not overrides or overrides.modalScrim==nil) and (not extraDefaults or extraDefaults.modalScrim==nil) and theme.modalScrimAlpha~=T.modalScrimAlpha then theme.modalScrim=RGBA(0,0,0,theme.modalScrimAlpha,Buffer(buffers,"modalScrim")) end
 if (not buffers or rawget(theme,"selected") or rawget(theme,"secondaryContainer") or rawget(theme,"primary") or rawget(theme,"surfaceLow"))
  and not (overrides and overrides.selected or extraDefaults and extraDefaults.selected) then
  if overrides and overrides.secondaryContainer or extraDefaults and extraDefaults.secondaryContainer then theme.selected=theme.secondaryContainer
  elseif theme.primary~=T.primary or theme.surfaceLow~=T.surfaceLow then theme.selected=SelectedColor(theme,Buffer(buffers,"selected")) end
 end
 if (not buffers or rawget(theme,"selectedText") or rawget(theme,"onSecondaryContainer") or rawget(theme,"text"))
  and not (overrides and overrides.selectedText or extraDefaults and extraDefaults.selectedText) then
  theme.selectedText=(overrides and overrides.onSecondaryContainer or extraDefaults and extraDefaults.onSecondaryContainer) and theme.onSecondaryContainer or theme.text
 end
 for key,source in pairs(colorStates) do
  local dirty
  if buffers then dirty=rawget(theme,key) or rawget(theme,source[1]) or rawget(theme,source[2])
  else dirty=theme[source[1]]~=T[source[1]] or theme[source[2]]~=T[source[2]] or source[4] and theme[source[4]]~=T[source[4]] end
  if dirty and (not overrides or overrides[key]==nil) and (not extraDefaults or extraDefaults[key]==nil) then
   theme[key]=StateColor(theme,source,Buffer(buffers,key))
  end
 end
 for key,source in pairs(colorAliases) do
  if (not buffers or rawget(theme,key) or rawget(theme,source)) and (not overrides or overrides[key]==nil) and (not extraDefaults or extraDefaults[key]==nil) then theme[key]=theme[source] end
 end
 if (not buffers or rawget(theme,"inputSurface") or rawget(theme,"field") or rawget(theme,"surfaceHigh"))
  and not (overrides and overrides.inputSurface or extraDefaults and extraDefaults.inputSurface) then
  local custom=overrides and (overrides.field or overrides.surfaceHigh) or extraDefaults and (extraDefaults.field or extraDefaults.surfaceHigh)
  theme.inputSurface=custom and theme.field or T.inputSurface
 end
end
local defaultMeta={__index=T}
function Library._DefaultTheme()
 return setmetatable({},defaultMeta)
end
function Library._ExposeTheme(theme)
 local meta=getmetatable(theme)
 if meta==defaultMeta or meta and meta.defaults then
  for key in pairs(T) do if rawget(theme,key)==nil then theme[key]=theme[key] end end
  if meta==defaultMeta then setmetatable(theme,paletteMeta) else meta.defaults=nil end
 end
 return theme
end
function Library.ResolveTheme(overrides,extraDefaults)
 local theme=setmetatable({},paletteMeta)
 for key,value in pairs(T) do theme[key]=value end
 if overrides==nil and extraDefaults==nil then return theme end
 for key,value in pairs(extraDefaults or {}) do theme[key]=value end
 for key,value in pairs(overrides or {}) do theme[key]=value end
 for key,value in pairs(theme) do if type(value)=="table" and #value==3 then theme[key]={value[1],value[2],value[3],1} end end
 for canonical,group in pairs(TypographyAliases) do
  local value
  for layer=1,2 do
   local source=layer==1 and overrides or extraDefaults
   if source then
    value=source[canonical]
    if value==nil then for _,alias in ipairs(group.aliases) do if source[alias]~=nil then value=source[alias];break end end end
    if value~=nil then break end
   end
  end
  theme[canonical]=value or T[canonical]
  for _,alias in ipairs(group.aliases) do theme[alias]=theme[canonical] end
 end
 for key,source in pairs(typography) do if (not overrides or overrides[key]==nil) and (not extraDefaults or extraDefaults[key]==nil) then theme[key]=theme[source] end end
 ResolveColors(theme,overrides,extraDefaults)
 return theme
end
local function Kind(value) return type(value)=="table" and "color" or type(value) end
local function CopyArray(value) return value and {unpack(value)} or nil end
Library._BuiltinTheme=Library.ResolveTheme
local paletteColors={surface=true,surfaceLow=true,surfaceContainer=true,surfaceHigh=true,secondaryContainer=true,outline=true,outlineVariant=true,transparent=true,floatingSurface=true}
local textColors={selectedText=true,text=true,muted=true,dim=true,disabled=true,onPrimary=true,onPrimaryContainer=true,onSecondaryContainer=true}
local function Field(key,value,validation)
 local field=validation or {key=key,type=Kind(value),default=type(value)=="table" and CopyArray(value) or value}
 if validation then field.type=Kind(value);field.min,field.max,field.exclusiveMin,field.unit=nil,nil,nil,nil end
 if field.type=="number" then
  if key~="tableLineHeight" and (key:match("^font%d+$") or key:match("^line%d+$") or key:match("FontSize$") or key:match("LineHeight$") or key:match("Font$") or key:match("Line$") or key=="bodySize" or key=="metaSize" or key=="titleSize" or key=="headingSize" or key=="compactSize" or key=="listTitleSize" or key=="listMetaSize") then field.min=0;field.exclusiveMin=true;field.unit=(key:match("^line%d+$") or key:match("LineHeight$") or key:match("Line$")) and "line" or "font"
  elseif key=="iconRadius" then field.min,field.max=0,.5
  elseif key:match("Alpha$") or key:match("Tint$") then field.min,field.max=0,1
  elseif not key:match("Delta$") and (key:match("[Ww]idth%d*$") or key:match("[Hh]eight%d*$") or key:match("[Rr]adius%d*$") or key:match("[Ss]ize%d*$") or key:match("[Ii]nset%d*$") or key:match("Padding%d*$") or key:match("Gap%d*$") or key:match("Extent%d*$") or key:match("Reserve%d*$") or key:match("Thickness%d*$")) then field.min=0
  elseif key:match("Period$") then field.min=0;field.exclusiveMin=true
  elseif key:match("Duration$") then field.min=0 end
  -- These heights are also row strides and divisors in virtualized lists.
  if key=="glowIntensity" then field.min,field.max=0,1
  elseif key=="glowSpeed" then field.min=0
  elseif key=="glowDuration" or key=="glowPulseDuration" then field.min,field.exclusiveMin=0,true end
  if key=="listRowHeight" or key=="menuRowHeight" or key=="collectionRowHeight" then field.min=0;field.exclusiveMin=true end
 end
 if validation then return field end
 if field.type=="color" then
  field.group=paletteColors[key] and "palette" or textColors[key] and "text" or (colorStates[key] or key:match("Hover$") or key:match("Pressed$") or key=="rowAlternate" or key=="rowHover" or key=="pressed" or key=="modalScrim") and "state" or "semantic"
  field.aliasOf=colorAliases[key]
  if colorStates[key] then local source=colorStates[key];field.derivedFrom={source[1],source[2]};if source[4] then field.derivedFrom[3]=source[4] end;field.overlay=source[3] end
  if key=="modalScrim" then field.derivedFrom={"modalScrimAlpha"} end
  if field.aliasOf then local source=field.aliasOf;field.group=paletteColors[source] and "palette" or textColors[source] and "text" or (colorStates[source] or source=="rowHover") and "state" or "semantic" end
 end
 for canonical,group in pairs(TypographyAliases) do
  local matches=canonical==key
  if not matches then for _,alias in ipairs(group.aliases) do if alias==key then matches=true;break end end end
  if matches then field.role,field.canonical,field.representative=group.role,canonical,group.representative;field.aliases=CopyArray(group.aliases);if key~=canonical then field.aliasOf=canonical end;break end
 end
 if typography[key] then field.aliasOf=typography[key];field.independent=true end
 if key=="actionHoverAlpha" or key=="actionPressedAlpha" or key=="selectedPressAlpha" then field.group="state" end
 field.category=key:match("^glow") and "glow" or field.type=="color" and "color"
  or (field.unit or key=="font" or key=="fontSizeDelta" or key=="lineHeightDelta") and "typography"
  or key:match("[Rr]adius") and "radius" or (key:match("[Bb]order") or key=="fieldRing" or key:match("Stroke$")) and "border"
  or (key:match("[Ss]hadow") or key:match("Level$") or key:match("Strata$")) and "elevation"
  or (key:match("Duration$") or key:match("Period$") or key:match("^waiting") or key:match("^busy")) and "motion"
  or (key:match("Alpha$") or key:match("Tint$")) and "color" or "spacing"
 return field
end
function Library:GetThemeField(key,extraDefaults)
 local value=extraDefaults and extraDefaults[key];if value==nil then value=T[key] end
 if value==nil then return nil end
 return Field(key,value)
end
function Library.Context:GetThemeField(key) return Library:GetThemeField(key,self.themeDefaults) end
function Library:GetThemeSchema(extraDefaults)
 local schema={}
 for key,value in pairs(T) do schema[key]=Field(key,value) end
 for family in pairs(ramps) do for _,level in ipairs(levels) do
  local key=family..level;local field=Field(key,T[key])
  field.group,field.family,field.level="palette",family,level;schema[key]=field
 end end
 for key,value in pairs(extraDefaults or {}) do schema[key]=Field(key,value) end
 return schema
end
function Library:GetTypographySchema(extraDefaults)
 local schema,result=self:GetThemeSchema(extraDefaults),{}
 for role,style in pairs(TextStyles) do result[role]={fontSize=schema[style.fontSize],lineHeight=schema[style.lineHeight]} end
 return result
end
function Library:GetColorSchema(extraDefaults)
 local result={}
 for key,field in pairs(self:GetThemeSchema(extraDefaults)) do if field.type=="color" then result[key]=field end end
 return result
end
local textUnits
local function TextUnits()
 if textUnits then return textUnits end
 local result,field={},{}
 for key,value in pairs(T) do
  Field(key,value,field)
  if field.unit then result[key]=field.unit end
 end
 textUnits=result
 return result
end
local function InvalidColor(value,key)
 if type(value)~="table" or #value<3 or #value>4 then return "invalid color token: "..key end
 for i=1,#value do if type(value[i])~="number" or value[i]~=value[i] or value[i]<0 or value[i]>1 then return "invalid color channel: "..key end end
end
function Library:ValidateTheme(values,extraDefaults)
 if type(values)~="table" then return false,"theme must be a table" end
 local field={}
 for key,value in pairs(values) do
  local default=extraDefaults and extraDefaults[key];if default==nil then default=T[key] end
  if default==nil then return false,"unknown theme token: "..tostring(key) end
  Field(key,default,field)
  if field.type=="color" then
   local reason=InvalidColor(value,key);if reason then return false,reason end
  elseif type(value)~=field.type or field.type=="number" and (value~=value or value==math.huge or value==-math.huge) then return false,"invalid "..field.type.." token: "..key
  elseif field.type=="number" and (field.min and (value<field.min or field.exclusiveMin and value==field.min) or field.max and value>field.max) then return false,"out-of-range token: "..key end
 end
 local resolved=self.ResolveTheme(values,extraDefaults)
 local units=TextUnits()
 for key,value in pairs(resolved) do
  local unit=units[key]
  if type(T[key])~=type(value) then Field(key,value,field);unit=field.unit end
  if unit then
   local delta=unit=="font" and resolved.fontSizeDelta or resolved.lineHeightDelta
   if value+delta<=0 then return false,"effective text size must be positive: "..key end
  end
 end
 return true,nil,resolved
end

-- Independent numeric fields need no typography/alias expansion. Reuse the
-- very same bounds as full validation. Custom resolvers always take the full path.
local validate=Library.ValidateTheme
local scalarField={}
function Library._IndependentNumber(ui,key,value)
 if Library.ValidateTheme~=validate or Library.ResolveTheme~=Library._BuiltinTheme or type(T[key])~="number"
   or key=="fontSizeDelta" or key=="lineHeightDelta" or key=="media" then return end
 local field=Field(key,T[key],scalarField)
 if field.unit then return end
 if value==false then
  value=ui.options.theme and ui.options.theme[key] or ui.themeDefaults[key] or T[key]
 end
 if type(value)~="number" or value~=value or value==math.huge or value==-math.huge then error("invalid number token: "..key,3) end
 if field.min and (value<field.min or field.exclusiveMin and value==field.min) or field.max and value>field.max then error("out-of-range token: "..key,3) end
 return value
end
-- Instant color updates are opt-in. Keep stable private RGBA references so
-- captured widget colors, animation destinations and slot baselines stay valid.
-- The reverse index only includes objects painted with a live theme token.
-- Contexts created by an earlier embed keep their original SetColors closure.
-- Bridge the private pre-20103 index only on mixed loads.
local registry=rawget(Library,"_colorRegistry")
if not registry then
 registry={legacy=rawget(Library,"_TrackColor"),live=rawget(Library,"_IsLiveColor")}
 Library._colorRegistry=registry
end
local buckets,painted=registry.buckets,registry.painted
local function Track(target,color,writer)
 if not buckets then return end
 local previous=painted[target]
 local bucket=buckets[color]
 if previous and previous~=color then buckets[previous][target]=nil end
 if bucket then
  if bucket.__mode then bucket=setmetatable({},bucket);buckets[color]=bucket end
  bucket[target]=writer
  painted[target]=color
 elseif previous then painted[target]=nil end
end
if registry.legacy then
 local previous,current=registry.legacy,Track
 Track=function(target,color,writer)
  previous(target,color,writer)
  current(target,color,writer)
 end
end
Library._TrackColor=Track
function Library._PaintedColor(target) return painted and painted[target] end
function Library._IsLiveColor(color) return buckets and buckets[color]~=nil or registry.live and registry.live(color) end
local function PrivateColor(value,owner)
 local color={value[1],value[2],value[3],value[4] or 1}
 buckets[color]=owner
 return color
end
local function LivePalette(theme,key)
 local meta=getmetatable(theme)
 local value=meta.defaults and T[key] or Palette(nil,key)
 if type(value)=="table" then
  value=PrivateColor(value,meta.owner)
  rawset(theme,key,value)
 end
 return value
end
function Library._EnableColors(context)
 if not buckets then
  buckets=setmetatable({},{__mode="k"})
  painted=setmetatable({},{__mode="k"})
  registry.buckets,registry.painted=buckets,painted
 end
 local theme=context._tokens
 local owner={__mode="k"}
 for key,value in pairs(theme) do if type(value)=="table" then theme[key]=PrivateColor(value,owner) end end
 setmetatable(theme,{__index=LivePalette,owner=owner,defaults=getmetatable(theme)==defaultMeta})
 context._liveColors={}
end
function Library.Context:BindColor(target,key,writer)
 if not self._liveColors then error("BindColor requires liveColors=true",2) end
 local value=self._tokens[key]
 if not target or type(value)~="table" or type(writer)~="function" then error("invalid color binding",2) end
 writer(target,value)
 Track(target,value,writer)
 return target
end
function Library.Context:UnbindColor(target) Track(target,nil) end
local function DetachColor(context,target)
 if context._materials and target._lycheeSkin then context:UnbindMaterials(target) end
 if context._tokenLive then context:_DropTokens(target) end
 if not context._liveColors then return end
 local owner=getmetatable(context._tokens).owner
 local color=painted[target]
 local bucket=buckets[color]
 if bucket and getmetatable(bucket)==owner then
  painted[target],bucket[target]=nil,nil
 end
end
local function DetachRegions(owner,...)
 for i=1,select("#",...) do DetachColor(owner,(select(i,...))) end
end
local function DetachFrames(owner,...)
 for i=1,select("#",...) do
  local f=select(i,...)
  DetachColor(owner,f)
  if f._lycheeBorder then DetachColor(owner,f._lycheeBorder) end
  if f._lycheeVisuals then
   for _,v in ipairs(f._lycheeVisuals) do DetachColor(owner,v) end
  end
  if f.GetRegions then DetachRegions(owner,f:GetRegions()) end
  if f.GetChildren then DetachFrames(owner,f:GetChildren()) end
 end
end
function Library.Context:_ReleaseColors(host)
 if self._liveColors or self._materials or self._tokenLive then DetachFrames(self,host) end
end
local function Repaint(context,changed)
 local writes=0
 for i=1,#changed do
  local color=changed[i]
  local bucket=buckets[color]
  if not bucket.__mode then for target,writer in pairs(bucket) do
   if type(writer)=="string" then
    if writer=="SetVertexColor" then
     target:SetVertexColor(unpack(color))
     if context.C.FixedValue and target._lycheeFixedRecords then
      local alpha=context.C.FixedValue(target,"alpha")
      if alpha~=nil then target:SetAlpha(alpha) end
     end
    else target[writer](target,unpack(color)) end
   else writer(target,color) end
   writes=writes+1
  end end
 end
 return writes
end
local function LiveWork(context)
 local overrides=context.options.theme
 if overrides then setmetatable(context._liveColors,{__index=overrides}) end
 local work={colors=setmetatable({},{__index=context._tokens}),buffers={},changed={}}
 context._colorWork=work
 return work
end
local function Different(a,b)
 return a[1]~=b[1] or a[2]~=b[2] or a[3]~=b[3] or a[4]~=(b[4] or 1)
end
local function ApplyColors(self,changes,forced)
 local active=self._liveColors
 if not active or type(changes)~="table" then error("SetColors requires liveColors=true and a color map",2) end
 if self._recoloring then error("recursive color update",2) end
 local theme,pending=self._tokens,forced~=nil
 for key,value in pairs(changes) do
  local color=theme[key]
  if type(color)~="table" then error("invalid color override: "..tostring(key),2) end
  if value==false then
   if rawget(active,key) then pending=true end
  else
   local reason=InvalidColor(value,key)
   if reason then error(reason,2) end
   if not rawget(active,key) or Different(color,value) then pending=true end
  end
 end
 if not pending then return 0,0 end
 local work=self._colorWork or LiveWork(self)
 local colors,buffers,changed=work.colors,work.buffers,work.changed
 local defaults=self.themeDefaults
 for key,value in pairs(changes) do
  active[key]=value and true or nil
  local source=value or active[key] or defaults[key] or T[key]
  colors[key]=RGBA(source[1],source[2],source[3],source[4] or 1,Buffer(buffers,key))
 end
 if forced then
  for key,source in pairs(colorStates) do
   if forced[source[2]] or source[4] and forced[source[4]] then colors[key]=colors[key] or theme[key] end
  end
  if forced.modalScrimAlpha and not active.modalScrim and not defaults.modalScrim then colors.modalScrim=T.modalScrim end
 end
 ResolveColors(colors,active,defaults,buffers)
 local n=0
 for key,value in pairs(colors) do
  local color=theme[key]
  if Different(color,value) then
   color[1],color[2],color[3],color[4],color._hex=value[1],value[2],value[3],value[4] or 1,nil
   n=n+1;changed[n]=color
  end
  colors[key]=nil
 end
 if n==0 then return 0,0 end
 self._recoloring=true
 Library._paletteEpoch=(Library._paletteEpoch or 0)+1
 local success,writes=pcall(Repaint,self,changed)
 self._recoloring=nil
 for i=1,n do changed[i]=nil end
 if not success then error(writes,0) end
 return writes,n
end
Library._ApplyColors=ApplyColors
function Library.Context:SetColors(changes) return ApplyColors(self,changes) end
function Library.Context:ResetColors()
 local clear={}
 for k in pairs(self._liveColors or {}) do clear[k]=false end
 return self:SetColors(clear)
end
local Track=Library._TrackColor
local function SolidColor(texture,value)
 if texture._skinSolid then texture._skinSolid=value end
 if texture._lycheeMaterial then return Library._MaterialColor(texture,value,true) end
 texture:SetColorTexture(unpack(value))
 Track(texture,value,"SetColorTexture")
end
local function VertexColor(texture,value)
 if texture._lycheeMaterial then return Library._MaterialColor(texture,value,false) end
 texture:SetVertexColor(unpack(value))
 Track(texture,value,"SetVertexColor")
end
Library._SolidColor,Library._VertexColor=SolidColor,VertexColor
