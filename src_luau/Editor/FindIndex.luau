-- Index one source revision; literal matches and linear line lookup.
local F={}
function F.build(source,query,limit)
    assert(type(source)=='string' and #source<=180000,'Source limit')
    assert(type(query)=='string','Query must be text')
    limit=math.clamp(math.floor(limit or 5000),1,10000)
    local index={matches={},limited=false};if query=='' then return index end
    local hay,needle=source:lower(),query:lower();local pos,line,nextLine,lineStart=1,1,source:find('\n',1,true),1
    while pos<=#source do
        local a,b=hay:find(needle,pos,true);if not a then break end
        if #index.matches>=limit then index.limited=true;break end
        while nextLine and nextLine<a do line+=1;lineStart=nextLine+1;nextLine=source:find('\n',lineStart,true) end
        index.matches[#index.matches+1]={first=a,last=b,line=line,column=a-lineStart+1};pos=b+1
    end
    return index
end
function F.step(index,current,direction)
    local n=#index.matches;if n==0 then return nil,0 end
    local i
    if current==0 then i=direction==-1 and n or 1 else i=(current-1+(direction==-1 and -1 or 1))%n+1 end
    return index.matches[i],i
end
return F
