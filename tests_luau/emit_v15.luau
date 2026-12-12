local M=require('../dist/MiniDex')
local source=[=[local v1 = string.pack("I4",2)
local v2 = string.unpack("I4",v1)
local v3 = buffer.readi16(data,0)
return v1,v2,v3
]=]
local result=M.Pipeline.rename(source)
print(result)
