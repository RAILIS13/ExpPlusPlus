-- Opt-in Studio test helper. Use explicit labels from your own test harness.
-- This is not a passive observer of arbitrary live instances or scripts.
local R={}
function R.new(runService,clock)
    assert(runService:IsStudio(),'Trace recording is available only in Studio tests')
    clock=clock or os.clock
    local rows={};local api={};local pending=nil
    function api.begin(before,event)
        assert(not pending,'Finish the current test observation first')
        assert(#rows<4096,'Trace limit reached')
        pending={before=before,event=event,started=clock()}
    end
    function api.finish(after)
        assert(pending,'No active test observation')
        local record={before=pending.before,event=pending.event,after=after,seconds=clock()-pending.started}
        -- Validates the input without executing the model or the experiment.
        Modules.TraceVerifier.learn({record},1)
        rows[#rows+1]=record;pending=nil
    end
    function api.cancel() pending=nil end
    function api.snapshot() local out={};for i,r in ipairs(rows) do out[i]=table.clone(r) end;return out end
    function api.clear() pending=nil;table.clear(rows) end
    return api
end
return R
