local M=require('../dist/MiniDex')
local n=0
local function check(v,msg) assert(v,msg);n+=1 end
local H=M.EditHistory
local h=H.new('a',2,20)
check(not H.commit(h,'a'),'no duplicate history');check(H.commit(h,'b'),'commit b');check(H.commit(h,'c'),'commit c');check(H.commit(h,'d'),'commit d')
check(H.undo(h)=='c','undo c');check(H.undo(h)=='b','undo b');check(H.undo(h)==nil,'bounded history');check(H.redo(h)=='c','redo c');check(H.commit(h,'e'),'branch history');check(H.redo(h)==nil,'clear redo on edit')
local bounded=H.new('123456',20,5);H.commit(bounded,'a');check(H.undo(bounded)==nil,'byte budget')
local ds=M.Documents.new(2);local d=M.Documents.open(ds,{},'draft','original')
check(M.Documents.update(d,'edited',100),'document edit');d.renamedFor='edited';check(M.Documents.travel(d,'undo')=='original' and d.renamedFor==nil,'invalidate rename');check(M.Documents.travel(d,'redo')=='edited','document redo');check(not M.Documents.update(d,'too large',2),'document length guard');check(d.original=='edited','failed update atomic')
local function row(pc,target,fall) return {pc=pc,nextPc=pc+1,target=target,fall=fall} end
local g=M.Graph.build({row(1,3,true),row(2,4,false),row(3,2,false),row(4,nil,false)})
check(g.loops>0,'back edge in acyclic graph');check(M.GraphCycles.inspect(g).cyclic==0,'back edge not cycle')
g=M.Graph.build({row(1,nil,true),row(2,2,true),row(3,nil,false)})
check(M.GraphCycles.inspect(g).cyclic==1,'self loop');check(M.Graph.describe(g):find('Reachable cyclic regions: 1',1,true),'report cycle')
g=M.Graph.build({row(1,nil,false),row(2,2,false)});check(M.GraphCycles.inspect(g).cyclic==0,'unreachable loop excluded')
g=M.Graph.build({});check(#M.GraphCycles.inspect(g).regions==0,'empty graph')
g=M.Graph.build({row(1,nil,true),row(2,1,false)});check(M.GraphCycles.inspect(g).cyclic==1,'multi-block cycle')
local stats=M.TraceStatistics.summarize({4,1,3,2});check(stats.median==2.5,'median');check(stats.mean==2.5,'mean');check(math.abs(stats.p90-3.7)<1e-9,'quantile');check(math.abs(stats.stddev-math.sqrt(1.25))<1e-9,'deviation');check(M.TraceStatistics.summarize({})==nil,'empty stats')
local model=M.TraceVerifier.learn({{before='a',event='go',after='b',seconds=2},{before='a',event='go',after='b',seconds=4}},2)
check(model.transitions[1].timing.median==3,'timing integrated');check(M.TraceVerifier.describe(model):find('median 3.000s',1,true),'timing report');check(M.TraceVerifier.verify(model,{{before='b',event='go',after='a'}}).unknown==1,'unknown unchanged')
local source='part P 0 0 0 1 1 1 0 0 0';local p=assert(M.ScenePlan.parse(source..'\nrotate P 10 20 30\nmaterial P Glass\ntransparency P 0.5\nreflectance P 0.2')).parts[1]
check(p.rotation[3]==30,'rotation');check(p.material=='Glass','material');check(p.transparency==.5,'transparency');check(p.reflectance==.2,'reflectance')
for _,s in ipairs({'rotate P 361 0 0','rotate P 0 0','material P Unknown','transparency P -1','reflectance P 1.1','material Q Glass','transparency P 0.5 extra'}) do local x,e=M.ScenePlan.parse(source..'\n'..s);check(x==nil and e.line==2,'reject '..s) end
local err=M.Diagnostics.parse('path/to/file.luau:12:4: syntax error');check(err.source=='path/to/file.luau' and err.line==12 and err.column==4,'line/column');err=M.Diagnostics.parse('Workspace.Foo:42: attempt to index nil');check(err.line==42 and err.column==nil,'runtime format');check(M.Diagnostics.parse('plain').line==nil,'plain')
local lines=M.Highlighter.lines('--'..string.rep('x',997)..'é');check(utf8.len(lines[1])~=nil,'UTF8 clipping')
local input='local v1 = obj:ScreenPointToRay(0, 0)\nlocal v2 = obj:GenerateGUID(false)\nlocal v3 = math.noise(0)\nreturn v1,v2,v3';local result,r=M.Pipeline.rename(input);check(r.changed==3,'renamer additions');check(result:find('screenRay',1,true) and result:find('guid',1,true),'new names')
local T=M.SourceTransaction
check(T.replace('old','old','new')=='new','compare and swap')
check(not pcall(T.replace,'changed','old','new'),'reject stale source')
check(not pcall(T.replace,'old','old',string.rep('x',180001)),'limit')
local run={IsStudio=function() return true end,IsRunning=function() return false end}
local target={Parent=true,IsA=function(_,name) return name=='LuaSourceContainer' end}
local current='old';local service={UpdateSourceAsync=function(_,_,cb) current=cb(current) end}
check(T.apply(run,service,target,'old','new') and current=='new','explicit update')
check(not T.apply(run,service,target,'old','another') and current=='new','conflict atomic')
check(not T.apply({IsStudio=function() return true end,IsRunning=function() return true end},service,target,'new','bad'),'playtest guard')
check(not T.apply({IsStudio=function() return false end},service,target,'new','bad'),'nonstudio guard')
print('PASS '..n..' V14 checks')
