-- Explicit, labeled, independent test sessions. No live collection or interception.
local S={}
local function dense(t,max)
    assert(type(t)=='table' and #t<=max,'Array limit');local n=0
    for k in pairs(t) do assert(type(k)=='number' and k%1==0 and k>=1 and k<=#t,'Expected dense array');n+=1 end
    assert(n==#t,'Expected dense array')
end
function S.evaluate(sessions,minSupport)
    dense(sessions,256);local train,validation,ids={},{},{};local nt,nv=0,0
    for _,s in ipairs(sessions) do
        assert(type(s)=='table' and type(s.id)=='string' and #s.id>0 and #s.id<=80 and not s.id:find('[%c]'),'Invalid session ID')
        assert(not ids[s.id],'Duplicate session ID');ids[s.id]=true
        assert(s.partition=='training' or s.partition=='validation','Invalid partition')
        dense(s.rows,4096);assert(#s.rows>0,'Empty session')
        local dest=s.partition=='training' and train or validation
        assert(#dest+#s.rows<=4096,'Observation limit per partition')
        for _,r in ipairs(s.rows) do dest[#dest+1]=r end
        if s.partition=='training' then nt+=1 else nv+=1 end
    end
    assert(nt>0 and nv>0,'Both partitions required')
    local model=Modules.TraceVerifier.learn(train,minSupport)
    local report=Modules.TraceVerifier.verify(model,validation)
    return model,report,{trainingSessions=nt,validationSessions=nv}
end
return S
