local H={}
local keywords={}
for k in ('and break do else elseif end false for function if in local nil not or repeat return then true until while continue type export'):gmatch('%S+') do keywords[k]=true end
local builtin={}
for k in ('game workspace script Enum Instance Vector2 Vector3 CFrame Color3 UDim UDim2 math string table task os pairs ipairs print warn error assert require typeof type pcall xpcall tonumber tostring'):gmatch('%S+') do builtin[k]=true end
local colors={comment='#8B8B8B',string='#ADF195',keyword='#F86D7C',number='#FFC600',builtin='#84D6F7',member='#61A1F1'}
local escapes={['&']='&amp;',['<']='&lt;',['>']='&gt;'}
function H.escape(s)
    if not s:find('[&<>]') then return s end
    return (s:gsub('[&<>]',escapes))
end
function H.displayText(s)
    -- Display only; never modify original source or rename input.
    return (s:gsub('[%z\1-\8\11-\31\127]',''):gsub('\t','    '))
end
function H.lines(source)
    local ok,t=pcall(Modules.Lexer.scan,source)
    local lines,rawLengths={},{}
    local pieces,n={},0
    local function flush() lines[#lines+1]=table.concat(pieces);rawLengths[#rawLengths+1]=n;pieces={};n=0 end
    local function append(text,color)
        local start=1
        while true do
            local stop=text:find('\n',start,true)
            local part=stop and text:sub(start,stop-1) or text:sub(start)
            part=H.displayText(part)
            local room=math.max(0,1000-n)
            local visible=part:sub(1,room)
            if #visible<#part and utf8.len(part)~=nil then while #visible>0 and utf8.len(visible)==nil do visible=visible:sub(1,-2) end end
            if #visible>0 then
                local escaped=H.escape(visible)
                pieces[#pieces+1]=color and ('<font color="'..color..'">'..escaped..'</font>') or escaped
            end
            if n<=1000 and n+#part>1000 then pieces[#pieces+1]=' …' end
            n+=#part
            if not stop then break end
            flush();start=stop+1
        end
    end
    if ok then
        local prev=''
        for _,x in ipairs(t) do
            local c=colors[x.kind]
            if x.kind=='id' then c=keywords[x.text] and colors.keyword or builtin[x.text] and colors.builtin or (prev=='.' or prev==':') and colors.member or nil end
            if x.kind=='symbol' and x.text:match('^%d') then c=colors.number end
            append(x.text,c)
            if x.kind~='space' and x.kind~='comment' then prev=x.text end
        end
    else append(source) end
    flush()
    return lines,rawLengths,ok
end
return H
