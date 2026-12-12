local M=require('../dist/MiniDex')
local n=0
local function check(v,msg) assert(v,msg);n+=1 end
local Q=M.Query;local row={name='Light Source 1',path='Workspace.Room.Light Source 1',class='PointLight',object={}}
for _,q in ipairs({'name:"light source"','class:pointlight','class:*light','path:workspace.*source','!name:dark','name:light*1','name:"light source" !class:script','  ','path:room'}) do check(Q.matches(row,q),q) end
for _,q in ipairs({'name:dark','class:light','!name:light','name:"light other"','name:source*light','name:light !class:pointlight','name:"light','name:[.*'}) do check(not Q.matches(row,q),q) end
check(Q.compile(string.rep('x',513))==nil,'long query rejected');check(Q.compile(string.rep('x ',33))==nil,'term limit')
local result,err=M.Tree.visible({row},{},'name:"','All',{});check(#result==0 and err~=nil,'invalid search status')
local f=M.FindIndex.build('abc ABC\nabc\nXYZ','abc');check(#f.matches==3,'case insensitive');check(f.matches[3].line==2,'line lookup');check(f.matches[2].first==5,'offset')
local m,i=M.FindIndex.step(f,0,1);check(i==1 and m.first==1,'first');m,i=M.FindIndex.step(f,i,-1);check(i==3,'reverse wrap');m,i=M.FindIndex.step(f,i,1);check(i==1,'forward wrap')
check(#M.FindIndex.build('abc','').matches==0,'empty query');check(M.FindIndex.build('aaa','a',2).limited,'match cap');check(not M.FindIndex.build('aa','a',2).limited,'exact cap');check(M.FindIndex.build('a\nb','b').matches[1].line==2,'line boundary');check(#M.FindIndex.build('a.b','.').matches==1,'literal dot')
local a,b=M.VirtualList.window(0,100,100,20);check(a==1 and b==0,'empty range');a,b=M.VirtualList.window(100,999999,100,20);check(a==94 and b==100,'clamp stale offset')
local train={{before='a',event='go',after='b'},{before='b',event='back',after='a'}}
local model=M.TraceVerifier.learn(train,1)
local seq=M.TraceSequence.verify(model,{{initial='a',steps={{event='go',after='b'},{event='back',after='a'}}},{initial='a',steps={{event='go',after='c'}}},{initial='a',steps={{event='unknown',after='a'}}}})
check(seq.passed==1,'sequence pass');check(seq.failed==1,'sequence fail');check(seq.unknown==1,'sequence unknown');check(seq.checked==3,'checked steps');check(seq.details[2].step==1,'failure location');check(seq.steps==4,'attempted steps')
local src='local v1 = string.pack("I4",2)\nlocal v2 = string.unpack("I4",bytes)\nlocal v3 = buffer.readi16(data,0)\nreturn v1,v2,v3'
local renamed,report=M.Pipeline.rename(src);check(report.changed==3,'rename count');check(renamed:find('packedBytes',1,true)~=nil,'packedBytes');check(renamed:find('unpackedValue',1,true)~=nil,'code point');check(renamed:find('signedValue',1,true)~=nil,'double value')
local plan=assert(M.ScenePlan.parse('cylinder A 0 0 0 1 2 1 20 30 40\nclone A B\nmove B 3 4 5\ncolor B 90 80 70'))
check(#plan.parts==2,'clone count');check(plan.parts[2].shape=='cylinder','clone shape');check(plan.parts[1].position[1]==0 and plan.parts[2].position[1]==3,'clone independent position');check(plan.parts[1].color[1]==20 and plan.parts[2].color[1]==90,'clone independent color')
check(M.ScenePlan.parse('clone X B')==nil,'missing clone source');check(M.ScenePlan.parse('part A 0 0 0 1 1 1 0 0 0\nclone A A')==nil,'duplicate clone name')
check(not pcall(M.TraceSequence.verify,model,{{initial='a',steps={}}}),'empty sequence rejected');check(not pcall(M.TraceSequence.verify,model,{{initial='a',steps={{event='unknown',after='a'},false}}}),'invalid later steps rejected')
print('PASS '..n..' V15 checks')
