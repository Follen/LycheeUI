local S=dofile("tests/stubs.lua");S.Install()
local N=getmetatable(UIParent)
local function store4(t,x,y,z,w) t[1],t[2],t[3],t[4]=x,y,z,w;return t end
function N:SetColorTexture(r,g,b,a) self.fill=store4(self.fill or {},r,g,b,a) end
function N:SetTextColor(r,g,b,a) self.color=store4(self.color or {},r,g,b,a) end
function N:SetVertexColor(r,g,b,a) self.vertex=store4(self.vertex or {},r,g,b,a or 1);self.alpha=a or 1 end
function N:SetHitRectInsets(l,r,t,b) self.hitRect=store4(self.hitRect or {},l,r,t,b) end
function N:SetTexCoord(l,r,t,b,e,f,g,h)
 local a=store4(self.texCoords or {},l,r,t,b)
 a[5],a[6],a[7],a[8]=e,f,g,h;self.texCoords=a
end
function N:SetPoint(k,a,b,c,d)
 local points=self.points
 for i=1,#points do
  local p=points[i]
  if p[1]==k then p[2],p[3],p[4],p[5]=a,b,c,d;return end
 end
 points[#points+1]={k,a,b,c,d}
end
local function heap()
 collectgarbage("collect");collectgarbage("collect")
 return collectgarbage("count")
end
return S,N,heap
