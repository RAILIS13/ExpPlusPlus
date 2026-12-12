local M=require('../dist/MiniDex')
local n=0
local function check(v,msg) assert(v,msg);n+=1 end
local function row(id,depth) return {object=id,depth=depth,name=id,class='Part',path=id} end
local rows={row('root',0),row('A',1),row('child',2),row('B',1),row('leaf',2),row('other',0)}
local v,a=M.Tree.contextRows(rows,{rows[3],rows[5]})
check(#v==5,'all ancestors');check(v[1]==rows[1] and v[5]==rows[5],'preorder');check(a.root and a.A and a.B,'ancestor flags');check(not a.child and not a.leaf,'match flags');check(not a.other,'unrelated root');check(#M.Tree.contextRows(rows,{})==0,'empty match');check(#M.Tree.contextRows(rows,{rows[6]})==1,'root match')
v,a=M.Tree.contextRows(rows,{rows[1],rows[3]});check(#v==3 and not a.root and a.A,'matched root remains primary');check(#M.Tree.contextRows({}, {})==0,'empty records')
local object,remainder=M.Tree.anchor(rows,47,22);check(object=='child' and remainder==3,'anchor capture');check(M.Tree.restoreAnchor({rows[1],rows[3]},object,remainder,22,0)==25,'anchor after removal');check(M.Tree.restoreAnchor({},object,remainder,22,12)==12,'anchor fallback');check(M.Tree.anchor(rows,999,22)==nil,'anchor beyond rows');check(M.Tree.anchor(rows,-5,22)=='root','negative offset')
local cmds={{name='Refresh Explorer'},{name='Explorer'},{name='Explorer settings'},{name='Open document'}}
local r=M.CommandPalette.search(cmds,'explorer');check(#r==3,'palette matches');check(r[1]==cmds[2] and r[2]==cmds[3],'rank exact prefix');check(M.CommandPalette.search(cmds,'explorer refresh')[1]==cmds[1],'token order');check(#M.CommandPalette.search(cmds,'  ')==4,'blank');check(M.CommandPalette.search(cmds,'')[1]==cmds[1],'blank stable');check(#M.CommandPalette.search(cmds,'open xyz')==0,'missing term');check(#M.CommandPalette.search(cmds,'[')==0,'literal query');check(M.CommandPalette.search(cmds,'EXPLORER')[1]==cmds[2],'case')
local deep={};for i=1,20000 do deep[i]=row(tostring(i),i-1) end
local start=os.clock();v,a=M.Tree.contextRows(deep,{deep[#deep]});check(#v==20000 and a['1'] and not a['20000'],'deep iterative tree');print('V16 20k deep hierarchy ms', (os.clock()-start)*1000)
local ok,value=M.CommandPalette.invoke({run=function() return 42 end});check(ok and value==42,'command invocation');ok,value=M.CommandPalette.invoke({run=function() error('test failure') end});check(not ok and tostring(value):find('test failure',1,true)~=nil,'command error isolated');check(not M.CommandPalette.invoke({}),'missing callback')
print('PASS '..n..' V16 checks')
