assert(not _G.CreateFrame and _VERSION=="Lua 5.1")
local foreign=require("alien")
local kernel=foreign.load("kernel32")
local counter,frequency=kernel.QueryPerformanceCounter,kernel.QueryPerformanceFrequency
local result=foreign.buffer(8)
local function read(fn)
 assert(fn(result)==1)
 return result:get(5,"uint")*4294967296+result:get(1,"uint")
end
frequency:types{ret="int",abi="stdcall","pointer"}
counter:types{ret="int",abi="stdcall","pointer"}
local hz=read(frequency)
return function() return read(counter)/hz end,hz
