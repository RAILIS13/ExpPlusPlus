local R={}
local public={'Workspace','ReplicatedStorage','ReplicatedFirst','StarterGui','StarterPack','StarterPlayer','Lighting','SoundService','Teams'}
function R.get(studio,mode)
    local roots={};local p=game:GetService('Players').LocalPlayer;local rs=game:GetService('ReplicatedStorage')
    local authorized=studio or Modules.Access.owned() or rs:GetAttribute('ExpPlusInspectProject')==true
    if authorized then
        if mode=='Runtime' and not studio then
            if p then for _,name in ipairs({'PlayerGui','PlayerScripts','Backpack'}) do local o=p:FindFirstChild(name);if o then roots[#roots+1]=o end end end
        else
            for _,name in ipairs(public) do local o=game:FindFirstChild(name);if o then roots[#roots+1]=o end end
            if studio then for _,name in ipairs({'ServerScriptService','ServerStorage'}) do local o=game:FindFirstChild(name);if o then roots[#roots+1]=o end end end
        end
    else
        for _,container in ipairs({rs,workspace}) do local o=container:FindFirstChild('ExpPlusProject') or container:FindFirstChild('MiniDexProject');if o then roots[#roots+1]=o end end
    end
    return roots
end
return R
