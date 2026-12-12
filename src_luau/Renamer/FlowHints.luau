local H={}
local methods={GetChildren='children',GetDescendants='descendants',GetTextSize='textBounds',GetBoundingBox='bounds',GetPivot='pivot',Clone='clone',GetPlayers='players',GetFullName='fullName',GetAttribute='attributeValue',GetPropertyChangedSignal='changedSignal',GetMouse='mouse',GetMass='mass',GetState='state',GetDebugId='debugId',GetTags='tags',GetAttributes='attributes',GetTouchingParts='touchingParts',GetPartsInPart='overlappingParts',GetPartBoundsInBox='overlappingParts',Raycast='raycastResult',FindFirstChildOfClass='child',FindFirstAncestorOfClass='ancestor',IsA='matchesClass',IsDescendantOf='isDescendant',Connect='connection',Lerp='interpolatedValue',ToObjectSpace='localTransform',ToWorldSpace='worldTransform',Dot='dotProduct',Cross='crossProduct',GetAsync='response',JSONDecode='decodedData',JSONEncode='encodedData',TweenSize='tweenResult'}
local calls={['table.create']='buffer',['table.clone']='copy',['table.pack']='packedValues',['table.concat']='joinedText',['table.find']='index',['string.split']='lines',['string.format']='formattedText',['string.sub']='substring',['string.lower']='lowerText',['string.upper']='upperText',['string.match']='match',['string.find']='matchStart',['string.gsub']='replacedText',['string.len']='textLength',['tostring']='text',['tonumber']='numberValue',['math.clamp']='clampedValue',['math.max']='maxValue',['math.min']='minValue',['math.abs']='absoluteValue',['math.floor']='roundedDown',['math.ceil']='roundedUp',['math.sqrt']='root',['math.random']='randomValue',['math.round']='roundedValue',['os.clock']='timestamp',['time']='elapsedTime',['tick']='timestamp',['Vector2.new']='vector2',['Vector3.new']='vector3',['CFrame.new']='transform',['CFrame.Angles']='rotation',['Color3.fromRGB']='color',['Color3.new']='color',['UDim2.new']='layout',['UDim2.fromOffset']='offset',['UDim2.fromScale']='scaleLayout',['RaycastParams.new']='raycastParams',['OverlapParams.new']='overlapParams',['TweenInfo.new']='tweenInfo',['Random.new']='randomGenerator',['require']='module',['pcall']='success',['xpcall']='success'}
local props={Text='text',Name='name',Position='position',Size='size',CFrame='transform',Scale='scale',AbsoluteSize='absoluteSize',AbsoluteWindowSize='windowSize',Magnitude='magnitude',Unit='direction',X='x',Y='y',Z='z',Value='value',Parent='parent',LocalPlayer='localPlayer',Character='character',Health='health',WalkSpeed='walkSpeed',TextSize='textSize',ViewportSize='viewportSize',CanvasPosition='canvasPosition',CurrentCamera='camera'}
local extra={GetService='service',GetPropertyChangedSignal='changedSignal',GetAttributeChangedSignal='attributeSignal',GetMarkerReachedSignal='markerSignal',GetAnimationTracks='animationTracks',GetPlayingAnimationTracks='animationTracks',GetVelocityAtPosition='velocity',GetServerTimeNow='serverTime',GetUserThumbnailAsync='thumbnail',GetExtentsSize='extentsSize',GetNetworkPing='ping',GetValue='value',GetObjects='objects',GetConnectedParts='connectedParts',GetDescendants='descendants',GetDebugId='debugId',FindFirstAncestor='ancestor',FindFirstChildWhichIsA='child',FindFirstAncestorWhichIsA='ancestor',Wait='eventValue',GetFocusedTextBox='focusedTextBox',GetMouseLocation='mousePosition',WorldToViewportPoint='viewportPoint',ViewportPointToRay='ray',GetMass='mass',GetProductInfo='productInfo',GetPlayerFromCharacter='player',GetHumanoidDescriptionFromUserId='description',GetRankInGroup='rank',GetRoleInGroup='role'}
for k,v in pairs(extra) do methods[k]=v end
local extraCalls={['math.sin']='sine',['math.cos']='cosine',['math.atan2']='angle',['math.rad']='radians',['math.deg']='degrees',['math.noise']='noise',['math.sign']='sign',['math.log']='logValue',['math.exp']='exponential',['bit32.band']='maskedBits',['bit32.bor']='combinedBits',['bit32.extract']='bitField',['utf8.len']='characterCount',['utf8.codepoint']='codepoint',['coroutine.create']='thread',['coroutine.running']='thread',['task.spawn']='thread',['task.defer']='thread',['task.delay']='thread',['os.time']='unixTime',['os.date']='dateText',['Vector2.fromOffset']='offset',['Rect.new']='rectangle',['NumberRange.new']='range',['NumberSequence.new']='numberSequence',['ColorSequence.new']='colorSequence',['BrickColor.new']='brickColor',['CFrame.lookAt']='lookTransform',['CFrame.fromMatrix']='transform',['PhysicalProperties.new']='physicalProperties',['DateTime.now']='dateTime',['Random.new']='randomGenerator'}
for k,v in pairs(extraCalls) do calls[k]=v end
function H.infer(rhs)
    local method=rhs:match(':([%a_][%w_]*)%s*%(')
    if method and methods[method] then return methods[method] end
    local call=rhs:match('^([%a_][%w_%.]*)%s*%(')
    if call and calls[call] then return calls[call] end
    if rhs=='script.Parent' then return 'RootGui' end
    if rhs:match('^#%s*[%a_][%w_%.]*$') then return 'count' end
    if rhs:match('^%{%s*%}$') then return 'items' end
    if rhs:match('^%{%s*') then return 'values' end
    if rhs=='true' or rhs=='false' then return 'flag' end
    if rhs:match('^["\']') then return 'text' end
    if tonumber(rhs) then return 'numberValue' end
    if rhs:match('^not%s') then return 'isDisabled' end
    local property=rhs:match('%.([%a_][%w_]*)$')
    if property and props[property] then return props[property] end
    if rhs:match('^[%a_][%w_]*%s*[%+%-%*/%%^]') then return 'computedValue' end
    return Modules.DomainHints.infer(rhs)
end
return H
