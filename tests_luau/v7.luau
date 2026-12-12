local M=require('../dist/MiniDex')
local n=0
local function check(x,msg) assert(x,msg);n+=1 end
local schema=M.PropertyCatalog.schema('Part');local by={}
for _,p in ipairs(schema) do by[p[1]]=p end
check(by.Name~=nil,'inherited name')
check(by.Anchored and by.Anchored[4],'anchored public writable')
check(by.Position and by.Size and by.Color,'base part property coverage')
check(by.ClassName and not by.ClassName[4],'readonly class')
local sc=M.PropertyCatalog.schema('LocalScript');local hasSource=false
for _,p in ipairs(sc) do if p[1]=='Source' then hasSource=true end end
check(not hasSource,'no protected source schema')
local count,props=0,0;for _,x in pairs(M.PropertySchema) do count+=1;props+=#x[2] end
check(count==648 and props==2381,'schema inventory')
check(M.IconAtlas.indices.LocalScript==144 and M.IconAtlas.indices.ModuleScript==155,'script atlas coords')
local a,b=M.VirtualList.window(10000,3000,300,30);check(a==99 and b==112,'bounded row range')
a,b=M.VirtualList.window(0,0,300,30);check(a==1 and b==0,'empty viewport')
a,b=M.VirtualList.window(5,1000,300,30);check(a==1 and b==5,'out of range viewport clamps to valid scroll')
local r={name='Controller',class='ModuleScript',path='Root.Modules.Controller'}
check(M.Query.matches(r,'class:modulescript name:control'),'compound query')
check(not M.Query.matches(r,'class:localscript'),'class query')
check(M.Query.matches(r,'path:modules !camera'),'negative query')
check(not M.Query.matches(r,'!controller'),'excluded name')
local ok,v=M.ValueParser.parse('false',true);check(ok and v==false,'bool parse')
ok,v=M.ValueParser.parse('2.5',0);check(ok and v==2.5,'number parse')
check(not M.ValueParser.parse('garbage',0),'invalid number')
check(not M.ValueParser.parse('maybe',true),'invalid bool')
local outline=M.Outline.scan('local function Init() end\nfunction M:Start() end\nlocal a=function() end\n-- function Ignore() end')
check(#outline==3 and outline[1].name=='Init','outline names')
check(outline[2].name=='M:Start' and outline[2].line==2,'method line')
check(outline[3].name=='a','assigned function')
print('PASS '..n..' V7 checks')
