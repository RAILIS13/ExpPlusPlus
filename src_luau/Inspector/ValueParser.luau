local V={}
local function nums(text,n)
    local a=string.split(text,',');if #a~=n then return nil end
    for i=1,n do local x=tonumber(a[i]);if not x or x~=x or math.abs(x)==math.huge then return nil end;a[i]=x end
    return a
end
function V.parse(text,old)
    local kind=typeof(old)
    if kind=='string' then return true,text end
    if kind=='boolean' then if text=='true' then return true,true elseif text=='false' then return true,false end
    elseif kind=='number' then local n=tonumber(text);if n and n==n and math.abs(n)<math.huge then return true,n end
    elseif kind=='Vector2' then local a=nums(text,2);if a then return true,Vector2.new(table.unpack(a)) end
    elseif kind=='Vector3' then local a=nums(text,3);if a then return true,Vector3.new(table.unpack(a)) end
    elseif kind=='Color3' then local a=nums(text,3);if a and math.min(table.unpack(a))>=0 and math.max(table.unpack(a))<=255 then return true,Color3.fromRGB(table.unpack(a)) end
    elseif kind=='EnumItem' then local ok,v=pcall(function() return old.EnumType[text:gsub('^Enum%.[^.]+%.','')] end);if ok and typeof(v)=='EnumItem' then return true,v end
    end
    return false,'Unsupported value or invalid format'
end
function V.supports(v)
    return table.find({'string','boolean','number','Vector2','Vector3','Color3','EnumItem'},typeof(v))~=nil
end
return V
