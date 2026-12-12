-- Suggestions only; the existing conservative scope resolver decides whether edits are safe.
local H={}
local direct={['string.gmatch']='iterator',['string.gsplit']='iterator',['table.isfrozen']='isFrozen',['table.unpack']='firstValue',['math.isfinite']='isFinite',['math.isnan']='isNaN',['math.isinf']='isInfinite',['math.map']='mappedValue',['math.lerp']='interpolatedValue',['buffer.readu8']='byteValue',['buffer.readi32']='integerValue',['buffer.readf32']='floatValue',['buffer.readf64']='numberValue',['buffer.readstring']='decodedText',['utf8.graphemes']='graphemeIterator',['task.cancel']='cancelResult',['Color3.fromHSV']='color',['CFrame.fromAxisAngle']='rotation',['Vector3.FromAxis']='axis',['DateTime.fromUnixTimestamp']='dateTime',['NumberSequenceKeypoint.new']='keypoint',['ColorSequenceKeypoint.new']='keypoint',['Font.new']='font',['Instance.fromExisting']='instanceCopy'}
local methods={GetPropertyChangedSignal='changedSignal',GetAttributeChangedSignal='attributeSignal',GetChildren='children',GetDescendants='descendants',GetStateEnabled='stateEnabled',GetMoveVelocity='moveVelocity',GetVelocityAtPosition='velocity',GetMaterialColor='materialColor',GetNetworkOwner='networkOwner',GetPivot='pivot',GetBoundingBox='bounds',GetExtentsSize='extentsSize',GetTextBoundsAsync='textBounds',GetPartsObscuringTarget='obstructions',GetScale='scale',GetJoints='joints',GetConstraints='constraints',GetAttribute='attributeValue',GetTags='tags',IsA='matchesClass',IsAncestorOf='isAncestor',IsDescendantOf='isDescendant',IsLoaded='isLoaded',GetDeviceAcceleration='acceleration',GetDeviceRotation='deviceRotation',GetKeysPressed='pressedKeys',GetMouseButtonsPressed='pressedButtons',GetLastInputType='inputType',GetTouchingParts='touchingParts',IsKeyDown='isKeyDown',GetMarkerReachedSignal='markerSignal'}
function H.infer(rhs)
    local call=rhs:match('^([%a_][%w_.]*)%s*%(');if call and direct[call] then return direct[call] end
    local method=rhs:match('^.-:([%a_][%w_]*)%s*%(');if method and methods[method] then return methods[method] end
    if rhs:match('^Enum%.[%w_]+%.[%w_]+$') then return 'enumValue' end
    if rhs:match('^%w+%s*==%s*nil$') then return 'isMissing' end
    if rhs:match('^%w+%s*~=%s*nil$') then return 'isPresent' end
    if rhs:match('^%w+%s*%.%.') then return 'combinedText' end
    if rhs:match('^%w+%s*%[%s*["\'][%w_]+["\']%s*%]$') then local n=rhs:match('["\']([%a_][%w_]*)["\']');return n end
end
return H
