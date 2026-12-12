-- Standalone reader for explicitly provided, unencrypted official Luau bytecode.
-- Supported subset: one prototype, straight-line register operations, primitive constants.
local Bytecode={}
function Bytecode.decode(data,mode)
    assert(type(data)=='string' and #data<=262144,'Bytecode size limit')
    local p=1
    local function take(n) assert(n>=0 and p+n-1<=#data,'Truncated bytecode'); local x=data:sub(p,p+n-1);p+=n;return x end
    local function u8() return string.byte(take(1)) end
    local function var()
        local n=0; for k=0,4 do local b=u8(); n+=(b%128)*2^(k*7); if b<128 then assert(n<=4294967295,'Varint overflow'); return n end end; error('Bad varint')
    end
    local function u32() return (string.unpack('<I4',take(4))) end
    local version=u8(); assert(version==6 or version==14,'Unsupported version '..version)
    local tv=u8(); assert(tv>=1 and tv<=3,'Unsupported type version')
    local strings={}; local ns=var(); assert(ns<=10000,'String limit'); for i=1,ns do strings[i]=take(var()) end
    if tv==3 then for i=1,256 do local tag=u8(); if tag==0 then break end; var(); assert(i<256,'Remapping limit') end end
    assert(var()==1,'Only single-prototype chunks supported')
    local protoEnd=nil; if version>=12 then local size=var(); protoEnd=p+size; assert(protoEnd<=#data,'Bad prototype size') end
    local stack,params,ups,va=u8(),u8(),u8(),u8(); assert(params==0 and ups==0,'Parameters/upvalues unsupported'); u8(); take(var())
    local count=var(); assert(count>0 and count<=20000,'Instruction limit')
    local ins={}; for i=1,count do ins[i]=u32() end
    local constants={}; local nk=var(); assert(nk<=10000,'Constant limit')
    for i=1,nk do
        local tag=u8()
        if tag==0 then constants[i]='nil'
        elseif tag==1 then local b=u8(); assert(b<=1,'Bad boolean'); constants[i]=b==1 and 'true' or 'false'
        elseif tag==2 then local n=string.unpack('<d',take(8)); assert(n==n and math.abs(n)<math.huge,'Nonfinite constant'); constants[i]=string.format('%.17g',n); if n==0 and 1/n<0 then constants[i]='-0.0' end
        elseif tag==3 then constants[i]=string.format('%q',assert(strings[var()],'Bad string index'))
        else error('Unsupported constant tag '..tag) end
    end
    assert(var()==0,'Nested prototypes unsupported'); var(); var()
    if u8()~=0 then local gap=u8(); assert(gap<=31,'Bad line gap'); take(count+4*(math.floor((count-1)/2^gap)+1)) end
    if u8()~=0 then local n=var(); assert(n<=10000,'Debug limit'); for _=1,n do var();var();var();u8() end; n=var();assert(n<=10000,'Debug limit');for _=1,n do var() end end
    if protoEnd then assert(p<=protoEnd,'Prototype overflow');take(protoEnd-p) end
    assert(var()==0 and p==#data+1,'Invalid main/trailing bytes')
    if mode=='inspect' then return Modules.ControlFlow.analyze(ins) end
    local out,regs={},{}
    local function read(r) assert(r<stack and regs[r],'Unknown register '..r); return 'r'..r end
    local function write(r,v) assert(r<stack,'Register outside stack'); out[#out+1]=(regs[r] and '' or 'local ')..'r'..r..' = '..v; regs[r]=true end
    local function k(i) return assert(constants[i+1],'Bad constant index') end
    local ops={[33]='+',[34]='-',[35]='*',[36]='/',[37]='%',[38]='^',[81]='//'}
    local kop={[39]='+',[40]='-',[41]='*',[42]='/',[43]='%',[44]='^',[82]='//'}
    local pc=1; local ended=false
    while pc<=#ins do
        local w=ins[pc]; local op=bit32.band(w,255); local a=bit32.extract(w,8,8); local b=bit32.extract(w,16,8); local c=bit32.extract(w,24,8); local d=bit32.extract(w,16,16)
        if op==0 or op==65 then -- NOP/PREPVARARGS
        elseif op==2 then write(a,'nil')
        elseif op==3 then assert(c==0 and b<=1,'Branching LOADB unsupported');write(a,b==1 and 'true' or 'false')
        elseif op==4 then write(a,tostring(d>=32768 and d-65536 or d))
        elseif op==5 then write(a,k(d))
        elseif op==6 then write(a,read(b))
        elseif ops[op] then write(a,read(b)..' '..ops[op]..' '..read(c))
        elseif kop[op] then write(a,read(b)..' '..kop[op]..' ('..k(c)..')')
        elseif op==13 then write(a,read(b)..'['..read(c)..']')
        elseif op==14 then out[#out+1]=read(b)..'['..read(c)..'] = '..read(a)
        elseif op==15 or op==16 then
            pc+=1;local key=k(assert(ins[pc],'Missing AUX'));assert(key:sub(1,1)=='"','Expected string key')
            if op==15 then write(a,read(b)..'['..key..']') else out[#out+1]=read(b)..'['..key..'] = '..read(a) end
        elseif op==17 then write(a,read(b)..'['..(c+1)..']')
        elseif op==18 then out[#out+1]=read(b)..'['..(c+1)..'] = '..read(a)
        elseif op==53 then pc+=1;assert(ins[pc],'Missing AUX');write(a,'{}')
        elseif op==55 then
            pc+=1;local start=assert(ins[pc],'Missing AUX');assert(c>0,'Variable SETLIST unsupported')
            for j=0,c-2 do out[#out+1]=read(a)..'['..(start+j)..'] = '..read(b+j) end
        elseif op==45 or op==46 then write(a,read(b)..(op==45 and ' and ' or ' or ')..read(c))
        elseif op==47 or op==48 then write(a,read(b)..(op==47 and ' and ' or ' or ')..'('..k(c)..')')
        elseif op==49 then local vals={};assert(c>=b,'Invalid concat');for j=b,c do vals[#vals+1]=read(j) end;write(a,table.concat(vals,' .. '))
        elseif op==50 or op==51 or op==52 then write(a,({[50]='not ',[51]='-',[52]='#'})[op]..read(b))
        elseif op==66 then pc+=1; write(a,k(assert(ins[pc],'Missing AUX')))
        elseif op==22 then
            assert(b>=1,'Variable return unsupported');local ret={};for i=0,b-2 do ret[#ret+1]=read(a+i) end
            out[#out+1]='return'..(#ret>0 and ' '..table.concat(ret,', ') or '');assert(pc==#ins,'Instructions after return unsupported'); ended=true
        else error('Unsupported opcode '..op..' at word '..pc) end
        pc+=1
    end
    assert(ended,'Missing return');return table.concat(out,'\n'),{version=version,instructions=count,constants=nk}
end
function Bytecode.hex(text,mode)
    local h=text:gsub('%s','');assert(#h<=524288 and #h%2==0 and not h:find('[^%da-fA-F]'),'Invalid hex')
    local data=h:gsub('..',function(s) return string.char(tonumber(s,16)) end)
    return Bytecode.decode(data,mode)
end
return Bytecode
