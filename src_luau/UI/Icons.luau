local I={};local cache={}
function I.apply(image,fallback,class,studio)
    if studio then
        if cache[class]==nil then local ok,d=pcall(function() return game:GetService('StudioService'):GetClassIcon(class) end);cache[class]=ok and d or false end
        local d=cache[class];if d and d.Image and d.Image~='' then image.Image=d.Image;image.ImageRectOffset=d.ImageRectOffset;image.ImageRectSize=d.ImageRectSize;image.Visible=true;fallback.Visible=false;return end
    end
    local atlas=Modules.IconAtlas;local index=atlas.indices[class]
    fallback.Visible=true;fallback.Text=class=='LocalScript' and 'L' or class=='ModuleScript' and 'M' or class=='Folder' and '▣' or '◇'
    fallback.TextColor3=class=='ModuleScript' and Color3.fromRGB(191,158,255) or Color3.fromRGB(121,190,255)
    image.Visible=index~=nil
    if index then index-=1;image.Image=atlas.image;image.ImageRectSize=Vector2.new(atlas.cell,atlas.cell);image.ImageRectOffset=Vector2.new(index%atlas.columns*atlas.cell,math.floor(index/atlas.columns)*atlas.cell) end
    -- A failed/unavailable image never removes the local fallback.
    fallback.Visible=not (index and image.IsLoaded)
    if not image:GetAttribute("ExpIconBound") then image:SetAttribute("ExpIconBound",true);image:GetPropertyChangedSignal("IsLoaded"):Connect(function() if image.Parent then fallback.Visible=not (image.Visible and image.IsLoaded) end end) end
end
return I
