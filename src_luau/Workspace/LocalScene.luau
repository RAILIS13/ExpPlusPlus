local S={}
function S.allowed(run)
    return run:IsStudio() and run:IsClient()
end
function S.new(run,root,instance)
    assert(S.allowed(run),'Local Scene is only available in a Studio client playtest')
    local current=nil;local sourceText=nil;local history,redo={},{};local api={}
    local function apply(source,record)
        local plan,err=Modules.ScenePlan.parse(source);if not plan then return nil,err end
        if not S.allowed(run) then return nil,{line=0,message='Studio client required'} end
        local pending;local line=0
        local ok,why=pcall(function()
            pending=instance.new('Folder');pending.Name='ExpPlusLocalScene'
            for _,p in ipairs(plan.parts) do
                line=p.line
                local o=instance.new(p.shape=='wedge' and 'WedgePart' or 'Part');o.Parent=pending;o.Name=p.name
                if p.shape=='sphere' then o.Shape=Enum.PartType.Ball elseif p.shape=='cylinder' then o.Shape=Enum.PartType.Cylinder end
                o.Anchored=true;o.CanCollide=false;o.CanTouch=false;o.CanQuery=false
                o.Size=Vector3.new(table.unpack(p.size));o.Position=Vector3.new(table.unpack(p.position));o.Color=Color3.fromRGB(table.unpack(p.color))
                if p.rotation then o.Orientation=Vector3.new(table.unpack(p.rotation)) end
                if p.material then o.Material=Enum.Material[p.material] end
                if p.transparency then o.Transparency=p.transparency end
                if p.reflectance then o.Reflectance=p.reflectance end
            end
            line=0;pending.Parent=root
        end)
        if not ok then if pending then pending:Destroy() end;return nil,{line=line,message=tostring(why)} end
        if current then current:Destroy() end;current=pending
        if record then table.clear(redo);history[#history+1]=sourceText or "";if #history>20 then table.remove(history,1) end end;sourceText=source
        return plan
    end
    function api.apply(source) return apply(source,true) end
    function api.undo()
        if #history==0 then return nil,{line=0,message='Nothing to undo'} end
        local previous=history[#history];local old=sourceText or '';local plan,err=apply(previous,false)
        if plan then table.remove(history);redo[#redo+1]=old;return plan,nil,previous end
        return nil,err
    end
    function api.redo()
        if #redo==0 then return nil,{line=0,message='Nothing to redo'} end
        local nextSource=redo[#redo];local old=sourceText or '';local plan,err=apply(nextSource,false)
        if plan then table.remove(redo);history[#history+1]=old;if #history>20 then table.remove(history,1) end;return plan,nil,nextSource end
        return nil,err
    end
    function api.clear() if current then current:Destroy();current=nil end;sourceText=nil;table.clear(history);table.clear(redo) end
    return api
end
return S
