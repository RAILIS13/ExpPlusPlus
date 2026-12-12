local M=require('../dist/MiniDex')
local n=0
local function check(ok,msg) assert(ok,msg);n+=1 end
local D=M.Diagnostics;local log=D.new(5)
log.add('Workspace.Foo:2: [Error] missing','Error');log.add('Warning TEST','Warning');log.add('Test info','Info');log.add('literal % [','Info')
local r,c=D.filter(log.items,'test','All');check(#r==2,'case insensitive');check(c.Error==1 and c.Warning==1 and c.Info==2,'counts independent of query')
check(#D.filter(log.items,'','Problems')==2,'problems');check(#D.filter(log.items,'','Error')==1,'errors');check(#D.filter(log.items,'','Warning')==1,'warnings');check(#D.filter(log.items,'','Info')==2,'info');check(#D.filter(log.items,'[','All')==2,'literal bracket');check(#D.filter(log.items,'%','All')==1,'literal percent');check(#D.filter(log.items,'missing','Info')==0,'both filters');check(#D.filter({},'','All')==0,'empty');check(D.bottom(10,26,100)==160,'bottom');check(D.bottom(2,26,100)==0,'no overflow')
local H=M.Highlighter
check(H.escape('hello')=='hello','plain');check(H.escape('<&>')=='&lt;&amp;&gt;','markup');check(H.escape('&lt;')=='&amp;lt;','no double pass');check(H.displayText('a\tb\rc')=='a    bc','normalize');check(H.displayText('a\0\1\127b')=='ab','control characters');check(H.displayText('ação')=='ação','utf8');local lines=H.lines('-- <&>\nlocal a = 1');check(#lines==2 and lines[1]:find('&lt;&amp;&gt;',1,true)~=nil,'colored text')
local ok,value=M.ContextMenu.invoke({run=function() return 3 end});check(ok and value==3,'menu callback');check(not M.ContextMenu.invoke({}),'missing callback');check(not M.ContextMenu.invoke(nil),'nil callback');check(not M.ContextMenu.invoke({run=function() error('intentional') end}),'failure isolated')
check(not pcall(M.VirtualList.window,10,0,100,0),'zero row height');check(not pcall(M.VirtualList.window,10,0,100,-1),'negative row height');check(not pcall(M.VirtualList.window,10,0,100,math.huge),'infinite row height');check(not pcall(M.VirtualList.window,10,0,100,0/0),'nan row height')
print('PASS '..n..' V17 checks')
