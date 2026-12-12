local packedBytes = string.pack("I4",2)
local unpackedValue = string.unpack("I4",packedBytes)
local signedValue = buffer.readi16(data,0)
return packedBytes,unpackedValue,signedValue

