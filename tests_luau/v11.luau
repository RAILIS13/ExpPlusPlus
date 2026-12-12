local M=require("../dist/MiniDex")
local fn="0e030306646f75626c650576616c756506726573756c7400023303010000080003050200002301000216010200010200000000000000400001010118000000020000000101020003000000810246030000010a000641000000130000000601000005020000150102021601020001020000000000003540010001000118000003000001010000000102010206000305060100000e01"
local mod="0e03040361646401610162066d6f64756c650002280302000008000221020001160202000000010101180000020000000102020002000300020100000144020000010a000741000000130000003501000000000000100001bf000000001601020001030101000100011800000300010001010000000102010207000404070100001501"
local cap="0e03020576616c75650161000229030101000000030902000021010002160102000000020001180000000200000001010200030001010034020000010a0005410000003f0002001301000046000000160102000001000100011800000100000100000001010102050000000d01"
local tail="0e030206646f75626c650576616c756500023303010000080003050200002301000216010200010200000000000000400001010118000000020000000101020003000000810241030000010200064100000013000000060100000502000015010200160100000102000000000000354001000100011800000300000001000000010101020600000001"
local multiple="0e03030676616c75657301610162000235020000000800030500000005010100160003000202000000000000084002000000000000104000010101180000000200000000000041040000010a00064100000013000000060100001501010321030102160302000001000100011800000300010001000000010301020600020406010304060200000e01"
local n=0
local function check(v,m) assert(v,m);n+=1 end
local function has(s,v) return s:find(v,1,true)~=nil end
local src,meta=M.Bytecode.hex(fn)
check(meta.prototypes==2,'multiple prototypes')
check(assert(loadstring(src))()==42,'function behavior')
local modsrc=M.Bytecode.hex(mod)
check(assert(loadstring(modsrc))().add(3,4)==7,'module behavior')
local asm,info=M.Bytecode.hex(cap,'inspect')
check(info.prototypes==2 and has(asm,'upvalues=1'),'capture diagnostics')
check(not pcall(M.Bytecode.hex,cap),'reject capture source')
local g,stats=M.Bytecode.hex(fn,'graph');check(stats.prototypes==2 and has(g,'Prototype 0'),'multi graph')
check(has(M.Bytecode.hex(fn,'inspect'),'Debug local'),'debug metadata')
check(not pcall(M.Bytecode.hex,fn:sub(1,-3),'inspect'),'truncated input')
local samples={
 {[[local v1,v2 = string.find("abc","b")
return v1,v2]],'matchStart','matchEnd'},
 {[[local function f(v1)
 return v1:GetChildren()
end
return f]],'container'},
 {[[for v1,v2 in ipairs({1,2}) do
 print(v1,v2)
end]],'index','item'},
 {[[local v1 = workspace.CurrentCamera.FieldOfView
return v1]],'fieldOfView'},
 {[[signal.InputBegan:Connect(function(v1,v2)
 print(v1,v2)
end)]],'input','gameProcessed'},
 {[[for v1=1,3 do
 print(v1)
end]],'index'},
 {[[local v1,v2=pcall(function() return 1 end)
return v1,v2]],'success','result'},
}
for i,s in ipairs(samples) do local out,r=M.Pipeline.rename(s[1]);check(r.changed>=#s-1,'rename count '..i);for j=2,#s do check(has(out,s[j]),'name '..i) end;check(M.SyntaxGuard.check(out)==true,'valid '..i) end
local _,r=M.Pipeline.rename('local v1 = 1\nlocal function f(v1) return v1 end\nreturn v1');check(r.changed==0,'shadow preserved')
local _,r2=M.Pipeline.rename('for v1=1,3 do print(v1) end\nreturn v1');check(r2.changed==0,'outside loop preserved')
check(assert(loadstring((M.Bytecode.hex(tail))))()==42,'tail return')
check(assert(loadstring((M.Bytecode.hex(multiple))))()==7,'multiple results')
check(has(M.ScriptContext.classify('ModuleScript','','ServerStorage.Modules.Test'),'Server-only'),'private module context')
check(has(M.ScriptContext.classify('ModuleScript','','ReplicatedStorage.Test'),'caller'),'shared module context')
check(has(M.ScriptContext.classify('Script','Client','ReplicatedStorage.Test'),'Client RunContext'),'client context')
check(has(M.ScriptContext.classify('Script','Server','Workspace.Test'),'Server RunContext'),'server context')
print('PASS '..n..' V11 checks')
