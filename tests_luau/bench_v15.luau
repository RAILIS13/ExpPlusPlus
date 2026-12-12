local M=require('../dist/MiniDex')
local records={}
for i=1,20000 do records[i]={name='Item '..i,path='Workspace.Room.Item '..i,class=i%4==0 and 'Part' or 'Folder',object={},depth=0} end
local query='class:part name:item*0'
local function old()
    local count=0
    for _,r in ipairs(records) do if M.Query.matches(r,query) then count+=1 end end
    return count
end
local function new()
    local count=0;local q=assert(M.Query.compile(query))
    for _,r in ipairs(records) do if M.Query.test(r,q) then count+=1 end end
    return count
end
local function bench(fn)
    local t=os.clock();local c
    for _=1,10 do c=fn() end
    return (os.clock()-t)*100,c
end
assert(old()==new())
local a,c=bench(old);local b,d=bench(new)
print(string.format('Synthetic 20000 rows, 10 repetitions, mean ms: per-row compile %.3f; precompiled %.3f; matches %d/%d; ratio %.2fx',a,b,c,d,a/b))
local source=string.rep('local item = 10\n',10000)
local t=os.clock();local f=M.FindIndex.build(source,'item');local elapsed=(os.clock()-t)*1000
assert(#f.matches==5000 and f.limited)
print(string.format('Synthetic %d-byte document: indexed %d matches (capped), %.3f ms',#source,#f.matches,elapsed))
