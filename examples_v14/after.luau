local screenRay = obj:ScreenPointToRay(0, 0)
local guid = obj:GenerateGUID(false)
local noise2 = math.noise(0)
local screenRay2 = obj:ScreenPointToRay(10, 10)
local screenPoint = obj:WorldToScreenPoint(position)
return screenRay,guid,noise2,screenRay2,screenPoint
