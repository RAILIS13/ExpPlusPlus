local M=require('../dist/MiniDex')
local P,D=M.ScenePlan,M.Diagnostics
local n=0
local function check(v,msg) assert(v,msg);n+=1 end
local base='part Floor 0 3 0 32 1 32 105 115 135\nsphere Orb 0 8 0 4 4 4 65 170 255\nwedge Ramp 8 5 0 8 4 8 255 165 60'
local plan=assert(P.parse(base));check(#plan.parts==3,'three shapes');check(plan.parts[2].shape=='sphere','sphere');check(plan.parts[3].shape=='wedge','wedge')
plan=assert(P.parse(base..'\nmove Orb 1 2 3\nresize Orb 2 3 4\ncolor Orb 1 2 3\nprint ready\ndelete Ramp'));check(#plan.parts==2,'delete');check(plan.parts[2].position[3]==3,'move');check(plan.parts[2].size[2]==3,'resize');check(plan.parts[2].color[2]==2,'color');check(plan.messages[1].line==7 and plan.messages[1].message=='ready','print')
local bad={
    {'\ninvalid',2},{'part Floor 0 0 0 1 1 1 0 0 0\npart Floor 0 0 0 1 1 1 0 0 0',2},
    {'move Missing 0 0 0',1},{'delete Missing',1},{'part Bad 0 0 0 -1 1 1 0 0 0',1},
    {'part Bad 0 0 0 1 1 1 0 0 300',1},{'part Bad 0 0 0 1 1 1 0.1 0 0',1},
    {'part Bad 1e99 0 0 1 1 1 0 0 0',1},{'print',1},{'game:GetService("Players")',1},
    {'part .bad 0 0 0 1 1 1 0 0 0',1},{'part Bad 0 0 0 1 1 1 0 0',1},
}
for _,case in ipairs(bad) do local p,e=P.parse(case[1]);check(p==nil and e.line==case[2],'invalid line '..case[1]) end
check(#assert(P.parse('-- comment\n\n')).parts==0,'empty scene')
check(P.offset('a\nb\nc',3)==5,'offset');check(P.offset('a',5)==2,'offset clamp')
check(not P.parse(string.rep('x',P.MaxText+1)),'text cap')
check(not P.parse(string.rep('--x\n',301)),'line cap')
local many={};for i=1,201 do many[i]='part P'..i..' 0 0 0 1 1 1 0 0 0' end;check(not P.parse(table.concat(many,'\n')),'object cap')
local d=D.parse('Workspace.Foo:42: attempt to index nil');check(d.source=='Workspace.Foo' and d.line==42,'runtime error location')
d=D.parse("Script 'Players.Test.PlayerScripts.Test', Line 9");check(d.line==9 and d.source=='Players.Test.PlayerScripts.Test','stack frame location')
check(D.parse('plain message').line==nil,'no invented line')
local log=D.new(2);log.add('one');log.add('two','Error');log.add('three');check(#log.items==2 and log.items[1].level=='Error','bounded log');log.clear();check(#log.items==0,'clear log')
local run={IsStudio=function() return true end,IsClient=function() return true end}
check(M.LocalScene.allowed(run),'Studio client');check(not M.LocalScene.allowed({IsStudio=function() return false end,IsClient=function() return true end}),'no external runtime')
check(not M.LocalScene.allowed({IsStudio=function() return true end,IsClient=function() return false end}),'no server')
check(not pcall(M.LocalScene.new,{IsStudio=function() return false end,IsClient=function() return true end},{},{}),'creation guard')
-- Injected fake instance factory: tests transactional rollback, not Roblox rendering.
local created={};local instance={new=function(class)
    if class=='Part' then error('simulated engine failure') end
    local o={Destroy=function(self) self.destroyed=true end};created[#created+1]=o;return o
end}
local scene=M.LocalScene.new(run,{},instance)
check(scene.apply('print empty')~=nil,'empty scene commit')
local first=created[1];local result,err=scene.apply('part Bad 0 0 0 1 1 1 0 0 0');check(not result and err.line==1,'engine failure line');check(not first.destroyed and created[2].destroyed,'rollback')
check(scene.apply('unknown')==nil and not first.destroyed,'parse failure preserves old scene');scene.clear();check(first.destroyed,'cleanup')
local x,y,w,h=M.ContextMenu.geometry(300,200,280,190,4);check(x==76 and y==60 and w==224 and h==140,'context menu clamp')
x,y,w,h=M.ContextMenu.geometry(100,50,-5,-6,10);check(x==0 and y==0 and w==100 and h==50,'small screen')
local undoScene=M.LocalScene.new(run,{},instance)
check(undoScene.undo()==nil,'empty undo')
check(undoScene.apply('print first')~=nil,'first undo state');check(undoScene.apply('print second')~=nil,'second undo state')
local restored,_,source=undoScene.undo();check(restored and source=='print first','undo restores previous text')
check(undoScene.undo()~=nil,'undo initial state');check(undoScene.undo()==nil,'undo history exhausted')
undoScene.clear()
print('PASS '..n..' V13 checks')
