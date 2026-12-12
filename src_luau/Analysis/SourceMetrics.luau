local A={}
function A.inspect(source)
    local tokens=Modules.Lexer.scan(source)
    local result={bytes=#source,lines=1,functions=0,branches=0,loops=0,locals=0,comments=0,identifiers=0}
    local _,count=source:gsub('\n','');result.lines+=count
    for _,t in ipairs(tokens) do
        if t.kind=='comment' then result.comments+=1 elseif t.kind=='id' then
            result.identifiers+=1
            if t.text=='function' then result.functions+=1 elseif t.text=='if' or t.text=='elseif' then result.branches+=1 elseif t.text=='for' or t.text=='while' or t.text=='repeat' then result.loops+=1 elseif t.text=='local' then result.locals+=1 end
        end
    end
    return result
end
function A.describe(source)
    local r=A.inspect(source);local lines={'-- Lexical counts (not execution or a security proof).'}
    for _,k in ipairs({'bytes','lines','functions','branches','loops','locals','comments','identifiers'}) do lines[#lines+1]=k..': '..r[k] end
    return table.concat(lines,'\n')
end
return A
