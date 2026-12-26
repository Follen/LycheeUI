local _,ns=...
local Library=ns.LycheeUILoad
if not Library then return end

-- Built-ins share one integer directory. Only a Context registering its own
-- artwork needs a private lookup table. Never write addon names to the library.
local Context,ids=Library.Context,ns.LycheeSprites
ns.LycheeSprites=nil
local columns,rows=Library.SpriteColumns,Library.SpriteRows
local perSheet=columns*rows
local mono=setmetatable({},{__index=function(cache,name)
 if type(name)=="string" and name:sub(1,5)=="mono-" then
  local base=rawget(ids,name:sub(6))
  if base then cache[name]=base+perSheet;return base+perSheet end
 end
end})
setmetatable(ids,{__index=mono})
ns.LycheeCatalogs.SpriteIds=function()
 local directory={}
 for name,id in pairs(ids) do directory[name],directory["mono-"..name]=id,id+perSheet end
 return directory
end
local inherit={__index=ids}
Context._spriteIds=ids
local function Sheet(ctx,file)
 local paths=ctx._sheetPaths
 if not paths then paths={};ctx._sheetPaths=paths end
 local path=paths[file]
 if not path then path=ctx._tokens.media..file;paths[file]=path end
 return path
end
local function Region(id,ctx)
 if type(id)=="table" then return id[1],id[2],id[3],id[4],id[5],id[6],id[7] end
 local mono=id>perSheet
 local file=mono and "symbols.tga" or "pictograms.tga"
 local cell=mono and id-perSheet-1 or id-1
 local x,y=cell%columns,math.floor(cell/columns)
 return ctx and Sheet(ctx,file) or file,x/columns,(x+1)/columns,y/rows,(y+1)/rows,mono
end
Library._SpriteRegion=Region
function Library:GetSpriteInfo(name)
 local id=ids[name]
 if not id then return nil end
 return Region(id)
end
function Context:GetSpriteInfo(name)
 local id=self._spriteIds[name]
 if not id then return nil end
 return Region(id,self)
end
local function Integer(n,min)
 return type(n)=="number" and n>=min and n%1==0
end
function Context:RegisterAtlas(file,width,height,regions,tintable)
 if not (type(file)=="string" and file~="" or Integer(file,1)) or
    not Integer(width,1) or not Integer(height,1) or type(regions)~="table" or not next(regions) or
    tintable~=nil and type(tintable)~="boolean" then error("invalid atlas definition",2) end
 local directory=self._spriteIds
 local added={}
 for name,rect in pairs(regions) do
  if type(name)~="string" or name=="" or directory[name] then error("invalid or duplicate sprite: "..tostring(name),2) end
  if type(rect)~="table" then error("expected a pixel rectangle: "..name,2) end
  local x,y,w,h=rect[1],rect[2],rect[3],rect[4]
  if not Integer(x,0) or not Integer(y,0) or not Integer(w,1) or not Integer(h,1) or
     x+w>width or y+h>height then error("invalid sprite bounds: "..name,2) end
  added[name]={file,x/width,(x+w)/width,y/height,(y+h)/height,tintable==true,w/h}
 end
 if directory==ids then self._spriteIds=setmetatable(added,inherit)
 else for name,region in pairs(added) do directory[name]=region end end
end
function Context:SetSprite(texture,name,force)
 local id=self._spriteIds[name]
 if not id then error("unknown sprite: "..tostring(name),2) end
 if not force and texture._lycheeSprite==id and texture._lycheeMedia==self._tokens.media then return false end
 local path,u,r,v,b=Region(id,self)
 if texture._lycheeMaterial then Library._MaterialImage(texture,path,u,r,v,b);texture._lycheeSheet=path
 else
  if force or texture._lycheeSheet~=path then texture:SetTexture(path);texture._lycheeSheet=path end
  texture:SetTexCoord(u,r,v,b)
 end
 texture._lycheeSprite,texture._lycheeMedia=id,self._tokens.media
 return true
end
function Context:GetArcSheet()
 return Sheet(self,"arcs.tga")
end
