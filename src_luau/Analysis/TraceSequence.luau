-- Verify independent sequences of manually supplied test events, not live scripts.
local S={}
local function dense(t,limit)
    assert(type(t)=='table' and #t<=limit,'Array limit exceeded');local n=0
    for k in pairs(t) do assert(type(k)=='number' and k%1==0 and k>=1 and k<=#t,'Expected dense array');n+=1 end
    assert(n==#t,'Expected dense array')
end
function S.verify(model,sequences)
    dense(sequences,256)
    local out={sequences=#sequences,passed=0,failed=0,unknown=0,steps=0,checked=0,details={}}
    for i,seq in ipairs(sequences) do
        assert(type(seq)=='table' and type(seq.initial)=='string' and type(seq.steps)=='table' and #seq.steps>0,'Invalid sequence '..i);dense(seq.steps,256)
        for _,step in ipairs(seq.steps) do assert(type(step)=='table' and type(step.event)=='string' and type(step.after)=='string','Invalid step') end
        local current=seq.initial;local status='passed';local failedAt=nil
        for j,step in ipairs(seq.steps) do
            assert(type(step)=='table' and type(step.event)=='string' and type(step.after)=='string','Invalid step')
            out.steps+=1
            local predicted,kind=Modules.TraceVerifier.predict(model,current,step.event)
            if kind~='accepted' then status='unknown';failedAt=j;break end
            out.checked+=1
            if predicted~=step.after then status='failed';failedAt=j;break end
            current=predicted
        end
        out[status]+=1;out.details[i]={status=status,step=failedAt}
    end
    return out
end
function S.describe(report)
    return string.format('Independent sequences: %d | passed %d | failed %d | unknown %d | evaluated / attempted steps %d/%d',report.sequences,report.passed,report.failed,report.unknown,report.checked,report.steps)
end
return S
