local O={}
function O.scan(source)
    local ok,tokens=pcall(Modules.Lexer.scan,source);if not ok then return {} end
    local t={};for _,x in ipairs(tokens) do if x.kind~='space' and x.kind~='comment' then t[#t+1]=x end end
    local out={}
    for i,x in ipairs(t) do
        if x.kind=='id' and x.text=='function' then
            local names={};local j=i+1
            while t[j] and (t[j].kind=='id' or t[j].text=='.' or t[j].text==':') and #names<20 do names[#names+1]=t[j].text;j+=1 end
            if #names==0 and t[i-1] and t[i-1].text=='=' and t[i-2] and t[i-2].kind=='id' then names[1]=t[i-2].text end
            out[#out+1]={name=#names>0 and table.concat(names) or '(anonymous)',line=x.line};if #out>=500 then break end
        end
    end
    return out
end
O.list=O.scan
return O
