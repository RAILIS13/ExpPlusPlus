local M={}
-- Visualize bounding geometry only; never clone scripts or load external meshes.
function M.distance(radius,fov)
    return math.max(2,radius/math.sin(math.rad(math.clamp(fov,10,100)/2))*1.2)
end
function M.show(ctx,obj)
    if not obj or not obj.Parent then ctx.status('Select a live object');return end
    local W,C=Modules.Widgets,ctx.C
    local previous=ctx.main:FindFirstChild('ExpModelPreview');if previous then previous:Destroy() end
    local shell=W.frame(ctx.main,UDim2.new(.9,0,.8,0),UDim2.fromScale(.05,.1),C.panel);shell.Name='ExpModelPreview';shell.ZIndex=20
    W.label(shell,'  Model Preview — approximate geometry',UDim2.new(1,-48,0,30),UDim2.new(),C).ZIndex=21
    W.button(shell,'×',UDim2.fromOffset(42,29),UDim2.new(1,-42,0,0),C,function() shell:Destroy() end).ZIndex=22
    local viewport=W.new('ViewportFrame',shell,{Size=UDim2.new(1,0,1,-68),Position=UDim2.fromOffset(0,30),BackgroundColor3=C.bg,BorderSizePixel=0,ZIndex=21,Ambient=Color3.fromRGB(160,160,160),LightColor=Color3.fromRGB(240,240,240),LightDirection=Vector3.new(-1,-2,-1)})
    local world=Instance.new('WorldModel');world.Parent=viewport
    local camera=Instance.new('Camera');camera.FieldOfView=45;camera.Parent=viewport;viewport.CurrentCamera=camera
    local stack={obj};local count,visited=0,0;local model=Instance.new('Model');model.Parent=world
    local footer=W.label(shell,'  Preparing…',UDim2.new(1,-100,0,34),UDim2.new(0,4,1,-34),C);footer.ZIndex=21
    local center,radius=Vector3.zero,3;local angle=.75
    local function position() camera.CFrame=CFrame.lookAt(center+Vector3.new(math.cos(angle),.55,math.sin(angle)).Unit*M.distance(radius,camera.FieldOfView),center) end
    W.button(shell,'↶',UDim2.fromOffset(42,30),UDim2.new(1,-88,1,-34),C,function() angle-=.4;position() end).ZIndex=22
    W.button(shell,'↷',UDim2.fromOffset(42,30),UDim2.new(1,-43,1,-34),C,function() angle+=.4;position() end).ZIndex=22
    task.spawn(function()
        while #stack>0 and count<100 and visited<3000 and shell.Parent do
            local o=table.remove(stack);visited+=1
            if o:IsA('BasePart') and not o:IsA('Terrain') then
                local part=Instance.new('Part');part.Size=o.Size;part.CFrame=o.CFrame;part.Color=o.Color;part.Transparency=math.min(o.Transparency,.85);part.Anchored=true;part.CanCollide=false
                if o:IsA('Part') then part.Shape=o.Shape end;part.Parent=model;count+=1
            end
            local children=o:GetChildren();for i=1,math.min(#children,3000-visited-#stack) do stack[#stack+1]=children[i] end
            if visited%60==0 then task.wait() end
        end
        if not shell.Parent then return end
        if count>0 then local cf,size=model:GetBoundingBox();center=cf.Position;radius=math.max(1,size.Magnitude/2);position() end
        footer.Text='  '..count..' parts (bounds only)'..(#stack>0 and ' • limited' or '')
    end)
end
return M
