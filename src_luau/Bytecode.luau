-- Standalone reader for explicitly provided, unencrypted official Luau bytecode.
-- Supported source subset: straight-line prototypes without captured upvalues.
local Bytecode={}
function Bytecode.decode(data,mode)
    local chunk=Modules.ChunkReader.read(data)
    if mode=='inspect' or mode=='graph' then return Modules.ChunkReader.inspect(chunk,mode) end
    local active,expanded={},0
    local reserved={};for name in ('and break do else elseif end false for function if in local nil not or repeat return then true until while continue type export'):gmatch('%S+') do reserved[name]=true end
    local function emit(q,depth)
    assert(q and depth<=12 and not active[q.id],'Recursive or deeply nested prototype')
    assert(q.upvalues==0,'Captured upvalues: use Opcodes or CFG')
    active[q.id]=true;expanded+=#q.words;assert(expanded<=30000,'Expanded instruction limit')
    local stack,ins,constants=q.stack,q.words,q.constants
    local out,regs,parameters={},{},{}
    for r=0,q.params-1 do regs[r]=true;parameters[#parameters+1]='r'..r end
    if q.vararg==1 then parameters[#parameters+1]='...' end
    local function read(r) assert(r<stack and regs[r],'Unknown register '..r); return 'r'..r end
    local function write(r,v) assert(r<stack,'Register outside stack'); out[#out+1]=(regs[r] and '' or 'local ')..'r'..r..' = '..v; regs[r]=true end
    local function k(i) return assert(assert(constants[i+1],'Bad constant index').literal,'Unsupported source constant') end
    local function global(i)
        local item=assert(constants[i+1],'Bad global constant');local name=item.value
        assert(name and name:match('^[%a_][%w_]*$') and not reserved[name] and not name:match('^r%d+$') and not name:match('^callResult_%d+_%d+$'),'Unsupported global identifier')
        return name
    end
    local function import(word)
        local n=bit32.extract(word,30,2);assert(n>=1 and n<=3,'Bad import size')
        local expr=global(bit32.extract(word,20,10))
        for j=2,n do local item=assert(constants[bit32.extract(word,(3-j)*10,10)+1],'Bad import key');assert(item.tag==3,'Invalid import key');expr..='['..k(bit32.extract(word,(3-j)*10,10))..']' end
        return expr
    end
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
        elseif op==7 then pc+=1;write(a,global(assert(ins[pc],'Missing AUX')))
        elseif op==12 then pc+=1;write(a,import(assert(ins[pc],'Missing AUX')))
        elseif op==19 or op==64 then
            local id
            if op==19 then id=q.children[d+1] else local cst=assert(constants[d+1],'Invalid closure');assert(cst.tag==6,'Invalid closure constant');id=cst.proto end
            assert(id~=nil,'Invalid child prototype')
            local body,args=emit(chunk.prototypes[id+1],depth+1)
            write(a,'function('..args..')\n    '..body:gsub('\n','\n    ')..'\nend')
        elseif op==21 then
            assert(b>=1,'Variable call arguments unsupported')
            local args={};for j=1,b-1 do args[#args+1]=read(a+j) end
            local expression=read(a)..'('..table.concat(args,', ')..')'
            if c==0 then
                local nextWord=ins[pc+1];assert(nextWord and pc+1==#ins and bit32.band(nextWord,255)==22 and bit32.extract(nextWord,8,8)==a and bit32.extract(nextWord,16,8)==0,'Open call only supported for immediate tail return')
                out[#out+1]='return '..expression;pc+=1;ended=true
            elseif c==1 then out[#out+1]=expression
            elseif c==2 then write(a,expression)
            else
                local temps={};assert(a+c-2<stack,'Call results outside stack')
                for j=1,c-1 do temps[j]='callResult_'..pc..'_'..j end
                out[#out+1]='local '..table.concat(temps,', ')..' = '..expression
                for j=1,c-1 do write(a+j-1,temps[j]) end
            end
            -- CALL can invalidate registers above its result window. Never read stale values.
            if c>0 then for j=a+c-1,stack-1 do regs[j]=nil end end
        elseif ops[op] then write(a,read(b)..' '..ops[op]..' '..read(c))
        elseif kop[op] then write(a,read(b)..' '..kop[op]..' ('..k(c)..')')
        elseif op==71 or op==72 then local literal=k(b);assert(tonumber(literal),'Expected numeric constant');write(a,'('..literal..') '..(op==71 and '-' or '/')..' '..read(c))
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
    assert(ended,'Missing return');active[q.id]=nil;return table.concat(out,'\n'),table.concat(parameters,', ')
    end
    local main=chunk.prototypes[chunk.main+1];assert(main.params==0,'Invalid main parameters')
    local source=emit(main,0);assert(#source<=180000,'Reconstructed source limit')
    return source,{version=chunk.version,instructions=chunk.instructions,constants=#main.constants,prototypes=#chunk.prototypes,verified=false}
end
function Bytecode.hex(text,mode)
    local h=text:gsub('%s','');assert(#h<=524288 and #h%2==0 and not h:find('[^%da-fA-F]'),'Invalid hex')
    local data=h:gsub('..',function(s) return string.char(tonumber(s,16)) end)
    return Bytecode.decode(data,mode)
end
return Bytecode
