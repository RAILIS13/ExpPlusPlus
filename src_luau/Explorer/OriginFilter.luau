local F={}
local systemNames={PlayerModule=true,PlayerScriptsLoader=true,RbxCharacterSounds=true,ChatScript=true,BubbleChat=true,Freecam=true}
function F.isSystem(name,path)
    if name=='ExpPlus' and path:find('PlayerGui',1,true) then return true end
    if not path:find('.PlayerScripts.',1,true) then return false end
    for segment in path:gmatch('[^.]+') do if systemNames[segment] then return true end end
    return false
end
return F
