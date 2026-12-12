-- A bounded declarative scene language. No Lua evaluation, game access or remote calls.
local P={MaxText=32000,MaxLines=300,MaxParts=200}
local function fail(line,msg) return nil,{line=line,message=msg} end
local function num(v,lo,hi)
    local n=tonumber(v);if not n or n~=n or n<lo or n>hi then return nil end;return n
end
local function nameOk(s) return type(s)=='string' and #s<=40 and s:match('^[%a_][%w_]*$')~=nil end
function P.parse(source)
    if type(source)~='string' or #source>P.MaxText then return fail(1,'Scene text exceeds limit') end
    local plan={parts={},messages={}};local map={};local count=0;local line=0
    for raw in (source..'\n'):gmatch('(.-)\n') do
        line+=1;if line>P.MaxLines then return fail(line,'Too many lines') end
        local text=raw:match('^%s*(.-)%s*$')
        if text~='' and text:sub(1,2)~='--' then
            local a={};for word in text:gmatch('%S+') do a[#a+1]=word end
            local op,id=a[1],a[2]
            if op=='print' then
                local msg=text:match('^print%s+(.+)$');if not msg or #msg>300 then return fail(line,'print requires a message (max 300 bytes)') end
                plan.messages[#plan.messages+1]={line=line,message=msg}
            elseif op=='part' or op=='sphere' or op=='wedge' or op=='cylinder' then
                if #a~=11 or not nameOk(id) then return fail(line,'Expected: '..op..' name x y z sx sy sz r g b') end
                if map[id] then return fail(line,'Duplicate object: '..id) end
                count+=1;if count>P.MaxParts then return fail(line,'Object budget exceeded') end
                local v={};for j=3,11 do
                    local lo,hi=-2048,2048;if j>=6 and j<=8 then lo,hi=.1,128 elseif j>=9 then lo,hi=0,255 end
                    v[j-2]=num(a[j],lo,hi);if not v[j-2] then return fail(line,'Invalid number in argument '..(j-1)) end
                    if j>=9 and v[j-2]%1~=0 then return fail(line,'Color channels must be integers') end
                end
                local part={name=id,shape=op,position={v[1],v[2],v[3]},size={v[4],v[5],v[6]},color={v[7],v[8],v[9]},line=line}
                map[id]=part;plan.parts[#plan.parts+1]=part
            elseif op=='clone' then
                local target=a[3];if #a~=3 or not map[id] or not nameOk(target) or map[target] then return fail(line,'Expected: clone existingName uniqueNewName') end
                count+=1;if count>P.MaxParts then return fail(line,'Object budget exceeded') end
                local copy={};for k,v in pairs(map[id]) do copy[k]=type(v)=='table' and table.clone(v) or v end
                copy.name=target;copy.line=line;map[target]=copy;plan.parts[#plan.parts+1]=copy
            elseif op=='move'  or op=='color' or op=='resize' then
                if #a~=5 or not map[id] then return fail(line,'Expected: '..op..' existingName x y z (or r g b)') end
                local lo,hi=-2048,2048;if op=='color' then lo,hi=0,255 elseif op=='resize' then lo,hi=.1,128 end
                local v={};for j=3,5 do v[j-2]=num(a[j],lo,hi);if not v[j-2] or (op=='color' and v[j-2]%1~=0) then return fail(line,'Invalid '..op..' argument '..(j-1)) end end
                local prop=op=='move' and 'position' or op=='color' and 'color' or 'size';map[id][prop]=v
            elseif op=='rotate' or op=='transparency' or op=='reflectance' or op=='material' then
                if not map[id] then return fail(line,'Unknown object: '..tostring(id)) end
                local p=map[id]
                if op=='rotate' then
                    if #a~=5 then return fail(line,'Expected: rotate name rx ry rz') end
                    local v={};for j=3,5 do v[j-2]=num(a[j],-360,360);if not v[j-2] then return fail(line,'Invalid rotation') end end;p.rotation=v
                elseif op=='material' then
                    local allowed={Plastic=true,SmoothPlastic=true,Wood=true,Concrete=true,Glass=true,Neon=true,Metal=true,Slate=true,Grass=true}
                    if #a~=3 or not allowed[a[3]] then return fail(line,'Unsupported material') end;p.material=a[3]
                else
                    local v=num(a[3],0,1);if #a~=3 or not v then return fail(line,'Expected: '..op..' name value (0..1)') end;p[op]=v
                end
            elseif op=='delete' then
                if #a~=2 or not map[id] then return fail(line,'Expected: delete existingName') end
                for j,p in ipairs(plan.parts) do if p==map[id] then table.remove(plan.parts,j);break end end
                map[id]=nil
            else return fail(line,'Unknown command: '..op) end
        end
    end
    return plan
end
function P.offset(text,line)
    local at=1;for _=2,math.max(1,math.floor(line or 1)) do local n=text:find('\n',at,true);if not n then return #text+1 end;at=n+1 end;return at
end
return P
