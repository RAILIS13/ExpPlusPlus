local U={}
local methods={GetChildren='container',FindFirstChild='container',WaitForChild='container',Connect='signal',Disconnect='connection',Destroy='instance',Fire='event',Play='playable',Stop='playable',Clone='template',GetAttribute='instance',SetAttribute='instance',GetFullName='instance',GetTextSize='textService',GetPlayers='playersService',GetPivot='model',Raycast='worldRoot',GetPropertyChangedSignal='instance'}
local props={Text='textObject',TextSize='textObject',CanvasSize='scrollingFrame',CanvasPosition='scrollingFrame',AbsoluteWindowSize='scrollingFrame',Scale='scaleObject',CFrame='part',Position='positionedObject',Character='player',Health='humanoid',WalkSpeed='humanoid',Magnitude='vector',Unit='vector',Parent='instance'}
function U.collect(sig)
    local scores={}
    local function vote(name,hint,weight)
        if not hint then return end
        local bucket=scores[name] or {};scores[name]=bucket;bucket[hint]=(bucket[hint] or 0)+weight
    end
    for i,t in ipairs(sig) do
        if t.kind=='id' then
            local nextToken=sig[i+1] and sig[i+1].text;local member=sig[i+2] and sig[i+2].text
            if nextToken==':' then vote(t.text,methods[member],3) elseif nextToken=='.' then vote(t.text,props[member],2) elseif nextToken=='[' then vote(t.text,'items',1) end
        end
    end
    local hints={}
    for name,bucket in pairs(scores) do
        local best,score,tie=nil,0,false
        for hint,n in pairs(bucket) do if n>score then best,score,tie=hint,n,false elseif n==score then tie=true end end
        if not tie and score>=3 then hints[name]=best end
    end
    return hints
end
return U
