-- Offline parser for explicitly supplied official bytecode (versions 6 and 14).
-- Never loads or executes the chunk. Reference: official Luau VM/src/lvmload.cpp.
local R={}
function R.read(data)
 assert(type(data)=='string' and #data<=262144,'Bytecode size limit')
 local p=1
 local function take(n) assert(n>=0 and p+n-1<=#data,'Truncated bytecode');local x=data:sub(p,p+n-1);p+=n;return x end
 local function u8() return string.byte(take(1)) end
 local function var() local n=0;for k=0,4 do local b=u8();n+=(b%128)*2^(7*k);if b<128 then assert(n<=4294967295,'Varint overflow');return n end end;error('Bad varint') end
 local function bounded(limit) local n=var();assert(n<=limit,'Count limit');return n end
 local function u32() return (string.unpack('<I4',take(4))) end
 local version=u8();assert(version==6 or version==14,'Unsupported version '..version)
 local tv=u8();assert(tv>=1 and tv<=3,'Unsupported type version')
 local strings={};for i=1,bounded(10000) do strings[i]=take(var()) end
 local function str(i) if i==0 then return '' end;return assert(strings[i],'Invalid string index') end
 if tv==3 then for i=1,256 do local tag=u8();if tag==0 then break end;str(var());assert(i<256,'Remapping limit') end end
 local np=bounded(512);assert(np>0,'No prototypes');local protos={};local total=0
 for id=0,np-1 do
  local finish=nil;if version>=12 then local size=var();finish=p+size;assert(finish<=#data,'Bad prototype size') end
  local q={id=id,stack=u8(),params=u8(),upvalues=u8(),vararg=u8(),constants={},children={},locals={},upvalueNames={},words={}}
  assert(q.params<=q.stack and q.vararg<=1,'Invalid prototype header')
  local flags=u8();take(var());local count=bounded(20000);total+=count;assert(count>0 and total<=30000,'Instruction limit')
  for i=1,count do q.words[i]=u32() end
  for i=1,bounded(10000) do
   local tag=u8();local c={tag=tag}
   if tag==0 then c.literal='nil'
   elseif tag==1 then local b=u8();assert(b<=1,'Bad boolean');c.literal=b==1 and 'true' or 'false'
   elseif tag==2 then local n=string.unpack('<d',take(8));if n==n and math.abs(n)<math.huge then c.literal=string.format('%.17g',n);if n==0 and 1/n<0 then c.literal='-0.0' end end
   elseif tag==3 then c.value=str(var());c.literal=string.format('%q',c.value)
   elseif tag==4 then c.import=u32()
   elseif tag==5 or tag==8 then c.keys={};for j=1,bounded(10000) do local key=var();local value=-1;if tag==8 then value=string.unpack('<i4',take(4)) end;c.keys[j]={key=key,value=value} end
   elseif tag==6 then c.proto=var();assert(c.proto<np,'Bad closure proto')
   elseif tag==7 then take(16)
   elseif tag==11 and version==14 then take(32)
   else error('Unsupported constant tag '..tag) end
   q.constants[i]=c
  end
  for i=1,bounded(512) do local child=var();assert(child<np,'Invalid child prototype');q.children[i]=child end
  q.line=var();q.name=str(var())
  if u8()~=0 then local gap=u8();assert(gap<=31,'Bad line gap');take(count+4*(math.floor((count-1)/2^gap)+1)) end
  if u8()~=0 then
   for i=1,bounded(10000) do local name,startPc,endPc,reg=str(var()),var(),var(),u8();assert(startPc<=endPc and endPc<=count and reg<q.stack,'Invalid debug local');q.locals[i]={name=name,startPc=startPc,endPc=endPc,register=reg} end
   for i=1,bounded(255) do q.upvalueNames[i]=str(var()) end
  end
  if version>=11 then for _=1,bounded(20000) do local typ=u8();assert(typ==0 or typ==1,'Unknown feedback slot');var() end end
  if version>=12 and bit32.band(flags,8)~=0 then local done=false;for _=1,10 do if u8()<128 then done=true;break end end;assert(done,'Invalid cost') end
  if finish then assert(p==finish,'Prototype size mismatch') end
  protos[id+1]=q
 end
 local main=var();assert(main<np and p==#data+1,'Invalid main/trailing bytes')
 return {version=version,typesVersion=tv,prototypes=protos,main=main,instructions=total}
end
function R.inspect(chunk,mode)
 local texts={};local totals={version=chunk.version,prototypes=#chunk.prototypes,main=chunk.main,instructions=chunk.instructions}
 for _,q in ipairs(chunk.prototypes) do
  local asm,meta,graph=Modules.ControlFlow.analyze(q.words)
  texts[#texts+1]=string.format('-- Prototype %d%s | params=%d upvalues=%d | %s',q.id,q.id==chunk.main and ' [main]' or '',q.params,q.upvalues,string.format('%q',q.name))
  if #q.locals>0 then for _,v in ipairs(q.locals) do texts[#texts+1]=string.format('-- Debug local r%d %q [%d,%d)',v.register,v.name,v.startPc,v.endPc) end end
  texts[#texts+1]=mode=='graph' and Modules.Graph.describe(graph) or asm
  for k,v in pairs(meta) do if type(v)=='number' then totals[k]=(totals[k] or 0)+v end end
 end
 return table.concat(texts,'\n'),totals
end
return R
