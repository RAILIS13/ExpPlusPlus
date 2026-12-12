local M=require('../dist/MiniDex')
local n=0
local function check(v,msg) assert(v,msg);n+=1 end
local src=[=[local v_u_1 = game:GetService("TextService")
local v2 = script.Parent
local v3 = v2:WaitForChild("Base")
local function test()
    return v_u_1, v3
end
return test]=]
local out,info=M.Renamer.run(src)
check(info.changed==3,'three names')
check(out:find('local TextService',1,true)~=nil,'service')
check(out:find('return TextService, Base',1,true)~=nil,'closure')
local x,r=M.Renamer.run('local v1 = script.Parent\nlocal function f(v1) return v1 end\nreturn v1')
check(r.changed==0,'shadow parameter')
x,r=M.Renamer.run('local v1 = script.Parent\nlocal x,\n v1 = 1,2\nreturn v1')
check(r.changed==0,'multiline shadow')
x,r=M.Renamer.run('local v1 = script.Parent\nlocal function f() return "v1", v1.Name end\nreturn f -- v1')
check(r.changed==1 and x:find('"v1"',1,true) and x:find('-- v1',1,true),'string and comment')
x,r=M.Renamer.run('local v1 = script.Parent\nreturn {v1 = 1}')
check(r.changed==0,'ambiguous field')
x,r=M.Renamer.run('local v1 = script.Parent\nreturn `v1 {v1}`')
check(r.changed==0,'interpolation fallback')
x,r=M.Renamer.run('local v1 = script.Parent\nlocal RootGui = 1\nreturn v1,RootGui')
check(r.changed==1 and x:find('RootGui2',1,true),'collision')
local decoded,meta=M.Bytecode.hex("0e0300000135030000010a00054100000005000000050101002102000116020200020200000000000010400200000000000014400001000000000000")
check(meta.version==14 and decoded:find('r0 + r1',1,true),'real bytecode')
local f=assert(loadstring(decoded));check(f()==9,'decoded result')
check(not pcall(M.Bytecode.hex,'00'),'reject invalid')
print('PASS '..n..' checks')
