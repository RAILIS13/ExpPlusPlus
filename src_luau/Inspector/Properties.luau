local P={}
local common={'Name','ClassName','Parent','Archivable'}
local groups={BasePart={'Position','Orientation','Size','CFrame','Color','Material','Transparency','Anchored','CanCollide','CanQuery','CanTouch','Massless'},GuiObject={'Position','Size','Visible','BackgroundColor3','BackgroundTransparency','LayoutOrder','ZIndex','AbsoluteSize'},TextLabel={'Text','TextColor3','TextSize','Font'},TextButton={'Text','TextColor3','TextSize','Font'},TextBox={'Text','TextColor3','TextSize','MultiLine'},LuaSourceContainer={'Archivable'},BaseScript={'Enabled','RunContext'},Model={'PrimaryPart','WorldPivot'},ValueBase={'Value'},MeshPart={'MeshId','TextureID'},Light={'Enabled','Brightness','Color','Shadows'},Sound={'SoundId','Volume','Playing','Looped'}}
function P.describe(o)
    if not o or not o.Parent then return 'No live selection' end
    local out={'Object: '..o:GetFullName(),'Class: '..o.ClassName,'','PROPERTIES'};local seen={}
    local function add(k)
        if seen[k] then return end;seen[k]=true
        local ok,v=pcall(function() return o[k] end)
        if ok then out[#out+1]=k..' = '..tostring(v):sub(1,500) end
    end
    for _,k in ipairs(common) do add(k) end
    local classes={};for class in pairs(groups) do classes[#classes+1]=class end;table.sort(classes)
    for _,class in ipairs(classes) do if o:IsA(class) then for _,k in ipairs(groups[class]) do add(k) end end end
    out[#out+1]='';out[#out+1]='ATTRIBUTES';local attrs=o:GetAttributes();local keys={};for k in pairs(attrs) do if k~='SourceText' then keys[#keys+1]=k end end;table.sort(keys)
    for _,k in ipairs(keys) do out[#out+1]=k..' = '..tostring(attrs[k]):sub(1,500) end
    out[#out+1]='';out[#out+1]='TAGS';local tags=o:GetTags();table.sort(tags);for _,v in ipairs(tags) do out[#out+1]=v end
    return table.concat(out,'\n')
end
return P
