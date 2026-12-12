local M=require('../dist/MiniDex')
local C=M.ClassicMetrics
local n=0
local function check(v,msg) assert(v,msg);n+=1 end
check(C.row==22 and C.icon==16,'compact metrics')
local a,b,c=C.tree(0,false);check(a==3 and b==19 and c==39,'root geometry')
a,b,c=C.tree(3,false);check(a==48 and b==64 and c==84,'nested indentation')
a,b,c=C.tree(9,true);check(a==3 and c==39,'flat search geometry')
local p=C.plan(853,384,'Explorer',false,false,false);check(p.mode=='dock' and p.right==332 and p.area==366,'phone dock')
p=C.plan(853,384,'Editor',false,true,false);check(p.mode=='dual','editor on demand')
p=C.plan(853,384,'Editor',false,true,true);check(p.mode=='triple','three panels explicit')
p=C.plan(853,384,'Explorer',false,false,true);check(p.mode=='dockSplit','property dock')
p=C.plan(384,853,'Explorer',false,false,false);check(p.mode=='single','portrait')
p=C.plan(853,384,'Explorer',true,true,true);check(p.mode=='single','maximize')
p=C.plan(853,384,'Explorer',false,false,false,99999);check(p.right<=853*.62,'bounded divider')
p=C.plan(0,0,'Explorer',false,false,false);check(p.area>=1,'initial zero viewport')
check(tonumber(M.Config.Version:match('^%d+'))>=9,'release version')
print('PASS '..n..' V9 checks')
