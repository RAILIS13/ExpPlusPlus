local H={}
local properties={AbsolutePosition='absolutePosition',AbsoluteRotation='absoluteRotation',AbsoluteCanvasSize='canvasSize',TextBounds='textBounds',TextColor3='textColor',BackgroundColor3='backgroundColor',Transparency='transparency',AssemblyLinearVelocity='linearVelocity',AssemblyAngularVelocity='angularVelocity',MoveDirection='moveDirection',FloorMaterial='floorMaterial',MaxHealth='maxHealth',UserId='userId',DisplayName='displayName',CameraSubject='cameraSubject',FieldOfView='fieldOfView',PlaybackState='playbackState',TimePosition='timePosition',Volume='volume',SoundId='soundId',Enabled='isEnabled',Visible='isVisible',Anchored='isAnchored',CanCollide='canCollide',Value='value'}
local calls={['Vector3.zero']='zeroVector',['Vector2.zero']='zeroVector',['CFrame.identity']='identityTransform',['Enum.UserInputState.Begin']='beginState'}
function H.infer(rhs)
    if calls[rhs] then return calls[rhs] end
    local property=rhs:match('%.([%a_][%w_]*)$');if property and properties[property] then return properties[property] end
    local class=rhs:match([=[:FindFirstChildOfClass%s*%(%s*["']([%a_][%w_]*)["']%s*%)]=]) or rhs:match([=[:FindFirstChildWhichIsA%s*%(%s*["']([%a_][%w_]*)["']%s*%)]=])
    if class then return class end
    local attr=rhs:match([=[:GetAttribute%s*%(%s*["']([%a_][%w_]*)["']%s*%)]=]);if attr then return attr:sub(1,1):lower()..attr:sub(2) end
    local module=rhs:match('^require%s*%(%s*[%w_.]+%.([%a_][%w_]*)%s*%)');if module then return module end
    if rhs:match('^[%a_][%w_%.]*%s*[<>~=]=?%s*[%w_.]+$') then return 'condition' end
end
return H
