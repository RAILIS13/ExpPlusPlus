local Lexer = {}
function Lexer.scan(s)
    assert(type(s)=="string" and #s<=200000,"Source limit: 200000 bytes")
    local t, i, line = {},1,1
    local function emit(j,kind)
        local x=s:sub(i,j-1)
        t[#t+1]={text=x,kind=kind,a=i,b=j-1,line=line}
        local _,n=x:gsub("\n",""); line+=n; i=j
    end
    local function longAt(p)
        local eq=s:sub(p):match("^%[(=*)%[")
        if eq then
            local _,b=s:find("]"..eq.."]",p+#eq+2,true)
            assert(b,"Unclosed long literal")
            return b+1
        end
    end
    while i<=#s do
        local c=s:sub(i,i); local j=i+1
        if c:match("%s") then
            while j<=#s and s:sub(j,j):match("%s") do j+=1 end
            emit(j,"space")
        elseif s:sub(i,i+1)=="--" then
            j=longAt(i+2) or s:find("\n",i+2,true) or #s+1
            emit(j,"comment")
        elseif c=="`" then error("Interpolated strings: no safe rename in this release")
        elseif c=="'" or c=='"' then
            while j<=#s and s:sub(j,j)~=c do
                if s:sub(j,j)=="\\" then j+=1 end
                j+=1
            end
            assert(j<=#s,"Unclosed string"); emit(j+1,"string")
        elseif c=="[" and longAt(i) then emit(longAt(i),"string")
        elseif c:match("[%a_]") then
            while j<=#s and s:sub(j,j):match("[%w_]") do j+=1 end
            emit(j,"id")
        else
            local two=s:sub(i,i+1)
            if two=="::" or two==".." or two=="==" or two=="~=" or two=="<=" or two==">=" then j+=1 end
            emit(j,"symbol")
        end
    end
    return t
end
return Lexer
