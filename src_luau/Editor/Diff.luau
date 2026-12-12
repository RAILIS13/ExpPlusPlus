local D={}
function D.summary(a,b)
    local x,y=string.split(a,'\n'),string.split(b,'\n');local out={};local count=0
    for i=1,math.max(#x,#y) do
        if x[i]~=y[i] then count+=1;if #out<400 then out[#out+1]='@@ line '..i; if x[i] then out[#out+1]='- '..x[i] end;if y[i] then out[#out+1]='+ '..y[i] end end end
    end
    if #out==0 then return 'No changes' end
    table.insert(out,1,tostring(count)..' changed line positions (not a full diff)')
    return table.concat(out,'\n')
end
return D
