-- Descriptive timing statistics of supplied test observations, not hidden logic.
local T={}
function T.summarize(values)
    if #values==0 then return nil end
    local v=table.clone(values);table.sort(v);local mean,m2=0,0
    for i,x in ipairs(v) do local delta=x-mean;mean+=delta/i;m2+=delta*(x-mean) end
    local function q(p) local k=1+(#v-1)*p;local lo=math.floor(k);return v[lo]+(v[math.ceil(k)]-v[lo])*(k-lo) end
    return {count=#v,mean=mean,median=q(.5),p10=q(.1),p90=q(.9),stddev=math.sqrt(math.max(0,m2/#v))}
end
return T
