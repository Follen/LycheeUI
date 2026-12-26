local _,G=...
G.Start()
if SlashCmdList then
 SLASH_LYCHEEUIGALLERY1="/lycheegallery"
 SlashCmdList.LYCHEEUIGALLERY=function(page)
  if page=="" then page=G.current.id end
  G.Show(page)
 end
end
