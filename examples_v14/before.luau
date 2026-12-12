local v1 = obj:ScreenPointToRay(0, 0)
local v2 = obj:GenerateGUID(false)
local v3 = math.noise(0)
local v4 = obj:ScreenPointToRay(10, 10)
local v5 = obj:WorldToScreenPoint(position)
return v1,v2,v3,v4,v5
