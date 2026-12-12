-- Exp++ Classic V9 | Pure Luau | authorized project inspector
local Modules = {}
Modules.Config = (function()
return {Version='9.0.0',MaxObjects=20000,MaxScripts=3000,Batch=80,MaxSource=180000,CacheEntries=8,PageSize=20,CodePage=60}

end)()
Modules.Access = (function()
local A={}
function A.personal(creatorType,creatorId,userId)
    return creatorType=='User' and type(userId)=='number' and userId>0 and creatorId==userId
end
function A.owned()
    if not game then return false end
    local p=game:GetService('Players').LocalPlayer
    return p~=nil and A.personal(game.CreatorType.Name,game.CreatorId,p.UserId)
end
return A

end)()
Modules.NativeSource = (function()
local N={busy=false}
-- Optional, read-only adapter for scripts in a personally owned experience.
function N.available() return type(decompile)=='function' end
function N.read(object)
    if not Modules.Access.owned() then return nil,'Native source is available only in your personally owned place.' end
    if not object or not object.Parent or not (object:IsA('LocalScript') or object:IsA('ModuleScript') or (object:IsA('Script') and object.RunContext==Enum.RunContext.Client)) then return nil,'Select a live client script.' end
    if not N.available() then return nil,'Native decompiler is unavailable. Paste your own source instead.' end
    if N.busy then return nil,'A native read is already running.' end
    N.busy=true
    local ok,result=pcall(decompile,object)
    N.busy=false
    if not ok then return nil,'Native reader: '..tostring(result) end
    if type(result)~='string' or #result==0 then return nil,'Native reader returned no text.' end
    return result,'Native reader (owned experience); fidelity unverified'
end
return N

end)()
Modules.SourceProvider = (function()
local S={}
function S.open(record,studio)
    if type(record.source)=='string' then return record.source,'Supplied source' end
    local o=record.object
    if not o or not o.Parent then return nil,'Object removed' end
    if not o:IsA('LuaSourceContainer') then return nil,'Select a script or use Properties' end
    if studio then
        local ok,text=pcall(function() return game:GetService('ScriptEditorService'):GetEditorSource(o) end)
        if ok and type(text)=='string' then return text,'Studio editor source' end
    end
    local supplied=o:GetAttribute('SourceText')
    if type(supplied)=='string' then return supplied,'Explicitly supplied source' end
    if not studio and Modules.Access.owned() then return Modules.NativeSource.read(o) end
    return nil,'No supplied source. Paste your own code or attach SourceText.'
end
return S

end)()
Modules.Roots = (function()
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

end)()
Modules.Query = (function()
local Q={}
function Q.matches(r,query)
    for term in query:lower():gmatch('%S+') do
        local neg=term:sub(1,1)=='!';if neg then term=term:sub(2) end
        local key,val=term:match('^(%a+):(.+)$');local yes
        if key=='class' then yes=r.class:lower()==val
        elseif key=='name' then yes=(r.name or r.path):lower():find(val,1,true)~=nil
        elseif key=='path' then yes=r.path:lower():find(val,1,true)~=nil
        else yes=r.path:lower():find(term,1,true)~=nil end
        if yes==neg then return false end
    end
    return true
end
return Q

end)()
Modules.OriginFilter = (function()
local F={}
local systemNames={PlayerModule=true,PlayerScriptsLoader=true,RbxCharacterSounds=true,ChatScript=true,BubbleChat=true,Freecam=true}
function F.isSystem(name,path)
    if name=='ExpPlus' and path:find('PlayerGui',1,true) then return true end
    if not path:find('.PlayerScripts.',1,true) then return false end
    for segment in path:gmatch('[^.]+') do if systemNames[segment] then return true end end
    return false
end
return F

end)()
Modules.Tree = (function()
local T={}
function T.collect(roots,alive,progress,includeSystem)
    local C=Modules.Config;local players=game:GetService("Players");local result,stack,seen={},{},{};local count=0
    for i=#roots,1,-1 do stack[#stack+1]={object=roots[i],depth=0} end
    while #stack>0 and count<C.MaxObjects do
        if not alive() then return {},true end
        local r=table.remove(stack);local o=r.object
        if not seen[o] and o.Parent and (includeSystem or not Modules.OriginFilter.isSystem(o.Name,o:GetFullName())) and not (o:IsA("Model") and players:GetPlayerFromCharacter(o)) then
            seen[o]=true;count+=1
            r.name=o.Name;r.path=o:GetFullName();r.class=o.ClassName
            local ok,kids=pcall(function() return o:GetChildren() end);kids=ok and kids or {}
            table.sort(kids,function(a,b) return a.Name<b.Name end)
            r.hasChildren=#kids>0;result[#result+1]=r
            for i=#kids,1,-1 do if #stack+count>=C.MaxObjects then break end;stack[#stack+1]={object=kids[i],depth=r.depth+1} end
            if count%C.Batch==0 then progress(count);task.wait() end
        end
    end
    return result,#stack>0 or count>=C.MaxObjects
end
function T.visible(records,expanded,query,filter,stars)
    local out={};local hiddenDepth=nil;query=query:lower()
    for _,r in ipairs(records) do
        if hiddenDepth and r.depth<=hiddenDepth then hiddenDepth=nil end
        local searching=query~='' or filter~='All'
        if (searching or not hiddenDepth) and (typeof(r.object)~="Instance" or r.object.Parent) and Modules.Query.matches(r,query) then
            local matches=filter=='All' or filter==r.class or (filter=='Scripts' and (r.class=='LocalScript' or r.class=='ModuleScript' or r.class=='Script')) or (filter=='Stars' and stars[r.object])
            if matches then out[#out+1]=r end
        end
        if not searching and not hiddenDepth and r.hasChildren and not expanded[r.object] then hiddenDepth=r.depth end
    end
    return out
end
return T

end)()
Modules.PropertySchema = (function()
return {
["Accessory"]={"Accoutrement",{{"AccessoryType","Data","AccessoryType",true}}},
["AccessoryDescription"]={"Instance",{{"AccessoryType","Data","AccessoryType",true},{"AssetId","Data","int64",true},{"Instance","Data","Instance",true},{"IsLayered","Data","boolean",true},{"Order","Data","int",true},{"Position","Data","Vector3",true},{"Rotation","Data","Vector3",true},{"Scale","Data","Vector3",true}}},
["Accoutrement"]={"Instance",{{"AttachmentPoint","Transform","CFrame",true}}},
["Actor"]={"Model",{}},
["AdGui"]={"SurfaceGuiBase",{{"AdShape","Data","AdShape",true},{"EnableVideoAds","Data","boolean",true},{"FallbackImage","Appearance","ContentId",true},{"FallbackImageContent","Appearance","Content",true},{"Status","Behavior","AdUnitStatus",false}}},
["AdPortal"]={"Instance",{{"Status","Behavior","AdUnitStatus",false}}},
["AdService"]={"Instance",{}},
["AdvancedDragger"]={"Instance",{}},
["AirController"]={"ControllerBase",{{"BalanceMaxTorque","Balance","float",true},{"BalanceSpeed","Balance","float",true},{"MaintainAngularMomentum","Turn","boolean",true},{"MaintainLinearMomentum","Movement","boolean",true},{"MoveMaxForce","Movement","float",true},{"TurnMaxTorque","Turn","float",true},{"TurnSpeedFactor","Turn","float",true}}},
["AlignOrientation"]={"Constraint",{{"AlignType","AlignOrientation","AlignType",true},{"CFrame","TargetOrientation","CFrame",true},{"LookAtPosition","TargetOrientation","Vector3",true},{"MaxAngularVelocity","Compliance","float",true},{"MaxTorque","Compliance","float",true},{"Mode","AlignmentMode","OrientationAlignmentMode",true},{"PrimaryAxis","TargetOrientation","Vector3",true},{"PrimaryAxisOnly","AlignOrientation","boolean",true},{"ReactionTorqueEnabled","AlignOrientation","boolean",true},{"Responsiveness","Compliance","float",true},{"RigidityEnabled","AlignOrientation","boolean",true},{"SecondaryAxis","TargetOrientation","Vector3",true}}},
["AlignPosition"]={"Constraint",{{"ApplyAtCenterOfMass","AlignPosition","boolean",true},{"ForceLimitMode","Compliance","ForceLimitMode",true},{"ForceRelativeTo","Compliance","ActuatorRelativeTo",true},{"MaxAxesForce","Compliance","Vector3",true},{"MaxForce","Compliance","float",true},{"MaxVelocity","Compliance","float",true},{"Mode","AlignmentMode","PositionAlignmentMode",true},{"Position","AlignPosition","Vector3",true},{"ReactionForceEnabled","AlignPosition","boolean",true},{"Responsiveness","Compliance","float",true},{"RigidityEnabled","AlignPosition","boolean",true}}},
["AnalyticsService"]={"Instance",{}},
["AngularVelocity"]={"Constraint",{{"AngularVelocity","Torque","Vector3",true},{"MaxTorque","Torque","float",true},{"ReactionTorqueEnabled","Torque","boolean",true},{"RelativeTo","Torque","ActuatorRelativeTo",true}}},
["Animation"]={"Instance",{{"AnimationContent","Data","Content",true},{"AnimationId","Data","ContentId",true}}},
["AnimationClip"]={"Instance",{{"Length","Data","float",false},{"Loop","Data","boolean",true},{"Priority","Data","AnimationPriority",true}}},
["AnimationClipProvider"]={"Instance",{}},
["AnimationConstraint"]={"Constraint",{{"AngularDamping","Compliance","float",true},{"AngularStrength","Compliance","float",true},{"IsKinematic","Data","boolean",true},{"LinearDamping","Compliance","float",true},{"LinearStrength","Compliance","float",true},{"MaxForce","Compliance","float",true},{"MaxTorque","Compliance","float",true},{"Transform","Data","CFrame",true}}},
["AnimationController"]={"Instance",{}},
["AnimationNodeDefinition"]={"Instance",{{"NodeId","Data","string",true},{"NodeType","Animation","AnimationNodeType",true}}},
["AnimationPlayer"]={"Instance",{{"AnimationContent","Animation","Content",true},{"AutoPlay","Playback","boolean",true},{"Enabled","Playback","boolean",true},{"IsPlaying","Playback","boolean",false},{"Loop","Playback","boolean",true},{"Speed","Playback","float",true},{"TimePosition","Playback","double",true}}},
["AnimationRigData"]={"Instance",{}},
["AnimationTrack"]={"Instance",{{"Animation","Data","Animation",false},{"IsPlaying","Data","boolean",false},{"Length","Data","float",false},{"Looped","Data","boolean",true},{"Priority","Data","AnimationPriority",true},{"Speed","Data","float",false},{"TimePosition","Data","float",true},{"WeightCurrent","Data","float",false},{"WeightTarget","Data","float",false}}},
["AnimationValueNodeDefinition"]={"Instance",{{"NodeId","Data","string",true},{"NodeType","Animation","AnimationValueNodeType",true}}},
["AnimationValueOutputDefinition"]={"Instance",{}},
["Animator"]={"Instance",{{"EvaluationThrottled","Behavior","boolean",false},{"PreferLodEnabled","Behavior","boolean",true}}},
["ArcHandles"]={"HandlesBase",{{"Axes","Data","Axes",true}}},
["AssetDeliveryProxy"]={"Instance",{{"Interface","Data","string",true},{"Port","Data","int",true},{"StartServer","Data","boolean",true}}},
["AssetPatchSettings"]={"Instance",{{"ContentId","Data","string",true},{"OutputPath","Data","string",true},{"PatchId","Data","string",true}}},
["AssetService"]={"Instance",{}},
["Atmosphere"]={"Instance",{{"Color","State","Color3",true},{"Decay","State","Color3",true},{"Density","Appearance","float",true},{"Glare","State","float",true},{"Haze","State","float",true},{"Offset","Appearance","float",true},{"StartDistance","Appearance","float",true}}},
["AtmosphereSensor"]={"SensorBase",{{"AirDensity","Output","float",false},{"RelativeWindVelocity","Output","Vector3",false}}},
["Attachment"]={"Instance",{{"Axis","Derived Data","Vector3",true},{"CFrame","Transform","CFrame",true},{"SecondaryAxis","Derived Data","Vector3",true},{"Visible","Appearance","boolean",true},{"WorldAxis","Derived World Data","Vector3",true},{"WorldCFrame","Derived World Data","CFrame",true},{"WorldSecondaryAxis","Derived World Data","Vector3",true}}},
["AudioAnalyzer"]={"Instance",{{"PeakLevel","Metering","float",false},{"RmsLevel","Metering","float",false},{"SpectrumEnabled","Metering","boolean",true},{"WindowSize","State","AudioWindowSize",true}}},
["AudioChannelMixer"]={"Instance",{{"Layout","State","AudioChannelLayout",true}}},
["AudioChannelSplitter"]={"Instance",{{"Layout","State","AudioChannelLayout",true}}},
["AudioChorus"]={"Instance",{{"Bypass","State","boolean",true},{"Depth","State","float",true},{"Mix","State","float",true},{"Rate","State","float",true}}},
["AudioCompressor"]={"Instance",{{"Attack","State","float",true},{"Bypass","State","boolean",true},{"MakeupGain","State","float",true},{"Ratio","State","float",true},{"Release","State","float",true},{"Threshold","State","float",true}}},
["AudioDeviceInput"]={"Instance",{{"AccessType","Permissions","AccessModifierType",true},{"Active","Recording","boolean",false},{"Muted","Recording","boolean",true},{"Player","Recording","Player",true},{"Volume","State","float",true}}},
["AudioDeviceOutput"]={"Instance",{{"Player","State","Player",true}}},
["AudioDistortion"]={"Instance",{{"Bypass","State","boolean",true},{"Level","State","float",true}}},
["AudioEcho"]={"Instance",{{"Bypass","State","boolean",true},{"DelayTime","State","float",true},{"DryLevel","State","float",true},{"Feedback","State","float",true},{"RampTime","State","float",true},{"WetLevel","State","float",true}}},
["AudioEmitter"]={"Instance",{{"AcousticSimulationEnabled","Simulation","boolean",true},{"AudioInteractionGroup","Interactions","string",true},{"DistanceAttenuationBounds","Emission","NumberRange",true},{"DistanceAttenuationMode","Emission","DistanceAttenuationMode",true},{"PositionInstance","Emission","Instance",true},{"PositionType","Emission","EmitterPositionType",true}}},
["AudioEqualizer"]={"Instance",{{"Bypass","State","boolean",true},{"HighGain","State","float",true},{"LowGain","State","float",true},{"MidGain","State","float",true},{"MidRange","State","NumberRange",true}}},
["AudioFader"]={"Instance",{{"Bypass","State","boolean",true},{"Volume","State","float",true}}},
["AudioFilter"]={"Instance",{{"Bypass","State","boolean",true},{"FilterType","State","AudioFilterType",true},{"Frequency","State","float",true},{"Gain","State","float",true},{"Q","State","float",true}}},
["AudioFlanger"]={"Instance",{{"Bypass","State","boolean",true},{"Depth","State","float",true},{"Mix","State","float",true},{"Rate","State","float",true}}},
["AudioGate"]={"Instance",{{"Attack","State","float",true},{"Bypass","State","boolean",true},{"Release","State","float",true},{"Threshold","State","NumberRange",true}}},
["AudioLimiter"]={"Instance",{{"Bypass","State","boolean",true},{"MaxLevel","State","float",true},{"Release","State","float",true}}},
["AudioListener"]={"Instance",{{"AcousticSimulationEnabled","Simulation","boolean",true},{"AudioInteractionGroup","Interactions","string",true},{"PositionInstance","Listening","Instance",true},{"PositionType","Listening","ListenerPositionType",true}}},
["AudioPages"]={"Pages",{}},
["AudioPitchShifter"]={"Instance",{{"Bypass","State","boolean",true},{"Pitch","State","float",true},{"WindowSize","State","AudioWindowSize",true}}},
["AudioPlayer"]={"Instance",{{"Asset","Asset","ContentId",true},{"AudioContent","Asset","Content",true},{"AutoLoad","Asset","boolean",true},{"AutoPlay","Playback","boolean",true},{"IsPlaying","Playback","boolean",false},{"IsReady","Asset","boolean",false},{"Looping","Playback","boolean",true},{"LoopRegion","Regions","NumberRange",true},{"PlaybackRegion","Regions","NumberRange",true},{"PlaybackSpeed","Playback","double",true},{"TimeLength","Asset","double",false},{"TimePosition","Playback","double",true},{"Volume","State","float",true}}},
["AudioRecorder"]={"Instance",{{"IsRecording","State","boolean",false},{"Layout","State","AudioChannelLayout",true},{"TimeLength","Data","double",false}}},
["AudioReverb"]={"Instance",{{"Bypass","State","boolean",true},{"DecayRatio","State","float",true},{"DecayTime","State","float",true},{"Density","State","float",true},{"Diffusion","State","float",true},{"DryLevel","State","float",true},{"EarlyDelayTime","State","float",true},{"HighCutFrequency","State","float",true},{"LateDelayTime","State","float",true},{"LowShelfFrequency","State","float",true},{"LowShelfGain","State","float",true},{"ReferenceFrequency","State","float",true},{"WetLevel","State","float",true}}},
["AudioSearchParams"]={"Instance",{{"Album","Data","string",true},{"Artist","Data","string",true},{"AudioSubType","Data","AudioSubType",true},{"MaxDuration","Data","int",true},{"MaxPageSize","Data","int",true},{"MinDuration","Data","int",true},{"SearchKeyword","Data","string",true},{"SortType","Data","AudioSortType",true},{"Tag","Data","string",true},{"Title","Data","string",true}}},
["AudioSpeechToText"]={"Instance",{{"Enabled","State","boolean",true},{"Text","State","string",true},{"VoiceDetected","State","boolean",false}}},
["AudioStreamReader"]={"Instance",{{"Layout","State","AudioChannelLayout",true},{"SampleFormat","State","AudioSampleFormat",false},{"SampleRate","State","int",false},{"WindowSize","State","AudioWindowSize",true}}},
["AudioStreamWriter"]={"Instance",{{"Layout","State","AudioChannelLayout",true},{"SampleFormat","State","AudioSampleFormat",false},{"SampleRate","State","int",false},{"WindowSize","State","AudioWindowSize",true}}},
["AudioTextToSpeech"]={"Instance",{{"AutoLocalize","Asset","boolean",true},{"IsLoaded","Asset","boolean",false},{"IsPlaying","Playback","boolean",false},{"Looping","Playback","boolean",true},{"Pitch","Asset","float",true},{"PlaybackSpeed","Playback","float",true},{"Speed","Asset","float",true},{"Text","Asset","string",true},{"TimeLength","Asset","double",false},{"TimePosition","Playback","double",true},{"VoiceId","Asset","string",true},{"Volume","State","float",true}}},
["AudioTremolo"]={"Instance",{{"Bypass","State","boolean",true},{"Depth","State","float",true},{"Duty","State","float",true},{"Frequency","State","float",true},{"Shape","State","float",true},{"Skew","State","float",true},{"Square","State","float",true}}},
["AvatarAccessoryRules"]={"Instance",{{"AccessoryMode","Data","AvatarSettingsAccessoryMode",true},{"BackAccessoryOverride","Data","int64",true},{"EnableEmissives","Data","boolean",true},{"EnableSound","Data","boolean",true},{"EnableSpawnEffects","Data","boolean",true},{"EnableVFX","Data","boolean",true},{"FaceAccessoryOverride","Data","int64",true},{"FrontAccessoryOverride","Data","int64",true},{"HairAccessoryOverride","Data","int64",true},{"HeadAccessoryOverride","Data","int64",true},{"LimitBounds","Data","Vector3",true},{"LimitMethod","Data","AvatarSettingsAccessoryLimitMethod",true},{"NeckAccessoryOverride","Data","int64",true},{"ShoulderAccessoryOverride","Data","int64",true},{"WaistAccessoryOverride","Data","int64",true}}},
["AvatarAnimationRules"]={"Instance",{{"AnimationPacksMode","Data","AvatarSettingsAnimationPacksMode",true},{"CheerEmoteOverride","Data","int64",true},{"ClimbAnimationOverride","Data","int64",true},{"Dance2EmoteOverride","Data","int64",true},{"Dance3EmoteOverride","Data","int64",true},{"DanceEmoteOverride","Data","int64",true},{"FallAnimationOverride","Data","int64",true},{"IdleAltAnimationOverride","Data","int64",true},{"IdleAnimationOverride","Data","int64",true},{"JumpAnimationOverride","Data","int64",true},{"LaughEmoteOverride","Data","int64",true},{"MoodAnimationOverride","Data","int64",true},{"PointEmoteOverride","Data","int64",true},{"RunAnimationOverride","Data","int64",true},{"SwimAnimationOverride","Data","int64",true},{"SwimIdleAnimationOverride","Data","int64",true},{"WalkAnimationOverride","Data","int64",true},{"WaveEmoteOverride","Data","int64",true}}},
["AvatarBodyRules"]={"Instance",{{"AvatarType","Data","GameAvatarType",true},{"BuildMode","Data","AvatarSettingsBuildMode",true},{"CustomBuildBodyType","Data","NumberRange",true},{"CustomBuildHead","Data","NumberRange",true},{"CustomBuildHeight","Data","NumberRange",true},{"CustomBuildProportions","Data","NumberRange",true},{"CustomBuildWidth","Data","NumberRange",true},{"CustomWorldHeight","Data","NumberRange",true},{"HeadOverride","Data","int64",true},{"LeftArmOverride","Data","int64",true},{"LeftLegOverride","Data","int64",true},{"RightArmOverride","Data","int64",true},{"RightLegOverride","Data","int64",true},{"ScaleMode","Data","AvatarSettingsScaleMode",true},{"TorsoOverride","Data","int64",true}}},
["AvatarClothingRules"]={"Instance",{{"ClassicPantsOverride","Data","int64",true},{"ClassicShirtOverride","Data","int64",true},{"ClassicTShirtOverride","Data","int64",true},{"ClothingMode","Data","AvatarSettingsClothingMode",true},{"DressSkirtAccessoryOverride","Data","int64",true},{"JacketAccessoryOverride","Data","int64",true},{"LeftShoeAccessoryOverride","Data","int64",true},{"LimitBounds","Data","Vector3",true},{"PantsAccessoryOverride","Data","int64",true},{"RightShoeAccessoryOverride","Data","int64",true},{"ShirtAccessoryOverride","Data","int64",true},{"ShortsAccessoryOverride","Data","int64",true},{"SweaterAccessoryOverride","Data","int64",true},{"TShirtAccessoryOverride","Data","int64",true}}},
["AvatarCollisionRules"]={"Instance",{{"BodyPartsCollidableOnDeath","Data","boolean",true},{"CollisionMode","Data","AvatarSettingsCollisionMode",true},{"HitboxSize","Data","Vector3",true},{"SingleColliderSize","Data","Vector3",true},{"TouchAndQueryDetectionMode","Data","AvatarSettingsTouchAndQueryDetectionMode",true}}},
["AvatarCreationService"]={"Instance",{}},
["AvatarEditorService"]={"Instance",{}},
["AvatarRules"]={"Instance",{}},
["Backpack"]={"Instance",{}},
["BackpackItem"]={"Model",{{"TextureContent","Data","Content",true},{"TextureId","Data","ContentId",true}}},
["BadgeService"]={"Instance",{}},
["BallSocketConstraint"]={"Constraint",{{"LimitsEnabled","BallSocket","boolean",true},{"MaxFrictionTorque","Friction","float",true},{"Radius","Appearance","float",true},{"Restitution","Limits","float",true},{"TwistLimitsEnabled","Limits","boolean",true},{"TwistLowerAngle","TwistLimits","float",true},{"TwistUpperAngle","TwistLimits","float",true},{"UpperAngle","Limits","float",true}}},
["BanHistoryPages"]={"Pages",{}},
["BaseCoreGuiConfiguration"]={"Instance",{{"Enabled","State","boolean",true}}},
["BasePart"]={"PVInstance",{{"Position","Transform","Vector3",true},{"Orientation","Transform","Vector3",true},{"Anchored","Part","boolean",true},{"AssemblyAngularVelocity","Assembly","Vector3",true},{"AssemblyCenterOfMass","Assembly","Vector3",false},{"AssemblyLinearVelocity","Assembly","Vector3",true},{"AssemblyMass","Assembly","float",false},{"AssemblyRootPart","Assembly","BasePart",false},{"AudioCanCollide","Collision","boolean",true},{"BackSurface","Surface","SurfaceType",true},{"BottomSurface","Surface","SurfaceType",true},{"BrickColor","Appearance","BrickColor",true},{"CanCollide","Collision","boolean",true},{"CanQuery","Collision","boolean",true},{"CanTouch","Collision","boolean",true},{"CastShadow","Appearance","boolean",true},{"CenterOfMass","Part","Vector3",false},{"CFrame","Transform","CFrame",true},{"CollisionGroup","Collision","string",true},{"Color","Appearance","Color3",true},{"CurrentPhysicalProperties","Part","PhysicalProperties",false},{"CustomPhysicalProperties","Part","PhysicalProperties",true},{"EnableFluidForces","Behavior","boolean",true},{"ExtentsCFrame","Transform","CFrame",false},{"ExtentsSize","Transform","Vector3",false},{"FrontSurface","Surface","SurfaceType",true},{"LeftSurface","Surface","SurfaceType",true},{"Locked","Data","boolean",true},{"Mass","Part","float",false},{"Massless","Part","boolean",true},{"Material","Appearance","Material",true},{"MaterialVariant","Appearance","string",true},{"PivotOffset","Pivot","CFrame",true},{"Reflectance","Appearance","float",true},{"ResizeableFaces","Data","Faces",false},{"ResizeIncrement","Data","int",false},{"RightSurface","Surface","SurfaceType",true},{"RootPriority","Part","int",true},{"Rotation","Data","Vector3",true},{"Size","Transform","Vector3",true},{"TopSurface","Surface","SurfaceType",true},{"Transparency","Appearance","float",true}}},
["BasePlayerGui"]={"Instance",{}},
["BaseRemoteEvent"]={"Instance",{}},
["BaseScript"]={"LuaSourceContainer",{{"Disabled","Behavior","boolean",true},{"Enabled","Behavior","boolean",true},{"RunContext","Behavior","RunContext",true}}},
["BaseWrap"]={"Instance",{{"CageMeshContent","Appearance","Content",true},{"CageMeshId","Appearance","ContentId",true},{"CageOrigin","Appearance","CFrame",true},{"CageOriginWorld","Data","CFrame",false},{"ImportOrigin","Appearance","CFrame",true},{"ImportOriginWorld","Data","CFrame",false}}},
["Beam"]={"Instance",{{"Attachment0","Shape","Attachment",true},{"Attachment1","Shape","Attachment",true},{"Brightness","Appearance","float",true},{"Color","Appearance","ColorSequence",true},{"CurveSize0","Shape","float",true},{"CurveSize1","Shape","float",true},{"Enabled","Appearance","boolean",true},{"FaceCamera","Shape","boolean",true},{"LightEmission","Appearance","float",true},{"LightInfluence","Appearance","float",true},{"Segments","Shape","int",true},{"Texture","Appearance","ContentId",true},{"TextureContent","Appearance","Content",true},{"TextureLength","Appearance","float",true},{"TextureMode","Appearance","TextureMode",true},{"TextureSpeed","Appearance","float",true},{"Transparency","Appearance","NumberSequence",true},{"Width0","Shape","float",true},{"Width1","Shape","float",true},{"ZOffset","Appearance","float",true}}},
["BevelMesh"]={"DataModelMesh",{}},
["BillboardGui"]={"LayerCollector",{{"Active","Data","boolean",true},{"Adornee","Data","Instance",true},{"AlwaysOnTop","Data","boolean",true},{"Brightness","Data","float",true},{"ClipsDescendants","Behavior","boolean",true},{"CurrentDistance","Data","float",false},{"DistanceStep","Data","float",true},{"ExtentsOffset","Data","Vector3",true},{"ExtentsOffsetWorldSpace","Data","Vector3",true},{"LightInfluence","Data","float",true},{"MaxDistance","Data","float",true},{"PlayerToHideFrom","Data","Instance",true},{"Size","Data","UDim2",true},{"SizeOffset","Data","Vector2",true},{"StudsOffset","Data","Vector3",true},{"StudsOffsetWorldSpace","Data","Vector3",true}}},
["BinaryStringValue"]={"ValueBase",{}},
["BindableEvent"]={"Instance",{}},
["BindableFunction"]={"Instance",{}},
["BlockMesh"]={"BevelMesh",{}},
["BloomEffect"]={"PostEffect",{{"Intensity","State","float",true},{"Size","State","float",true},{"Threshold","State","float",true}}},
["BlurEffect"]={"PostEffect",{{"Size","State","float",true}}},
["BodyAngularVelocity"]={"BodyMover",{{"AngularVelocity","Goals","Vector3",true},{"MaxTorque","Goals","Vector3",true},{"P","Goals","float",true}}},
["BodyColors"]={"CharacterAppearance",{{"HeadColor","Appearance","BrickColor",true},{"HeadColor3","Appearance","Color3",true},{"LeftArmColor","Appearance","BrickColor",true},{"LeftArmColor3","Appearance","Color3",true},{"LeftLegColor","Appearance","BrickColor",true},{"LeftLegColor3","Appearance","Color3",true},{"RightArmColor","Appearance","BrickColor",true},{"RightArmColor3","Appearance","Color3",true},{"RightLegColor","Appearance","BrickColor",true},{"RightLegColor3","Appearance","Color3",true},{"TorsoColor","Appearance","BrickColor",true},{"TorsoColor3","Appearance","Color3",true}}},
["BodyForce"]={"BodyMover",{{"Force","Goals","Vector3",true}}},
["BodyGyro"]={"BodyMover",{{"CFrame","Goals","CFrame",true},{"D","Goals","float",true},{"MaxTorque","Goals","Vector3",true},{"P","Goals","float",true}}},
["BodyMover"]={"Instance",{}},
["BodyPartDescription"]={"Instance",{{"AssetId","Data","int64",true},{"BodyPart","Data","BodyPart",true},{"Color","Data","Color3",true},{"HeadShape","Data","string",true},{"Instance","Data","Instance",true}}},
["BodyPosition"]={"BodyMover",{{"D","Goals","float",true},{"MaxForce","Goals","Vector3",true},{"P","Goals","float",true},{"Position","Goals","Vector3",true}}},
["BodyThrust"]={"BodyMover",{{"Force","Goals","Vector3",true},{"Location","Goals","Vector3",true}}},
["BodyVelocity"]={"BodyMover",{{"MaxForce","Goals","Vector3",true},{"P","Goals","float",true},{"Velocity","Goals","Vector3",true}}},
["Bone"]={"Attachment",{{"Transform","Transform","CFrame",true},{"TransformedWorldCFrame","Derived World Data","CFrame",false}}},
["BoolValue"]={"ValueBase",{{"Value","Data","boolean",true}}},
["BoxHandleAdornment"]={"HandleAdornment",{{"DoubleSided","Appearance","boolean",true},{"Shading","Data","AdornShading",true},{"Size","Data","Vector3",true}}},
["BrickColorValue"]={"ValueBase",{{"Value","Data","BrickColor",true}}},
["BrowserService"]={"Instance",{}},
["BubbleChatConfiguration"]={"TextChatConfigurations",{{"AdorneeName","Behavior","string",true},{"BackgroundColor3","Appearance","Color3",true},{"BackgroundTransparency","Appearance","double",true},{"BubbleDuration","Behavior","float",true},{"BubblesSpacing","Behavior","float",true},{"Enabled","Behavior","boolean",true},{"FontFace","Appearance","Datatype.Font",true},{"LocalPlayerStudsOffset","Behavior","Vector3",true},{"MaxBubbles","Behavior","float",true},{"MaxDistance","Behavior","float",true},{"MinimizeDistance","Behavior","float",true},{"TailVisible","Appearance","boolean",true},{"TextColor3","Appearance","Color3",true},{"TextSize","Appearance","int64",true},{"VerticalStudsOffset","Behavior","float",true}}},
["BubbleChatMessageProperties"]={"TextChatMessageProperties",{{"BackgroundColor3","Appearance","Color3",true},{"BackgroundTransparency","Appearance","double",true},{"FontFace","Appearance","Datatype.Font",true},{"TailVisible","Appearance","boolean",true},{"TextColor3","Appearance","Color3",true},{"TextSize","Appearance","int64",true}}},
["BuoyancySensor"]={"SensorBase",{{"FullySubmerged","Output","boolean",true},{"TouchingSurface","Output","boolean",true}}},
["CFrameValue"]={"ValueBase",{{"Value","Data","CFrame",true}}},
["CacheableContentProvider"]={"Instance",{}},
["Camera"]={"PVInstance",{{"CameraSubject","Camera","Instance",true},{"CameraType","Camera","CameraType",true},{"CFrame","Data","CFrame",true},{"DiagonalFieldOfView","Camera","float",true},{"FieldOfView","Camera","float",true},{"FieldOfViewMode","Camera","FieldOfViewMode",true},{"Focus","Data","CFrame",true},{"HeadLocked","Data","boolean",true},{"HeadScale","Data","float",true},{"MaxAxisFieldOfView","Camera","float",true},{"NearPlaneZ","Data","float",false},{"OrthographicMode","Camera","OrthographicMode",true},{"OrthographicSize","Camera","float",true},{"ProjectionType","Camera","ProjectionType",true},{"ViewportSize","Data","Vector2",false},{"ViewStretch","Camera","float",true},{"VRTiltAndRollEnabled","Data","boolean",true}}},
["CanvasGroup"]={"GuiObject",{{"GroupColor3","Appearance","Color3",true},{"GroupTransparency","Appearance","float",true}}},
["Capture"]={"Object",{{"CaptureTime","Data","DateTime",false},{"CaptureType","Data","CaptureType",false},{"LocalId","Data","string",false},{"SourcePlaceId","Data","int64",false},{"SourceUniverseId","Data","int64",false}}},
["CaptureService"]={"Instance",{}},
["CapturesPages"]={"Pages",{}},
["CapturesViewConfiguration"]={"BaseCoreGuiConfiguration",{{"Open","State","boolean",true}}},
["CatalogPages"]={"Pages",{}},
["ChangeHistoryService"]={"Instance",{}},
["ChannelTabsConfiguration"]={"TextChatConfigurations",{{"AbsolutePosition","Data","Vector2",false},{"AbsoluteSize","Data","Vector2",false},{"BackgroundColor3","Appearance","Color3",true},{"BackgroundTransparency","Appearance","double",true},{"Enabled","Behavior","boolean",true},{"FontFace","Appearance","Datatype.Font",true},{"HoverBackgroundColor3","Appearance","Color3",true},{"SelectedTabTextColor3","Appearance","Color3",true},{"TextColor3","Appearance","Color3",true},{"TextSize","Appearance","int64",true},{"TextStrokeColor3","Appearance","Color3",true},{"TextStrokeTransparency","Appearance","double",true}}},
["CharacterAppearance"]={"Instance",{}},
["CharacterMesh"]={"CharacterAppearance",{{"BaseTextureContent","Data","Content",true},{"BaseTextureId","Data","int64",true},{"BodyPart","Data","BodyPart",true},{"MeshContent","Data","Content",true},{"MeshId","Data","int64",true},{"OverlayTextureContent","Data","Content",true},{"OverlayTextureId","Data","int64",true}}},
["Chat"]={"Instance",{{"BubbleChatEnabled","Behavior","boolean",true},{"LoadDefaultChat","Behavior","boolean",true}}},
["ChatInputBarConfiguration"]={"TextChatConfigurations",{{"AbsolutePosition","Data","Vector2",false},{"AbsoluteSize","Data","Vector2",false},{"AutocompleteEnabled","Behavior","boolean",true},{"BackgroundColor3","Appearance","Color3",true},{"BackgroundTransparency","Appearance","double",true},{"Enabled","Behavior","boolean",true},{"FontFace","Appearance","Datatype.Font",true},{"IsFocused","Data","boolean",false},{"KeyboardKeyCode","Behavior","KeyCode",true},{"PlaceholderColor3","Appearance","Color3",true},{"TargetTextChannel","Data","TextChannel",true},{"TextBox","Data","TextBox",true},{"TextColor3","Appearance","Color3",true},{"TextSize","Appearance","int64",true},{"TextStrokeColor3","Appearance","Color3",true},{"TextStrokeTransparency","Appearance","double",true}}},
["ChatWindowConfiguration"]={"TextChatConfigurations",{{"AbsolutePosition","Data","Vector2",false},{"AbsoluteSize","Data","Vector2",false},{"BackgroundColor3","Appearance","Color3",true},{"BackgroundTransparency","Appearance","double",true},{"Enabled","Behavior","boolean",true},{"FontFace","Appearance","Datatype.Font",true},{"HeightScale","Behavior","float",true},{"HorizontalAlignment","Data","HorizontalAlignment",true},{"TextChannelDisplayMode","Behavior","TextChannelDisplayMode",true},{"TextColor3","Appearance","Color3",true},{"TextSize","Appearance","int64",true},{"TextStrokeColor3","Appearance","Color3",true},{"TextStrokeTransparency","Appearance","double",true},{"VerticalAlignment","Data","VerticalAlignment",true},{"WidthScale","Behavior","float",true}}},
["ChatWindowMessageProperties"]={"TextChatMessageProperties",{{"FontFace","Appearance","Datatype.Font",true},{"PrefixTextProperties","Appearance","ChatWindowMessageProperties",true},{"TextColor3","Appearance","Color3",true},{"TextSize","Appearance","int",true},{"TextStrokeColor3","Appearance","Color3",true},{"TextStrokeTransparency","Appearance","double",true}}},
["ChorusSoundEffect"]={"SoundEffect",{{"Depth","State","float",true},{"Mix","State","float",true},{"Rate","State","float",true}}},
["ClickDetector"]={"Instance",{{"CursorIcon","Image","ContentId",true},{"CursorIconContent","Image","Content",true},{"MaxActivationDistance","Data","float",true}}},
["ClientReplicator"]={"NetworkReplicator",{}},
["ClimbController"]={"ControllerBase",{{"AccelerationTime","Movement","float",true},{"BalanceMaxTorque","Balance","float",true},{"BalanceSpeed","Balance","float",true},{"MoveMaxForce","Movement","float",true}}},
["Clothing"]={"CharacterAppearance",{{"Color3","Appearance","Color3",true}}},
["Clouds"]={"Instance",{{"Color","State","Color3",true},{"Cover","Appearance","float",true},{"Density","Appearance","float",true},{"Enabled","State","boolean",true}}},
["ClusterPacketCache"]={"Instance",{}},
["CollectionService"]={"Instance",{}},
["Color3Value"]={"ValueBase",{{"Value","Data","Color3",true}}},
["ColorCorrectionEffect"]={"PostEffect",{{"Brightness","State","float",true},{"Contrast","State","float",true},{"Saturation","State","float",true},{"TintColor","State","Color3",true}}},
["ColorGradingEffect"]={"PostEffect",{{"TonemapperPreset","State","TonemapperPreset",true}}},
["CommerceService"]={"Instance",{}},
["CompositeValueCurve"]={"Instance",{{"CurveType","Data","CompositeValueCurveType",true}}},
["CompressorSoundEffect"]={"SoundEffect",{{"Attack","State","float",true},{"GainMakeup","State","float",true},{"Ratio","State","float",true},{"Release","State","float",true},{"SideChain","State","Instance",true},{"Threshold","State","float",true}}},
["ConeHandleAdornment"]={"HandleAdornment",{{"DoubleSided","Appearance","boolean",true},{"Height","Data","float",true},{"Hollow","Data","boolean",true},{"Radius","Data","float",true},{"Shading","Data","AdornShading",true}}},
["ConfigService"]={"Instance",{}},
["ConfigSnapshot"]={"Object",{{"Error","Data","ConfigSnapshotErrorState",false},{"Outdated","Data","boolean",false}}},
["Configuration"]={"Instance",{}},
["ConfigureServerService"]={"Instance",{}},
["Constraint"]={"Instance",{{"Active","Behavior","boolean",false},{"Attachment0","Attachments","Attachment",true},{"Attachment1","Attachments","Attachment",true},{"Color","Appearance","BrickColor",true},{"Enabled","Behavior","boolean",true},{"Visible","Appearance","boolean",true}}},
["ContentProvider"]={"Instance",{{"BaseUrl","Data","string",false},{"RequestQueueSize","Data","int",false}}},
["ContextActionService"]={"Instance",{}},
["Controller"]={"Instance",{}},
["ControllerBase"]={"Instance",{{"Active","Data","boolean",false},{"BalanceRigidityEnabled","Balance","boolean",true},{"MoveSpeedFactor","Movement","float",true}}},
["ControllerManager"]={"Instance",{{"ActiveController","Behavior","ControllerBase",true},{"BaseMoveSpeed","Behavior","float",true},{"BaseTurnSpeed","Behavior","float",true},{"ClimbSensor","Behavior","ControllerSensor",true},{"FacingDirection","Input","Vector3",true},{"GroundSensor","Behavior","ControllerSensor",true},{"MovingDirection","Input","Vector3",true},{"RootPart","Behavior","BasePart",true},{"UpDirection","Input","Vector3",true}}},
["ControllerPartSensor"]={"ControllerSensor",{{"HitFrame","Output","CFrame",true},{"HitNormal","Output","Vector3",true},{"LadderSearchHeight","Input","float",true},{"LadderSearchOffset","Input","float",true},{"SearchDistance","Input","float",true},{"SensedMaterial","Output","Material",true},{"SensedPart","Output","BasePart",true},{"SensorMode","Input","SensorMode",true}}},
["ControllerSensor"]={"SensorBase",{}},
["ControllerService"]={"Instance",{}},
["CookiesService"]={"Instance",{}},
["CoreGui"]={"BasePlayerGui",{{"Version","Data","int",false}}},
["CoreGuiConfiguration"]={"Instance",{{"CapturesViewConfiguration","Data","CapturesViewConfiguration",true},{"PlayerListConfiguration","Data","PlayerListConfiguration",true},{"SelfViewConfiguration","Data","SelfViewConfiguration",true}}},
["CornerWedgePart"]={"BasePart",{}},
["CreatorStoreService"]={"Instance",{}},
["CurveAnimation"]={"AnimationClip",{}},
["CustomEvent"]={"Instance",{}},
["CustomEventReceiver"]={"Instance",{}},
["CustomLog"]={"Instance",{}},
["CylinderHandleAdornment"]={"HandleAdornment",{{"Angle","Data","float",true},{"DoubleSided","Appearance","boolean",true},{"Height","Data","float",true},{"InnerRadius","Data","float",true},{"Radius","Data","float",true},{"Shading","Data","AdornShading",true}}},
["CylinderMesh"]={"BevelMesh",{}},
["CylindricalConstraint"]={"SlidingBallConstraint",{{"AngularActuatorType","Cylinder","ActuatorType",true},{"AngularLimitsEnabled","Cylinder","boolean",true},{"AngularResponsiveness","AngularServo","float",true},{"AngularRestitution","AngularLimits","float",true},{"AngularSpeed","AngularServo","float",true},{"AngularVelocity","AngularMotor","float",true},{"CurrentAngle","Derived","float",false},{"InclinationAngle","Cylinder","float",true},{"LowerAngle","AngularLimits","float",true},{"MotorMaxAngularAcceleration","AngularMotor","float",true},{"MotorMaxTorque","AngularMotor","float",true},{"RotationAxisVisible","Appearance","boolean",true},{"ServoMaxTorque","AngularServo","float",true},{"TargetAngle","AngularServo","float",true},{"UpperAngle","AngularLimits","float",true},{"WorldRotationAxis","Derived","Vector3",false}}},
["DataModel"]={"ServiceProvider",{{"CreatorId","State","int64",false},{"CreatorType","State","CreatorType",false},{"GameId","State","int64",false},{"Genre","State","Genre",false},{"JobId","JobInfo","string",false},{"MatchmakingType","Data","MatchmakingType",false},{"PlaceId","State","int64",false},{"PlaceVersion","State","int",false},{"PrivateServerId","Data","string",false},{"PrivateServerOwnerId","Data","int64",false},{"RunService","Data","RunService",false},{"ServerRegion","JobInfo","string",false},{"Workspace","Data","Workspace",false}}},
["DataModelMesh"]={"Instance",{{"Offset","Data","Vector3",true},{"Scale","Data","Vector3",true},{"VertexColor","Data","Vector3",true}}},
["DataStore"]={"GlobalDataStore",{}},
["DataStoreGetOptions"]={"Instance",{{"UseCache","Data","boolean",true}}},
["DataStoreIncrementOptions"]={"Instance",{}},
["DataStoreInfo"]={"Instance",{{"CreatedTime","Data","int64",false},{"DataStoreName","Data","string",false},{"UpdatedTime","Data","int64",false}}},
["DataStoreKey"]={"Instance",{{"KeyName","Data","string",false}}},
["DataStoreKeyInfo"]={"Instance",{{"CreatedTime","Data","int64",false},{"UpdatedTime","Data","int64",false},{"Version","Data","string",false}}},
["DataStoreKeyPages"]={"Pages",{{"Cursor","Data","string",false}}},
["DataStoreListingPages"]={"Pages",{{"Cursor","Data","string",false}}},
["DataStoreObjectVersionInfo"]={"Instance",{{"CreatedTime","Data","int64",false},{"IsDeleted","Data","boolean",false},{"Version","Data","string",false}}},
["DataStoreOptions"]={"Instance",{{"AllScopes","Data","boolean",true}}},
["DataStorePages"]={"Pages",{}},
["DataStoreService"]={"Instance",{}},
["DataStoreSetOptions"]={"Instance",{}},
["DataStoreVersionPages"]={"Pages",{}},
["Debris"]={"Instance",{}},
["DebugSettings"]={"Instance",{}},
["Decal"]={"FaceInstance",{{"AutoLocalize","Localization","boolean",true},{"Color3","Appearance","Color3",true},{"ColorMap","Appearance","ContentId",true},{"ColorMapContent","Appearance","Content",true},{"EmissiveMaskContent","Appearance","Content",true},{"EmissiveStrength","Appearance","float",true},{"EmissiveTint","Appearance","Color3",true},{"MetalnessMapContent","Appearance","Content",true},{"NormalMapContent","Appearance","Content",true},{"ResampleMode","Appearance","ResamplerMode",true},{"Rotation","Appearance","float",true},{"RoughnessMapContent","Appearance","Content",true},{"Texture","Appearance","ContentId",true},{"TextureContent","Appearance","Content",true},{"Transparency","Appearance","float",true},{"UVOffset","Appearance","Vector2",true},{"UVScale","Appearance","Vector2",true},{"ZIndex","Appearance","int",true}}},
["DepthOfFieldEffect"]={"PostEffect",{{"FarIntensity","State","float",true},{"FocusDistance","State","float",true},{"InFocusRadius","State","float",true},{"NearIntensity","State","float",true}}},
["Dialog"]={"Instance",{{"BehaviorType","Data","DialogBehaviorType",true},{"ConversationDistance","Data","float",true},{"GoodbyeChoiceActive","Data","boolean",true},{"GoodbyeDialog","Data","string",true},{"InitialPrompt","Data","string",true},{"InUse","Data","boolean",true},{"Purpose","Data","DialogPurpose",true},{"Tone","Data","DialogTone",true},{"TriggerDistance","Data","float",true},{"TriggerOffset","Data","Vector3",true}}},
["DialogChoice"]={"Instance",{{"GoodbyeChoiceActive","Data","boolean",true},{"GoodbyeDialog","Data","string",true},{"ResponseDialog","Data","string",true},{"UserDialog","Data","string",true}}},
["DigitsRigDescription"]={"Instance",{{"Index1","Mapping","Instance",true},{"Index1TposeAdjustment","Tpose","CFrame",true},{"Index2","Mapping","Instance",true},{"Index2TposeAdjustment","Tpose","CFrame",true},{"Index3","Mapping","Instance",true},{"Index3TposeAdjustment","Tpose","CFrame",true},{"IndexRange","Range","Vector3",true},{"IndexSize","Size","float",true},{"Middle1","Mapping","Instance",true},{"Middle1TposeAdjustment","Tpose","CFrame",true},{"Middle2","Mapping","Instance",true},{"Middle2TposeAdjustment","Tpose","CFrame",true},{"Middle3","Mapping","Instance",true},{"Middle3TposeAdjustment","Tpose","CFrame",true},{"MiddleRange","Range","Vector3",true},{"MiddleSize","Size","float",true},{"Pinky1","Mapping","Instance",true},{"Pinky1TposeAdjustment","Tpose","CFrame",true},{"Pinky2","Mapping","Instance",true},{"Pinky2TposeAdjustment","Tpose","CFrame",true},{"Pinky3","Mapping","Instance",true},{"Pinky3TposeAdjustment","Tpose","CFrame",true},{"PinkyRange","Range","Vector3",true},{"PinkySize","Size","float",true},{"Ring1","Mapping","Instance",true},{"Ring1TposeAdjustment","Tpose","CFrame",true},{"Ring2","Mapping","Instance",true},{"Ring2TposeAdjustment","Tpose","CFrame",true},{"Ring3","Mapping","Instance",true},{"Ring3TposeAdjustment","Tpose","CFrame",true},{"RingRange","Range","Vector3",true},{"RingSize","Size","float",true},{"Side","Data","DigitsRigDescriptionSide",true},{"Thumb1","Mapping","Instance",true},{"Thumb1TposeAdjustment","Tpose","CFrame",true},{"Thumb2","Mapping","Instance",true},{"Thumb2TposeAdjustment","Tpose","CFrame",true},{"Thumb3","Mapping","Instance",true},{"Thumb3TposeAdjustment","Tpose","CFrame",true},{"ThumbRange","Range","Vector3",true},{"ThumbSize","Size","float",true}}},
["DistortionSoundEffect"]={"SoundEffect",{{"Level","State","float",true}}},
["DockWidgetPluginGui"]={"PluginGui",{{"HostWidgetWasRestored","Data","boolean",false}}},
["DoubleConstrainedValue"]={"ValueBase",{{"MaxValue","Data","double",true},{"MinValue","Data","double",true},{"Value","Data","double",true}}},
["DraftsService"]={"Instance",{}},
["DragDetector"]={"ClickDetector",{{"ActivatedCursorIcon","Image","ContentId",true},{"ActivatedCursorIconContent","Image","Content",true},{"ApplyAtCenterOfMass","Physics Response","boolean",true},{"Axis","Drag Directions","Vector3",true},{"DragFrame","Dragged Amount","CFrame",true},{"DragStyle","Behavior","DragDetectorDragStyle",true},{"Enabled","Behavior","boolean",true},{"GamepadModeSwitchKeyCode","Mode Switching","KeyCode",true},{"KeyboardModeSwitchKeyCode","Mode Switching","KeyCode",true},{"MaxDragAngle","Drag Limits","float",true},{"MaxDragTranslation","Drag Limits","Vector3",true},{"MaxForce","Physics Response","float",true},{"MaxTorque","Physics Response","float",true},{"MinDragAngle","Drag Limits","float",true},{"MinDragTranslation","Drag Limits","Vector3",true},{"Orientation","Drag Directions","Vector3",true},{"PermissionPolicy","Behavior","DragDetectorPermissionPolicy",true},{"ReferenceInstance","Data","Instance",true},{"ResponseStyle","Behavior","DragDetectorResponseStyle",true},{"Responsiveness","Physics Response","float",true},{"RunLocally","Behavior","boolean",true},{"SecondaryAxis","Drag Directions","Vector3",true},{"TrackballRadialPullFactor","Behavior","float",true},{"TrackballRollFactor","Behavior","float",true},{"VRSwitchKeyCode","Mode Switching","KeyCode",true},{"WorldAxis","Drag Directions","Vector3",true},{"WorldSecondaryAxis","Drag Directions","Vector3",true}}},
["Dragger"]={"Instance",{}},
["DraggerService"]={"Instance",{{"AlignDraggedObjects","Data","boolean",true},{"AngleSnapEnabled","Data","boolean",true},{"AngleSnapIncrement","Data","float",true},{"AnimateHover","Data","boolean",true},{"CollisionsEnabled","Data","boolean",true},{"DraggerCoordinateSpace","Data","DraggerCoordinateSpace",true},{"DraggerMovementMode","Data","DraggerMovementMode",true},{"GeometrySnapColor","Data","Color3",true},{"HoverAnimateFrequency","Data","float",true},{"HoverThickness","Data","float",true},{"JointsEnabled","Data","boolean",true},{"LinearSnapEnabled","Data","boolean",true},{"LinearSnapIncrement","Data","float",true},{"ShowHover","Data","boolean",true},{"ShowPivotIndicator","Data","boolean",true}}},
["DynamicRotate"]={"JointInstance",{{"BaseAngle","Data","float",true}}},
["EchoSoundEffect"]={"SoundEffect",{{"Delay","State","float",true},{"DryLevel","State","float",true},{"Feedback","State","float",true},{"WetLevel","State","float",true}}},
["EditableImage"]={"Object",{{"Size","Data","Vector2",false}}},
["EditableMesh"]={"Object",{{"FixedSize","Data","boolean",false}}},
["EncodingService"]={"Instance",{}},
["EqualizerSoundEffect"]={"SoundEffect",{{"HighGain","State","float",true},{"LowGain","State","float",true},{"MidGain","State","float",true}}},
["EulerRotationCurve"]={"Instance",{{"RotationOrder","Data","RotationOrder",true}}},
["ExperienceInviteOptions"]={"Instance",{{"InviteMessageId","Data","string",true},{"InviteUser","Data","int64",true},{"LaunchData","Data","string",true},{"PromptMessage","Data","string",true}}},
["ExperienceNotificationService"]={"Instance",{}},
["Explosion"]={"Instance",{{"BlastPressure","Data","float",true},{"BlastRadius","Data","float",true},{"DestroyJointRadiusPercent","Data","float",true},{"ExplosionType","Data","ExplosionType",true},{"Position","Data","Vector3",true},{"TimeScale","Data","float",true},{"Visible","Data","boolean",true}}},
["FaceControls"]={"Instance",{{"ChinRaiser","Mouth","float",true},{"ChinRaiserUpperLip","Mouth","float",true},{"Corrugator","Brows","float",true},{"EyesLookDown","Eyes","float",true},{"EyesLookLeft","Eyes","float",true},{"EyesLookRight","Eyes","float",true},{"EyesLookUp","Eyes","float",true},{"FlatPucker","Mouth","float",true},{"Funneler","Mouth","float",true},{"JawDrop","Jaw","float",true},{"JawLeft","Jaw","float",true},{"JawRight","Jaw","float",true},{"LeftBrowLowerer","Brows","float",true},{"LeftCheekPuff","Mouth","float",true},{"LeftCheekRaiser","Eyes","float",true},{"LeftDimpler","Mouth","float",true},{"LeftEyeClosed","Eyes","float",true},{"LeftEyeUpperLidRaiser","Eyes","float",true},{"LeftInnerBrowRaiser","Brows","float",true},{"LeftLipCornerDown","Mouth","float",true},{"LeftLipCornerPuller","Mouth","float",true},{"LeftLipStretcher","Mouth","float",true},{"LeftLowerLipDepressor","Mouth","float",true},{"LeftNoseWrinkler","Brows","float",true},{"LeftOuterBrowRaiser","Brows","float",true},{"LeftUpperLipRaiser","Mouth","float",true},{"LipPresser","Mouth","float",true},{"LipsTogether","Mouth","float",true},{"LowerLipSuck","Mouth","float",true},{"MouthLeft","Mouth","float",true},{"MouthRight","Mouth","float",true},{"Pucker","Mouth","float",true},{"RightBrowLowerer","Brows","float",true},{"RightCheekPuff","Mouth","float",true},{"RightCheekRaiser","Eyes","float",true},{"RightDimpler","Mouth","float",true},{"RightEyeClosed","Eyes","float",true},{"RightEyeUpperLidRaiser","Eyes","float",true},{"RightInnerBrowRaiser","Brows","float",true},{"RightLipCornerDown","Mouth","float",true},{"RightLipCornerPuller","Mouth","float",true},{"RightLipStretcher","Mouth","float",true},{"RightLowerLipDepressor","Mouth","float",true},{"RightNoseWrinkler","Brows","float",true},{"RightOuterBrowRaiser","Brows","float",true},{"RightUpperLipRaiser","Mouth","float",true},{"TongueDown","Tongue","float",true},{"TongueOut","Tongue","float",true},{"TongueUp","Tongue","float",true},{"UpperLipSuck","Mouth","float",true}}},
["FaceInstance"]={"Instance",{{"Face","Data","NormalId",true}}},
["Feature"]={"Instance",{{"FaceId","Data","NormalId",true},{"InOut","Data","InOut",true},{"LeftRight","Data","LeftRight",true},{"TopBottom","Data","TopBottom",true}}},
["File"]={"Instance",{}},
["FileMesh"]={"DataModelMesh",{{"MeshContent","Data","Content",true},{"MeshId","Data","ContentId",true},{"TextureContent","Data","Content",true},{"TextureId","Data","ContentId",true}}},
["Fire"]={"Instance",{{"Color","Data","Color3",true},{"Enabled","Data","boolean",true},{"Heat","Data","float",true},{"SecondaryColor","Data","Color3",true},{"Size","Data","float",true},{"TimeScale","Data","float",true}}},
["Flag"]={"Tool",{{"TeamColor","Data","BrickColor",true}}},
["FlagStand"]={"Part",{{"TeamColor","Data","BrickColor",true}}},
["FlagStandService"]={"Instance",{}},
["FlangeSoundEffect"]={"SoundEffect",{{"Depth","State","float",true},{"Mix","State","float",true},{"Rate","State","float",true}}},
["FloatCurve"]={"Instance",{{"Length","Data","int",false}}},
["FloorWire"]={"GuiBase3d",{{"CycleOffset","Data","float",true},{"From","Data","BasePart",true},{"StudsBetweenTextures","Data","float",true},{"Texture","Appearance","ContentId",true},{"TextureSize","Appearance","Vector2",true},{"To","Data","BasePart",true},{"Velocity","Data","float",true},{"WireRadius","Data","float",true}}},
["FluidForceSensor"]={"SensorBase",{{"CenterOfPressure","Output","Vector3",false},{"Force","Output","Vector3",false},{"Torque","Output","Vector3",false}}},
["Folder"]={"Instance",{}},
["ForceField"]={"Instance",{{"Visible","Data","boolean",true}}},
["FormFactorPart"]={"BasePart",{}},
["Frame"]={"GuiObject",{{"Style","Data","FrameStyle",true}}},
["FriendPages"]={"Pages",{}},
["FriendService"]={"Instance",{}},
["FunctionalTest"]={"Instance",{{"Description","Data","string",true}}},
["GamePassService"]={"Instance",{}},
["GameSettings"]={"Instance",{}},
["GamepadService"]={"Instance",{{"GamepadCursorEnabled","Data","boolean",false}}},
["GeneratedFolder"]={"Folder",{}},
["GenerationService"]={"Instance",{}},
["GenericSettings"]={"ServiceProvider",{}},
["Geometry"]={"Instance",{}},
["GeometryService"]={"Instance",{}},
["GetTextBoundsParams"]={"Instance",{{"Font","Data","Datatype.Font",true},{"RichText","Data","boolean",true},{"Size","Data","float",true},{"Text","Data","string",true},{"Width","Data","float",true}}},
["GlobalDataStore"]={"Instance",{}},
["GlobalSettings"]={"GenericSettings",{}},
["Glue"]={"JointInstance",{{"F0","Data","Vector3",true},{"F1","Data","Vector3",true},{"F2","Data","Vector3",true},{"F3","Data","Vector3",true}}},
["GroundController"]={"ControllerBase",{{"AccelerationTime","Movement","float",true},{"BalanceMaxTorque","Balance","float",true},{"BalanceSpeed","Balance","float",true},{"DecelerationTime","Movement","float",true},{"Friction","Movement","float",true},{"FrictionWeight","Movement","float",true},{"GroundOffset","Movement","float",true},{"TurnSpeedFactor","Movement","float",true}}},
["GroupService"]={"Instance",{}},
["GuiBase"]={"Instance",{}},
["GuiBase2d"]={"GuiBase",{{"AbsolutePosition","Data","Vector2",false},{"AbsoluteRotation","Data","float",false},{"AbsoluteSize","Data","Vector2",false},{"AutoLocalize","Localization","boolean",true},{"RootLocalizationTable","Localization","LocalizationTable",true},{"SelectionBehaviorDown","Selection","SelectionBehavior",true},{"SelectionBehaviorLeft","Selection","SelectionBehavior",true},{"SelectionBehaviorRight","Selection","SelectionBehavior",true},{"SelectionBehaviorUp","Selection","SelectionBehavior",true},{"SelectionGroup","Selection","boolean",true}}},
["GuiBase3d"]={"GuiBase",{{"Color3","Appearance","Color3",true},{"Transparency","Appearance","float",true},{"Visible","Data","boolean",true}}},
["GuiButton"]={"GuiObject",{{"AutoButtonColor","Data","boolean",true},{"HoverHapticEffect","Haptic","HapticEffect",true},{"Modal","Data","boolean",true},{"PressHapticEffect","Haptic","HapticEffect",true},{"Selected","Selection","boolean",true},{"Style","Data","ButtonStyle",true}}},
["GuiLabel"]={"GuiObject",{}},
["GuiMain"]={"ScreenGui",{}},
["GuiObject"]={"GuiBase2d",{{"Active","Data","boolean",true},{"AnchorPoint","Data","Vector2",true},{"AutomaticSize","Data","AutomaticSize",true},{"BackgroundColor3","Data","Color3",true},{"BackgroundTransparency","Data","float",true},{"BorderColor3","Data","Color3",true},{"BorderMode","Data","BorderMode",true},{"BorderSizePixel","Data","int",true},{"ClipsDescendants","Behavior","boolean",true},{"GuiState","State","GuiState",false},{"InputSink","Data","InputSink",true},{"Interactable","Data","boolean",true},{"LayoutOrder","Data","int",true},{"NextSelectionDown","Selection","GuiObject",true},{"NextSelectionLeft","Selection","GuiObject",true},{"NextSelectionRight","Selection","GuiObject",true},{"NextSelectionUp","Selection","GuiObject",true},{"Position","Data","UDim2",true},{"Rotation","Data","float",true},{"Selectable","Selection","boolean",true},{"SelectionImageObject","Appearance","GuiObject",true},{"SelectionOrder","Selection","int",true},{"Size","Data","UDim2",true},{"SizeConstraint","Data","SizeConstraint",true},{"Visible","Data","boolean",true},{"ZIndex","Data","int",true}}},
["GuiService"]={"Instance",{{"AutoSelectGuiEnabled","Data","boolean",true},{"GuiNavigationEnabled","Data","boolean",true},{"MenuIsOpen","Data","boolean",false},{"PreferredTextSize","Data","PreferredTextSize",false},{"SelectedObject","Data","GuiObject",true},{"TopbarInset","Data","Rect",false},{"TouchControlsEnabled","Data","boolean",true},{"ViewportDisplaySize","Data","DisplaySize",false}}},
["GuidRegistryService"]={"Instance",{}},
["HSRDataContentProvider"]={"CacheableContentProvider",{}},
["HandleAdornment"]={"PVAdornment",{{"AdornCullingMode","Data","AdornCullingMode",true},{"AlwaysOnTop","Data","boolean",true},{"CFrame","Data","CFrame",true},{"SizeRelativeOffset","Data","Vector3",true},{"ZIndex","Data","int",true}}},
["Handles"]={"HandlesBase",{{"Faces","Data","Faces",true},{"Style","Appearance","HandlesStyle",true}}},
["HandlesBase"]={"PartAdornment",{}},
["HapticEffect"]={"Instance",{{"Looped","Data","boolean",true},{"Position","Data","Vector3",true},{"Radius","Data","float",true},{"Type","Data","HapticEffectType",true}}},
["HapticService"]={"Instance",{}},
["Hat"]={"Accoutrement",{}},
["HeapProfilerService"]={"Instance",{}},
["HeightmapImporterService"]={"Instance",{}},
["HiddenSurfaceRemovalAsset"]={"Instance",{}},
["Highlight"]={"Instance",{{"Adornee","Data","Instance",true},{"DepthMode","Data","HighlightDepthMode",true},{"Enabled","Data","boolean",true},{"FillColor","Data","Color3",true},{"FillTransparency","Data","float",true},{"OutlineColor","Data","Color3",true},{"OutlineTransparency","Data","float",true}}},
["HingeConstraint"]={"Constraint",{{"ActuatorType","Hinge","ActuatorType",true},{"AngularResponsiveness","Servo","float",true},{"AngularSpeed","Servo","float",true},{"AngularVelocity","Motor","float",true},{"CurrentAngle","Derived","float",false},{"LimitsEnabled","Hinge","boolean",true},{"LowerAngle","Limits","float",true},{"MotorMaxAcceleration","Motor","float",true},{"MotorMaxTorque","Motor","float",true},{"Radius","Appearance","float",true},{"Restitution","Limits","float",true},{"ServoMaxTorque","Servo","float",true},{"TargetAngle","Servo","float",true},{"UpperAngle","Limits","float",true}}},
["Hint"]={"Message",{}},
["Hole"]={"Feature",{}},
["Hopper"]={"Instance",{}},
["HopperBin"]={"BackpackItem",{{"Active","Data","boolean",true},{"BinType","Data","BinType",true}}},
["HttpService"]={"Instance",{{"HttpEnabled","Data","boolean",false}}},
["Humanoid"]={"Instance",{{"AutoJumpEnabled","Jump Settings","boolean",true},{"AutomaticScalingEnabled","Game","boolean",true},{"AutoRotate","Control","boolean",true},{"BreakJointsOnDeath","Behavior","boolean",true},{"CameraOffset","Data","Vector3",true},{"DisplayDistanceType","Data","HumanoidDisplayDistanceType",true},{"DisplayName","Data","string",true},{"EvaluateStateMachine","Behavior","boolean",true},{"FloorMaterial","Control","Material",false},{"Health","Game","float",true},{"HealthDisplayDistance","Data","float",true},{"HealthDisplayType","Data","HumanoidHealthDisplayType",true},{"HipHeight","Game","float",true},{"Jump","Control","boolean",true},{"JumpHeight","Jump Settings","float",true},{"JumpPower","Jump Settings","float",true},{"MaxHealth","Game","float",true},{"MaxSlopeAngle","Game","float",true},{"MoveDirection","Control","Vector3",false},{"NameDisplayDistance","Data","float",true},{"NameOcclusion","Data","NameOcclusion",true},{"PlatformStand","Control","boolean",true},{"RequiresNeck","Behavior","boolean",true},{"RigType","Data","HumanoidRigType",true},{"RootPart","Data","BasePart",false},{"SeatPart","Control","BasePart",false},{"Sit","Control","boolean",true},{"TargetPoint","Control","Vector3",true},{"UseJumpPower","Jump Settings","boolean",true},{"WalkSpeed","Game","float",true},{"WalkToPart","Control","BasePart",true},{"WalkToPoint","Control","Vector3",true}}},
["HumanoidController"]={"Controller",{}},
["HumanoidDescription"]={"Instance",{{"BackAccessory","Accessories","string",true},{"BodyTypeScale","Scale","float",true},{"ClimbAnimation","Animation","int64",true},{"DepthScale","Scale","float",true},{"Face","Body Parts","int64",true},{"FaceAccessory","Accessories","string",true},{"FallAnimation","Animation","int64",true},{"FrontAccessory","Accessories","string",true},{"GraphicTShirt","Clothes","int64",true},{"HairAccessory","Accessories","string",true},{"HatAccessory","Accessories","string",true},{"Head","Body Parts","int64",true},{"HeadColor","Body Colors","Color3",true},{"HeadScale","Scale","float",true},{"HeightScale","Scale","float",true},{"IdleAnimation","Animation","int64",true},{"JumpAnimation","Animation","int64",true},{"LeftArm","Body Parts","int64",true},{"LeftArmColor","Body Colors","Color3",true},{"LeftLeg","Body Parts","int64",true},{"LeftLegColor","Body Colors","Color3",true},{"MoodAnimation","Animation","int64",true},{"NeckAccessory","Accessories","string",true},{"Pants","Clothes","int64",true},{"ProportionScale","Scale","float",true},{"RightArm","Body Parts","int64",true},{"RightArmColor","Body Colors","Color3",true},{"RightLeg","Body Parts","int64",true},{"RightLegColor","Body Colors","Color3",true},{"RunAnimation","Animation","int64",true},{"Shirt","Clothes","int64",true},{"ShouldersAccessory","Accessories","string",true},{"StaticFacialAnimation","Animation","boolean",true},{"SwimAnimation","Animation","int64",true},{"Torso","Body Parts","int64",true},{"TorsoColor","Body Colors","Color3",true},{"UseAvatarSettings","Data","boolean",true},{"WaistAccessory","Accessories","string",true},{"WalkAnimation","Animation","int64",true},{"WidthScale","Scale","float",true}}},
["HumanoidRigDescription"]={"Instance",{{"Chest","Mapping","Instance",true},{"ChestRangeMax","Range","Vector3",true},{"ChestRangeMin","Range","Vector3",true},{"ChestSize","Size","float",true},{"ChestTposeAdjustment","Tpose","CFrame",true},{"HeadBase","Mapping","Instance",true},{"HeadBaseRangeMax","Range","Vector3",true},{"HeadBaseRangeMin","Range","Vector3",true},{"HeadBaseSize","Size","float",true},{"HeadBaseTposeAdjustment","Tpose","CFrame",true},{"LeftAnkle","Mapping","Instance",true},{"LeftAnkleRangeMax","Range","Vector3",true},{"LeftAnkleRangeMin","Range","Vector3",true},{"LeftAnkleSize","Size","float",true},{"LeftAnkleTposeAdjustment","Tpose","CFrame",true},{"LeftClavicle","Mapping","Instance",true},{"LeftClavicleRangeMax","Range","Vector3",true},{"LeftClavicleRangeMin","Range","Vector3",true},{"LeftClavicleSize","Size","float",true},{"LeftClavicleTposeAdjustment","Tpose","CFrame",true},{"LeftElbow","Mapping","Instance",true},{"LeftElbowRangeMax","Range","Vector3",true},{"LeftElbowRangeMin","Range","Vector3",true},{"LeftElbowSize","Size","float",true},{"LeftElbowTposeAdjustment","Tpose","CFrame",true},{"LeftHip","Mapping","Instance",true},{"LeftHipRangeMax","Range","Vector3",true},{"LeftHipRangeMin","Range","Vector3",true},{"LeftHipSize","Size","float",true},{"LeftHipTposeAdjustment","Tpose","CFrame",true},{"LeftKnee","Mapping","Instance",true},{"LeftKneeRangeMax","Range","Vector3",true},{"LeftKneeRangeMin","Range","Vector3",true},{"LeftKneeSize","Size","float",true},{"LeftKneeTposeAdjustment","Tpose","CFrame",true},{"LeftShoulder","Mapping","Instance",true},{"LeftShoulderRangeMax","Range","Vector3",true},{"LeftShoulderRangeMin","Range","Vector3",true},{"LeftShoulderSize","Size","float",true},{"LeftShoulderTposeAdjustment","Tpose","CFrame",true},{"LeftToeBase","Mapping","Instance",true},{"LeftToeBaseRangeMax","Range","Vector3",true},{"LeftToeBaseRangeMin","Range","Vector3",true},{"LeftToeBaseSize","Size","float",true},{"LeftToeBaseTposeAdjustment","Tpose","CFrame",true},{"LeftWrist","Mapping","Instance",true},{"LeftWristRangeMax","Range","Vector3",true},{"LeftWristRangeMin","Range","Vector3",true},{"LeftWristSize","Size","float",true},{"LeftWristTposeAdjustment","Tpose","CFrame",true},{"Neck","Mapping","Instance",true},{"NeckRangeMax","Range","Vector3",true},{"NeckRangeMin","Range","Vector3",true},{"NeckSize","Size","float",true},{"NeckTposeAdjustment","Tpose","CFrame",true},{"OriginOffset","Data","CFrame",true},{"RightAnkle","Mapping","Instance",true},{"RightAnkleRangeMax","Range","Vector3",true},{"RightAnkleRangeMin","Range","Vector3",true},{"RightAnkleSize","Size","float",true},{"RightAnkleTposeAdjustment","Tpose","CFrame",true},{"RightClavicle","Mapping","Instance",true},{"RightClavicleRangeMax","Range","Vector3",true},{"RightClavicleRangeMin","Range","Vector3",true},{"RightClavicleSize","Size","float",true},{"RightClavicleTposeAdjustment","Tpose","CFrame",true},{"RightElbow","Mapping","Instance",true},{"RightElbowRangeMax","Range","Vector3",true},{"RightElbowRangeMin","Range","Vector3",true},{"RightElbowSize","Size","float",true},{"RightElbowTposeAdjustment","Tpose","CFrame",true},{"RightHip","Mapping","Instance",true},{"RightHipRangeMax","Range","Vector3",true},{"RightHipRangeMin","Range","Vector3",true},{"RightHipSize","Size","float",true},{"RightHipTposeAdjustment","Tpose","CFrame",true},{"RightKnee","Mapping","Instance",true},{"RightKneeRangeMax","Range","Vector3",true},{"RightKneeRangeMin","Range","Vector3",true},{"RightKneeSize","Size","float",true},{"RightKneeTposeAdjustment","Tpose","CFrame",true},{"RightShoulder","Mapping","Instance",true},{"RightShoulderRangeMax","Range","Vector3",true},{"RightShoulderRangeMin","Range","Vector3",true},{"RightShoulderSize","Size","float",true},{"RightShoulderTposeAdjustment","Tpose","CFrame",true},{"RightToeBase","Mapping","Instance",true},{"RightToeBaseRangeMax","Range","Vector3",true},{"RightToeBaseRangeMin","Range","Vector3",true},{"RightToeBaseSize","Size","float",true},{"RightToeBaseTposeAdjustment","Tpose","CFrame",true},{"RightWrist","Mapping","Instance",true},{"RightWristRangeMax","Range","Vector3",true},{"RightWristRangeMin","Range","Vector3",true},{"RightWristSize","Size","float",true},{"RightWristTposeAdjustment","Tpose","CFrame",true},{"Root","Mapping","Instance",true},{"RootRangeMax","Range","Vector3",true},{"RootRangeMin","Range","Vector3",true},{"RootSize","Size","float",true},{"RootTposeAdjustment","Tpose","CFrame",true},{"Spine","Mapping","Instance",true},{"SpineRangeMax","Range","Vector3",true},{"SpineRangeMin","Range","Vector3",true},{"SpineSize","Size","float",true},{"SpineTposeAdjustment","Tpose","CFrame",true},{"Waist","Mapping","Instance",true},{"WaistRangeMax","Range","Vector3",true},{"WaistRangeMin","Range","Vector3",true},{"WaistSize","Size","float",true},{"WaistTposeAdjustment","Tpose","CFrame",true}}},
["IKControl"]={"Instance",{{"ChainRoot","Behavior","Instance",true},{"Enabled","Behavior","boolean",true},{"EndEffector","Behavior","Instance",true},{"EndEffectorOffset","Behavior","CFrame",true},{"Offset","Behavior","CFrame",true},{"Pole","Behavior","Instance",true},{"Priority","Behavior","int",true},{"SmoothTime","Behavior","float",true},{"Target","Behavior","Instance",true},{"Type","Behavior","IKControlType",true},{"Weight","Behavior","float",true}}},
["ILegacyStudioBridge"]={"Instance",{}},
["ImageButton"]={"GuiButton",{{"HoverImage","Image","ContentId",true},{"HoverImageContent","Image","Content",true},{"Image","Image","ContentId",true},{"ImageColor3","Image","Color3",true},{"ImageContent","Image","Content",true},{"ImageRectOffset","Image","Vector2",true},{"ImageRectSize","Image","Vector2",true},{"ImageTransparency","Image","float",true},{"IsLoaded","Image","boolean",false},{"PressedImage","Image","ContentId",true},{"PressedImageContent","Image","Content",true},{"ResampleMode","Image","ResamplerMode",true},{"ScaleType","Image","ScaleType",true},{"SliceCenter","Image","Rect",true},{"SliceScale","Image","float",true},{"TileSize","Image","UDim2",true}}},
["ImageHandleAdornment"]={"HandleAdornment",{{"DoubleSided","Appearance","boolean",true},{"Image","Data","ContentId",true},{"ImageContent","Data","Content",true},{"Size","Data","Vector2",true}}},
["ImageLabel"]={"GuiLabel",{{"Image","Image","ContentId",true},{"ImageColor3","Image","Color3",true},{"ImageContent","Image","Content",true},{"ImageRectOffset","Image","Vector2",true},{"ImageRectSize","Image","Vector2",true},{"ImageTransparency","Image","float",true},{"IsLoaded","Image","boolean",false},{"ResampleMode","Image","ResamplerMode",true},{"ScaleType","Image","ScaleType",true},{"SliceCenter","Image","Rect",true},{"SliceScale","Image","float",true},{"TileSize","Image","UDim2",true}}},
["IncrementalPatchBuilder"]={"Instance",{{"AddPathsToBundle","Data","boolean",true},{"BuildDebouncePeriod","Data","double",true},{"HighCompression","Data","boolean",true},{"SerializePatch","Data","boolean",true},{"UseFileLevelCompressionInsteadOfChunk","Data","boolean",true},{"ZstdCompression","Data","boolean",true}}},
["InputAction"]={"Instance",{{"DisplayName","Display","string",true},{"Enabled","Behavior","boolean",true},{"PreferredBinding","Data","InputBinding",false},{"Type","Behavior","InputActionType",true}}},
["InputActionLabel"]={"GuiObject",{{"FontFace","Text","Datatype.Font",true},{"ImageColor3","Image","Color3",true},{"ImageTransparency","Image","float",true},{"InputAction","Data","InputAction",true},{"ResolvedImageContent","Data","Content",false},{"ResolvedText","Data","string",false},{"TextColor3","Text","Color3",true},{"TextSize","Text","float",true},{"TextTransparency","Text","float",true},{"TextWrapped","Text","boolean",true},{"TextXAlignment","Text","TextXAlignment",true},{"TextYAlignment","Text","TextYAlignment",true}}},
["InputBinding"]={"Instance",{{"Backward","Composite Directions","KeyCode",true},{"ClampMagnitudeToOne","Composite Directions","boolean",true},{"DisplayImage","Display","Content",true},{"DisplayName","Display","string",true},{"Down","Composite Directions","KeyCode",true},{"Forward","Composite Directions","KeyCode",true},{"KeyCode","Behavior","KeyCode",true},{"Left","Composite Directions","KeyCode",true},{"PointerIndex","Behavior","int",true},{"PressedThreshold","Behavior","float",true},{"PrimaryModifier","Behavior","KeyCode",true},{"ReleasedThreshold","Behavior","float",true},{"ResponseCurve","Behavior","float",true},{"Right","Composite Directions","KeyCode",true},{"Scale","Behavior","float",true},{"SecondaryModifier","Behavior","KeyCode",true},{"Type","Behavior","InputBindingType",true},{"UIButton","Behavior","GuiButton",true},{"UIModifier","Behavior","GuiButton",true},{"Up","Composite Directions","KeyCode",true},{"Vector2Scale","Behavior","Vector2",true},{"Vector3Scale","Behavior","Vector3",true}}},
["InputContext"]={"Instance",{{"Enabled","Behavior","boolean",true},{"Priority","Behavior","int",true},{"Sink","Behavior","boolean",true}}},
["InputObject"]={"Instance",{{"Delta","Data","Vector3",true},{"KeyCode","Data","KeyCode",true},{"Position","Data","Vector3",true},{"UserInputState","State","UserInputState",true},{"UserInputType","Data","UserInputType",true}}},
["InsertService"]={"Instance",{}},
["Instance"]={"Object",{{"Archivable","Behavior","boolean",true},{"Capabilities","Permissions","SecurityCapabilities",true},{"Name","Data","string",true},{"Parent","Data","Instance",true},{"Sandboxed","Permissions","boolean",true}}},
["InstanceAdornment"]={"GuiBase3d",{{"Adornee","Data","Instance",true}}},
["InstanceFileSyncService"]={"Instance",{}},
["IntConstrainedValue"]={"ValueBase",{{"MaxValue","Data","int64",true},{"MinValue","Data","int64",true},{"Value","Data","int64",true}}},
["IntValue"]={"ValueBase",{{"Value","Data","int64",true}}},
["IntegrityService"]={"Instance",{}},
["IntersectOperation"]={"PartOperation",{}},
["InventoryPages"]={"Pages",{}},
["JointInstance"]={"Instance",{{"Active","Behavior","boolean",false},{"C0","Data","CFrame",true},{"C1","Data","CFrame",true},{"Enabled","Behavior","boolean",true},{"Part0","Data","BasePart",true},{"Part1","Data","BasePart",true}}},
["JointsService"]={"Instance",{}},
["KeyboardService"]={"Instance",{}},
["Keyframe"]={"Instance",{{"Time","Data","float",true}}},
["KeyframeMarker"]={"Instance",{{"Value","Data","string",true}}},
["KeyframeSequence"]={"AnimationClip",{}},
["KeyframeSequenceProvider"]={"Instance",{}},
["LayerCollector"]={"GuiBase2d",{{"Enabled","Data","boolean",true},{"ResetOnSpawn","Data","boolean",true},{"ZIndexBehavior","Data","ZIndexBehavior",true}}},
["Light"]={"Instance",{{"Brightness","Appearance","float",true},{"Color","Appearance","Color3",true},{"Enabled","Appearance","boolean",true},{"Shadows","Appearance","boolean",true}}},
["Lighting"]={"Instance",{{"Ambient","Appearance","Color3",true},{"AmbientOcclusionIntensity","Ambient Occlusion","float",true},{"Brightness","Appearance","float",true},{"ClockTime","Data","float",true},{"ColorShift_Bottom","Appearance","Color3",true},{"ColorShift_Top","Appearance","Color3",true},{"EnvironmentDiffuseScale","Appearance","float",true},{"EnvironmentSpecularScale","Appearance","float",true},{"ExposureCompensation","Exposure","float",true},{"FogColor","Fog","Color3",true},{"FogEnd","Fog","float",true},{"FogStart","Fog","float",true},{"GeographicLatitude","Data","float",true},{"GlobalShadows","Appearance","boolean",true},{"LightingStyle","Appearance","LightingStyle",true},{"OutdoorAmbient","Appearance","Color3",true},{"PrioritizeLightingQuality","Appearance","boolean",true},{"ShadowSoftness","Appearance","float",true},{"TimeOfDay","Data","string",true}}},
["LineForce"]={"Constraint",{{"ApplyAtCenterOfMass","LineForce","boolean",true},{"InverseSquareLaw","LineForce","boolean",true},{"Magnitude","LineForce","float",true},{"MaxForce","LineForce","float",true},{"ReactionForceEnabled","LineForce","boolean",true}}},
["LineHandleAdornment"]={"HandleAdornment",{{"Length","Data","float",true},{"Thickness","Data","float",true}}},
["LinearVelocity"]={"Constraint",{{"ForceLimitMode","Limits","ForceLimitMode",true},{"ForceLimitsEnabled","Mode","boolean",true},{"LineDirection","Line","Vector3",true},{"LineVelocity","Line","float",true},{"MaxAxesForce","Limits","Vector3",true},{"MaxForce","Limits","float",true},{"MaxPlanarAxesForce","Limits","Vector2",true},{"PlaneVelocity","Plane","Vector2",true},{"PrimaryTangentAxis","Plane","Vector3",true},{"ReactionForceEnabled","Mode","boolean",true},{"RelativeTo","Mode","ActuatorRelativeTo",true},{"SecondaryTangentAxis","Plane","Vector3",true},{"VectorVelocity","Vector","Vector3",true},{"VelocityConstraintMode","Mode","VelocityConstraintMode",true}}},
["LocalScript"]={"Script",{}},
["LocalizationService"]={"Instance",{{"RobloxLocaleId","Localization","string",false},{"SystemLocaleId","Localization","string",false}}},
["LocalizationTable"]={"Instance",{{"SourceLocaleId","Localization","string",true}}},
["LogService"]={"Instance",{}},
["Logger"]={"Object",{{"Name","Data","string",false},{"FullPath","Data","string",false}}},
["LoginService"]={"Instance",{}},
["LuaSettings"]={"Instance",{}},
["LuaSourceContainer"]={"Instance",{}},
["LuaWebService"]={"Instance",{}},
["MLService"]={"Instance",{}},
["MLSession"]={"Object",{}},
["MakeupDescription"]={"Instance",{{"AssetId","Data","int64",true},{"Instance","Data","Instance",true},{"MakeupType","Data","MakeupType",true},{"Order","Data","int",true}}},
["ManualGlue"]={"ManualSurfaceJointInstance",{}},
["ManualSurfaceJointInstance"]={"JointInstance",{}},
["ManualWeld"]={"ManualSurfaceJointInstance",{}},
["MarkerCurve"]={"Instance",{{"Length","Data","int",false}}},
["MarketplaceService"]={"Instance",{}},
["MatchmakingService"]={"Instance",{}},
["MaterialService"]={"Instance",{}},
["MaterialVariant"]={"Instance",{{"AlphaMode","Appearance","AlphaMode",true},{"BaseMaterial","Appearance","Material",false},{"CustomPhysicalProperties","Material","PhysicalProperties",true},{"EmissiveStrength","Appearance","float",true},{"EmissiveTint","Appearance","Color3",true},{"MaterialPattern","Appearance","MaterialPattern",true},{"StudsPerTile","Appearance","float",true}}},
["MemStorageConnection"]={"Instance",{}},
["MemoryStoreHashMap"]={"Instance",{}},
["MemoryStoreHashMapPages"]={"Pages",{}},
["MemoryStoreQueue"]={"Instance",{}},
["MemoryStoreService"]={"Instance",{}},
["MemoryStoreSortedMap"]={"Instance",{}},
["MeshContentProvider"]={"CacheableContentProvider",{}},
["MeshPart"]={"TriangleMeshPart",{{"DoubleSided","Appearance","boolean",true},{"MeshContent","Appearance","Content",false},{"MeshId","Appearance","ContentId",false},{"RenderFidelity","Appearance","RenderFidelity",true},{"TextureContent","Appearance","Content",true},{"TextureID","Appearance","ContentId",true}}},
["Message"]={"Instance",{{"Text","Appearance","string",true}}},
["MessagingService"]={"Instance",{}},
["Model"]={"PVInstance",{{"LevelOfDetail","Appearance","ModelLevelOfDetail",true},{"ModelStreamingMode","Behavior","ModelStreamingMode",true},{"PrimaryPart","Pivot","BasePart",true},{"WorldPivot","Pivot","CFrame",true}}},
["ModerationService"]={"Instance",{}},
["ModuleScript"]={"LuaSourceContainer",{}},
["Motor"]={"JointInstance",{{"CurrentAngle","Data","float",true},{"DesiredAngle","Data","float",true},{"MaxVelocity","Data","float",true}}},
["Motor6D"]={"Motor",{}},
["MotorFeature"]={"Feature",{}},
["Mouse"]={"Instance",{{"Hit","Data","CFrame",false},{"Icon","Data","ContentId",true},{"IconContent","Data","Content",true},{"Origin","Data","CFrame",false},{"Target","Data","BasePart",false},{"TargetFilter","Data","Instance",true},{"TargetSurface","Data","NormalId",false},{"UnitRay","Data","Ray",false},{"ViewSizeX","Data","int",false},{"ViewSizeY","Data","int",false},{"X","Data","int",false},{"Y","Data","int",false}}},
["MouseService"]={"Instance",{}},
["NegateOperation"]={"PartOperation",{}},
["NetworkClient"]={"NetworkPeer",{}},
["NetworkMarker"]={"Instance",{}},
["NetworkPeer"]={"Instance",{}},
["NetworkReplicator"]={"Instance",{}},
["NetworkServer"]={"NetworkPeer",{}},
["NetworkSettings"]={"Instance",{{"HttpProxyEnabled","Proxy Settings","boolean",false},{"HttpProxyURL","Proxy Settings","string",false},{"IncomingReplicationLag","Diagnostics","double",true},{"PrintJoinSizeBreakdown","Diagnostics","boolean",true},{"PrintPhysicsErrors","Diagnostics","boolean",true},{"PrintStreamInstanceQuota","Diagnostics","boolean",true},{"RandomizeJoinInstanceOrder","Advanced","boolean",true},{"RenderStreamedRegions","Appearance","boolean",true},{"ShowActiveAnimationAsset","Appearance","boolean",true}}},
["NoCollisionConstraint"]={"Instance",{{"Enabled","Behavior","boolean",true},{"Part0","Parts","BasePart",true},{"Part1","Parts","BasePart",true}}},
["NumberPose"]={"PoseBase",{{"Value","Data","double",true}}},
["NumberValue"]={"ValueBase",{{"Value","Data","double",true}}},
["Object"]={"",{{"ClassName","Data","string",false}}},
["ObjectValue"]={"ValueBase",{{"Value","Data","Instance",true}}},
["OpenCloudApiV1"]={"Instance",{}},
["OpenCloudService"]={"Instance",{}},
["OrderedDataStore"]={"GlobalDataStore",{}},
["OutfitPages"]={"Pages",{}},
["PVAdornment"]={"GuiBase3d",{{"Adornee","Data","PVInstance",true}}},
["PVInstance"]={"Instance",{}},
["PackageLink"]={"Instance",{{"DefaultName","Link","string",false},{"PackageContent","Link","Content",false},{"PackageId","Link","ContentId",false},{"SerializedDefaultAttributes","Link","BinaryString",false},{"VersionNumber","Link","int64",false}}},
["PackageService"]={"Instance",{}},
["Pages"]={"Instance",{{"IsFinished","Data","boolean",false}}},
["Pants"]={"Clothing",{{"PantsTemplate","Appearance","ContentId",true},{"PantsTemplateContent","Appearance","Content",true}}},
["Part"]={"FormFactorPart",{{"Shape","Part","PartType",true}}},
["PartAdornment"]={"GuiBase3d",{{"Adornee","Data","BasePart",true}}},
["PartOperation"]={"TriangleMeshPart",{{"RenderFidelity","Appearance","RenderFidelity",true},{"SmoothingAngle","Appearance","float",true},{"TriangleCount","Data","int",false},{"UsePartColor","Data","boolean",true}}},
["PartOperationAsset"]={"Instance",{}},
["ParticleEmitter"]={"Instance",{{"Acceleration","Motion","Vector3",true},{"Brightness","Appearance","float",true},{"Color","Appearance","ColorSequence",true},{"Drag","Particles","float",true},{"EmissionDirection","Emission","NormalId",true},{"Enabled","Emission","boolean",true},{"FlipbookBlendFrames","Flipbook","boolean",true},{"FlipbookFramerate","Flipbook","NumberRange",true},{"FlipbookIncompatible","Flipbook","string",true},{"FlipbookLayout","Flipbook","ParticleFlipbookLayout",true},{"FlipbookMode","Flipbook","ParticleFlipbookMode",true},{"FlipbookSizeX","Flipbook","int",true},{"FlipbookSizeY","Flipbook","int",true},{"FlipbookStartRandom","Flipbook","boolean",true},{"Lifetime","Emission","NumberRange",true},{"LightEmission","Appearance","float",true},{"LightInfluence","Appearance","float",true},{"LockedToPart","Particles","boolean",true},{"Orientation","Appearance","ParticleOrientation",true},{"Rate","Emission","float",true},{"Rotation","Emission","NumberRange",true},{"RotSpeed","Emission","NumberRange",true},{"Shape","EmitterShape","ParticleEmitterShape",true},{"ShapeInOut","EmitterShape","ParticleEmitterShapeInOut",true},{"ShapePartial","EmitterShape","float",true},{"ShapeStyle","EmitterShape","ParticleEmitterShapeStyle",true},{"Size","Appearance","NumberSequence",true},{"Speed","Emission","NumberRange",true},{"SpreadAngle","Emission","Vector2",true},{"Squash","Appearance","NumberSequence",true},{"Texture","Appearance","ContentId",true},{"TextureContent","Appearance","Content",true},{"TimeScale","Particles","float",true},{"Transparency","Appearance","NumberSequence",true},{"VelocityInheritance","Particles","float",true},{"WindAffectsDrag","Particles","boolean",true},{"ZOffset","Appearance","float",true}}},
["ParticleEmitter2D"]={"Instance",{{"Acceleration","Motion","Vector2",true},{"Blend","Appearance","float",true},{"Brightness","Appearance","float",true},{"Color","Appearance","ColorSequence",true},{"Drag","Motion","float",true},{"EmissionAngle","Emission","float",true},{"EmissionMode","Emission","ParticleEmitter2DEmissionMode",true},{"EmissionOffset","Emission","Vector2",true},{"EmissionSpread","Emission","Vector2",true},{"Enabled","Emission","boolean",true},{"FlipbookBlendFrames","Flipbook","boolean",true},{"FlipbookFramerate","Flipbook","NumberRange",true},{"FlipbookLayout","Flipbook","ParticleFlipbookLayout",true},{"FlipbookMode","Flipbook","ParticleFlipbookMode",true},{"FlipbookSizeX","Flipbook","int",true},{"FlipbookSizeY","Flipbook","int",true},{"FlipbookStartRandom","Flipbook","boolean",true},{"Lifetime","Emission","NumberRange",true},{"LightInfluence","Appearance","float",true},{"LockedToParent","Particles","boolean",true},{"Rate","Emission","float",true},{"Rotation","Emission","NumberRange",true},{"RotSpeed","Emission","NumberRange",true},{"Size","Appearance","NumberSequence",true},{"Speed","Emission","NumberRange",true},{"SpreadAngle","Emission","float",true},{"Squash","Appearance","NumberSequence",true},{"TextureContent","Appearance","Content",true},{"TimeScale","Particles","float",true},{"Transparency","Appearance","NumberSequence",true},{"ZIndex","Appearance","int",true}}},
["Path"]={"Instance",{{"Status","Data","PathStatus",false}}},
["Path2D"]={"GuiBase",{{"Closed","Data","boolean",true},{"Color3","Data","Color3",true},{"Thickness","Data","float",true},{"Visible","Data","boolean",true},{"ZIndex","Data","int",true}}},
["PathfindingLink"]={"Instance",{{"Attachment0","Data","Attachment",true},{"Attachment1","Data","Attachment",true},{"IsBidirectional","Data","boolean",true},{"Label","Data","string",true}}},
["PathfindingModifier"]={"Instance",{{"Label","Data","string",true},{"PassThrough","Data","boolean",true}}},
["PathfindingService"]={"Instance",{}},
["PhysicsService"]={"Instance",{}},
["PhysicsSettings"]={"Instance",{}},
["PitchShiftSoundEffect"]={"SoundEffect",{{"Octave","State","float",true}}},
["PlaceSettings"]={"Instance",{}},
["Plane"]={"PlaneConstraint",{}},
["PlaneConstraint"]={"Constraint",{}},
["Platform"]={"Part",{}},
["Player"]={"Instance",{{"AccountAge","Data","int",false},{"AgeChecked","Data","AgeCheckStatus",false},{"AutoJumpEnabled","Data","boolean",true},{"CameraMaxZoomDistance","Camera","float",true},{"CameraMinZoomDistance","Camera","float",true},{"CameraMode","Camera","CameraMode",true},{"CanLoadCharacterAppearance","Behavior","boolean",true},{"Character","Data","Model",true},{"CharacterAppearanceId","Data","int64",true},{"DevCameraOcclusionMode","Camera","DevCameraOcclusionMode",true},{"DevComputerCameraMode","Camera","DevComputerCameraMovementMode",true},{"DevComputerMovementMode","Control","DevComputerMovementMode",true},{"DevEnableMouseLock","Camera","boolean",true},{"DeviceTrustLevel","Data","PlayerDeviceTrustLevel",false},{"DevTouchCameraMode","Camera","DevTouchCameraMovementMode",true},{"DevTouchMovementMode","Control","DevTouchMovementMode",true},{"DisplayName","Data","string",true},{"FollowUserId","Data","int64",false},{"FrustumStreaming","Data","FrustumStreamingMode",true},{"HasRobloxSubscription","Data","boolean",false},{"HasVerifiedBadge","Data","boolean",true},{"HealthDisplayDistance","Camera","float",true},{"MembershipType","Data","MembershipType",false},{"NameDisplayDistance","Camera","float",true},{"Neutral","Team","boolean",true},{"ReplicationFocus","Data","Instance",true},{"RespawnLocation","Data","SpawnLocation",true},{"Team","Team","Team",true},{"TeamColor","Team","BrickColor",true},{"User","Data","User",false},{"UserId","Data","int64",true}}},
["PlayerGui"]={"BasePlayerGui",{{"CurrentScreenOrientation","Data","ScreenOrientation",false},{"ScreenOrientation","Data","ScreenOrientation",true},{"SelectionImageObject","Appearance","GuiObject",true}}},
["PlayerListConfiguration"]={"BaseCoreGuiConfiguration",{{"Open","State","boolean",true}}},
["PlayerMouse"]={"Mouse",{}},
["PlayerScripts"]={"Instance",{}},
["PlayerViewService"]={"Instance",{}},
["Players"]={"Instance",{{"BanningEnabled","Behavior","boolean",true},{"BubbleChat","Data","boolean",false},{"CharacterAutoLoads","Behavior","boolean",true},{"ClassicChat","Data","boolean",false},{"LocalPlayer","Data","Player",false},{"MaxPlayers","Data","int",false},{"PreferredPlayers","Data","int",false},{"RespawnTime","Data","float",true},{"UseStrafingAnimations","Behavior","boolean",true}}},
["Plugin"]={"Instance",{{"CollisionEnabled","Data","boolean",false},{"GridSize","Data","float",false}}},
["PluginAction"]={"Instance",{{"ActionId","Data","string",false},{"AllowBinding","Data","boolean",false},{"StatusTip","Data","string",false},{"Text","Data","string",false}}},
["PluginCapabilities"]={"Instance",{}},
["PluginConnection"]={"Object",{}},
["PluginConnectionService"]={"Instance",{}},
["PluginDebugService"]={"Instance",{}},
["PluginDragEvent"]={"Instance",{{"Data","Data","string",false},{"MimeType","Data","string",false},{"Position","Data","Vector2",false},{"Sender","Data","string",false}}},
["PluginGui"]={"LayerCollector",{{"Title","Data","string",true}}},
["PluginGuiService"]={"Instance",{}},
["PluginManagementService"]={"Instance",{}},
["PluginManager"]={"Instance",{}},
["PluginManagerInterface"]={"Instance",{}},
["PluginMenu"]={"Instance",{{"Icon","Appearance","string",true},{"Title","Appearance","string",true}}},
["PluginMouse"]={"Mouse",{}},
["PluginToolbar"]={"Instance",{}},
["PluginToolbarButton"]={"Instance",{{"ClickableWhenViewportHidden","Appearance","boolean",true},{"Enabled","Appearance","boolean",true},{"Icon","Appearance","ContentId",true}}},
["PointLight"]={"Light",{{"Range","Appearance","float",true}}},
["PointsService"]={"Instance",{}},
["PolicyService"]={"Instance",{}},
["Pose"]={"PoseBase",{{"CFrame","Data","CFrame",true}}},
["PoseBase"]={"Instance",{{"EasingDirection","Data","PoseEasingDirection",true},{"EasingStyle","Data","PoseEasingStyle",true},{"Weight","Data","float",true}}},
["PostEffect"]={"Instance",{{"Enabled","State","boolean",true}}},
["PrismaticConstraint"]={"SlidingBallConstraint",{}},
["ProceduralModel"]={"Model",{{"GenerationError","Behavior","string",false},{"Generator","Behavior","ModuleScript",true},{"Size","Transform","Vector3",true}}},
["ProcessInstancePhysicsService"]={"Instance",{}},
["ProximityPrompt"]={"Instance",{{"ActionText","Data","string",true},{"AutoLocalize","Localization","boolean",true},{"ClickablePrompt","Data","boolean",true},{"Enabled","Data","boolean",true},{"Exclusivity","Data","ProximityPromptExclusivity",true},{"GamepadKeyCode","Data","KeyCode",true},{"HoldDuration","Data","float",true},{"KeyboardKeyCode","Data","KeyCode",true},{"MaxActivationDistance","Data","float",true},{"MaxIndicatorDistance","Data","float",true},{"ObjectText","Data","string",true},{"RequiresLineOfSight","Data","boolean",true},{"RootLocalizationTable","Localization","LocalizationTable",true},{"Style","Data","ProximityPromptStyle",true},{"UIOffset","Data","Vector2",true}}},
["ProximityPromptService"]={"Instance",{{"Enabled","Data","boolean",true},{"MaxIndicatorsVisible","Data","int",true},{"MaxPromptsVisible","Data","int",true}}},
["PublishService"]={"Instance",{}},
["PyramidHandleAdornment"]={"HandleAdornment",{{"DoubleSided","Appearance","boolean",true},{"Height","Data","float",true},{"Shading","Data","AdornShading",true},{"Sides","Data","int",true},{"Size","Data","float",true}}},
["RayValue"]={"ValueBase",{{"Value","Data","Ray",true}}},
["RecommendationPages"]={"Pages",{}},
["RecommendationService"]={"Instance",{}},
["ReflectionMetadata"]={"Instance",{}},
["ReflectionMetadataCallbacks"]={"Instance",{}},
["ReflectionMetadataClass"]={"ReflectionMetadataItem",{{"ExplorerImageIndex","Reflection","int",true},{"ExplorerOrder","Reflection","int",true},{"Insertable","Reflection","boolean",true},{"PreferredParent","Reflection","string",true}}},
["ReflectionMetadataClasses"]={"Instance",{}},
["ReflectionMetadataEnum"]={"ReflectionMetadataItem",{}},
["ReflectionMetadataEnumItem"]={"ReflectionMetadataItem",{}},
["ReflectionMetadataEnums"]={"Instance",{}},
["ReflectionMetadataEvents"]={"Instance",{}},
["ReflectionMetadataFunctions"]={"Instance",{}},
["ReflectionMetadataItem"]={"Instance",{{"Browsable","Reflection","boolean",true},{"ClassCategory","Reflection","string",true},{"ClientOnly","Reflection","boolean",true},{"Constraint","Reflection","string",true},{"Deprecated","Reflection","boolean",true},{"EditingDisabled","Reflection","boolean",true},{"EditorType","Reflection","string",true},{"FFlag","Reflection","string",true},{"IsBackend","Reflection","boolean",true},{"PropertyOrder","Reflection","int",true},{"ScriptContext","Reflection","string",true},{"ServerOnly","Reflection","boolean",true},{"SliderScaling","Reflection","string",true},{"UIMaximum","Reflection","double",true},{"UIMinimum","Reflection","double",true},{"UINumTicks","Reflection","double",true}}},
["ReflectionMetadataMember"]={"ReflectionMetadataItem",{}},
["ReflectionMetadataProperties"]={"Instance",{}},
["ReflectionMetadataYieldFunctions"]={"Instance",{}},
["ReflectionService"]={"Instance",{}},
["RemoteCommandService"]={"Instance",{}},
["RemoteDebuggerServer"]={"Instance",{}},
["RemoteEvent"]={"BaseRemoteEvent",{}},
["RemoteFunction"]={"Instance",{}},
["RenderSettings"]={"Instance",{}},
["ReplicatedFirst"]={"Instance",{}},
["ReplicatedStorage"]={"Instance",{}},
["ReverbSoundEffect"]={"SoundEffect",{{"DecayTime","State","float",true},{"Density","State","float",true},{"Diffusion","State","float",true},{"DryLevel","State","float",true},{"WetLevel","State","float",true}}},
["RigidConstraint"]={"Constraint",{}},
["RocketPropulsion"]={"BodyMover",{{"CartoonFactor","Goals","float",true},{"MaxSpeed","Thrust","float",true},{"MaxThrust","Thrust","float",true},{"MaxTorque","Turn","Vector3",true},{"Target","Goals","BasePart",true},{"TargetOffset","Goals","Vector3",true},{"TargetRadius","Goals","float",true},{"ThrustD","Thrust","float",true},{"ThrustP","Thrust","float",true},{"TurnD","Turn","float",true},{"TurnP","Turn","float",true}}},
["RodConstraint"]={"Constraint",{{"CurrentDistance","Derived","float",false},{"Length","Rod","float",true},{"LimitAngle0","Limits","float",true},{"LimitAngle1","Limits","float",true},{"LimitsEnabled","Rod","boolean",true},{"Thickness","Appearance","float",true}}},
["RopeConstraint"]={"Constraint",{{"CurrentDistance","Derived","float",false},{"Length","Rope","float",true},{"Restitution","Rope","float",true},{"Thickness","Appearance","float",true},{"WinchEnabled","Rope","boolean",true},{"WinchForce","Winch","float",true},{"WinchResponsiveness","Winch","float",true},{"WinchSpeed","Winch","float",true},{"WinchTarget","Winch","float",true}}},
["Rotate"]={"JointInstance",{}},
["RotateP"]={"DynamicRotate",{}},
["RotateV"]={"DynamicRotate",{}},
["RotationCurve"]={"Instance",{{"Length","Data","int",false}}},
["RunService"]={"Instance",{{"RunState","Data","RunState",false}}},
["RunningAverageItemDouble"]={"StatsItem",{}},
["RunningAverageItemInt"]={"StatsItem",{}},
["RunningAverageTimeIntervalItem"]={"StatsItem",{}},
["SceneAnalysisService"]={"Instance",{}},
["ScreenGui"]={"LayerCollector",{{"ClipToDeviceSafeArea","Appearance","boolean",true},{"DisplayOrder","Data","int",true},{"IgnoreGuiInset","Data","boolean",true},{"SafeAreaCompatibility","Appearance","SafeAreaCompatibility",true},{"ScreenInsets","Appearance","ScreenInsets",true}}},
["ScreenshotCapture"]={"Capture",{}},
["ScreenshotHud"]={"Instance",{{"CameraButtonIcon","Appearance","ContentId",true},{"CameraButtonIconContent","Appearance","Content",true},{"CameraButtonPosition","Appearance","UDim2",true},{"CloseButtonPosition","Appearance","UDim2",true},{"CloseWhenScreenshotTaken","Data","boolean",true},{"HideCoreGuiForCaptures","Data","boolean",true},{"HidePlayerGuiForCaptures","Data","boolean",true},{"Visible","State","boolean",true}}},
["Script"]={"BaseScript",{}},
["ScriptContext"]={"Instance",{}},
["ScriptDebuggerService"]={"Instance",{}},
["ScriptDocument"]={"Instance",{}},
["ScriptEditorService"]={"Instance",{}},
["ScriptProfilerService"]={"Instance",{}},
["ScriptService"]={"Instance",{}},
["ScrollingFrame"]={"GuiObject",{{"AbsoluteCanvasSize","Scrolling","Vector2",false},{"AbsoluteWindowSize","Scrolling","Vector2",false},{"AutomaticCanvasSize","Scrolling","AutomaticSize",true},{"BottomImage","Scrolling","ContentId",true},{"BottomImageContent","Scrolling","Content",true},{"CanvasPosition","Scrolling","Vector2",true},{"CanvasSize","Scrolling","UDim2",true},{"ElasticBehavior","Scrolling","ElasticBehavior",true},{"HorizontalScrollBarInset","Scrolling","ScrollBarInset",true},{"MidImage","Scrolling","ContentId",true},{"MidImageContent","Scrolling","Content",true},{"ScrollBarImageColor3","Scrolling","Color3",true},{"ScrollBarImageTransparency","Scrolling","float",true},{"ScrollBarThickness","Scrolling","int",true},{"ScrollingDirection","Scrolling","ScrollingDirection",true},{"ScrollingEnabled","Scrolling","boolean",true},{"TopImage","Scrolling","ContentId",true},{"TopImageContent","Scrolling","Content",true},{"VerticalScrollBarInset","Scrolling","ScrollBarInset",true},{"VerticalScrollBarPosition","Scrolling","VerticalScrollBarPosition",true}}},
["Seat"]={"Part",{{"Disabled","Control","boolean",true},{"Occupant","Control","Humanoid",false}}},
["Selection"]={"Instance",{{"SelectionThickness","Appearance","float",false}}},
["SelectionBox"]={"InstanceAdornment",{{"LineThickness","Appearance","float",true},{"SurfaceColor3","Appearance","Color3",true},{"SurfaceTransparency","Appearance","float",true}}},
["SelectionHighlightManager"]={"Instance",{}},
["SelectionLasso"]={"GuiBase3d",{{"Humanoid","Data","Humanoid",true}}},
["SelectionPartLasso"]={"SelectionLasso",{{"Part","Data","BasePart",true}}},
["SelectionPointLasso"]={"SelectionLasso",{{"Point","Data","Vector3",true}}},
["SelectionSphere"]={"PVAdornment",{{"SurfaceColor3","Appearance","Color3",true},{"SurfaceTransparency","Appearance","float",true}}},
["SelfViewConfiguration"]={"BaseCoreGuiConfiguration",{{"Open","State","boolean",true}}},
["SensorBase"]={"Instance",{{"UpdateType","Settings","SensorUpdateType",true}}},
["SerializationService"]={"Instance",{}},
["ServerReplicator"]={"NetworkReplicator",{}},
["ServerScriptService"]={"Instance",{}},
["ServerStorage"]={"Instance",{}},
["ServiceProvider"]={"Instance",{}},
["SharedTableRegistry"]={"Instance",{}},
["Shirt"]={"Clothing",{{"ShirtTemplate","Appearance","ContentId",true},{"ShirtTemplateContent","Appearance","Content",true}}},
["ShirtGraphic"]={"CharacterAppearance",{{"Color3","Appearance","Color3",true},{"Graphic","Appearance","ContentId",true},{"TextureContent","Appearance","Content",true}}},
["SkateboardController"]={"Controller",{{"Steer","Axes","float",false},{"Throttle","Axes","float",false}}},
["SkateboardPlatform"]={"Part",{{"Controller","Control","SkateboardController",false},{"ControllingHumanoid","Control","Humanoid",false},{"Steer","Control","int",true},{"StickyWheels","Control","boolean",true},{"Throttle","Control","int",true}}},
["Skin"]={"CharacterAppearance",{{"SkinColor","Appearance","BrickColor",true}}},
["Sky"]={"Instance",{{"CelestialBodiesShown","Appearance","boolean",true},{"MoonAngularSize","Appearance","float",true},{"MoonTextureContent","Appearance","Content",true},{"MoonTextureId","Appearance","ContentId",true},{"SkyboxBackContent","Appearance","Content",true},{"SkyboxBk","Appearance","ContentId",true},{"SkyboxDn","Appearance","ContentId",true},{"SkyboxDownContent","Appearance","Content",true},{"SkyboxFrontContent","Appearance","Content",true},{"SkyboxFt","Appearance","ContentId",true},{"SkyboxLeftContent","Appearance","Content",true},{"SkyboxLf","Appearance","ContentId",true},{"SkyboxOrientation","Appearance","Vector3",true},{"SkyboxRightContent","Appearance","Content",true},{"SkyboxRt","Appearance","ContentId",true},{"SkyboxUp","Appearance","ContentId",true},{"SkyboxUpContent","Appearance","Content",true},{"StarCount","Appearance","int",true},{"SunAngularSize","Appearance","float",true},{"SunTextureContent","Appearance","Content",true},{"SunTextureId","Appearance","ContentId",true}}},
["SlidingBallConstraint"]={"Constraint",{{"ActuatorType","Slider","ActuatorType",true},{"CurrentPosition","Derived","float",false},{"LimitsEnabled","Slider","boolean",true},{"LinearResponsiveness","Servo","float",true},{"LowerLimit","Limits","float",true},{"MotorMaxAcceleration","Motor","float",true},{"MotorMaxForce","Motor","float",true},{"Restitution","Limits","float",true},{"ServoMaxForce","Servo","float",true},{"Size","Appearance","float",true},{"Speed","Servo","float",true},{"TargetPosition","Servo","float",true},{"UpperLimit","Limits","float",true},{"Velocity","Motor","float",true}}},
["SlimContentProvider"]={"CacheableContentProvider",{}},
["Smoke"]={"Instance",{{"Color","Data","Color3",true},{"Enabled","Data","boolean",true},{"Opacity","Data","float",true},{"RiseVelocity","Data","float",true},{"Size","Data","float",true},{"TimeScale","Data","float",true}}},
["Snap"]={"JointInstance",{}},
["SocialService"]={"Instance",{}},
["SolidModelContentProvider"]={"CacheableContentProvider",{}},
["Sound"]={"Instance",{{"AudioContent","Asset","Content",true},{"IsLoaded","Asset","boolean",false},{"Looped","Playback","boolean",true},{"LoopRegion","Regions","NumberRange",true},{"PlaybackLoudness","Playback","double",false},{"PlaybackRegion","Regions","NumberRange",true},{"PlaybackRegionsEnabled","Playback","boolean",true},{"PlaybackSpeed","Playback","float",true},{"Playing","Playback","boolean",true},{"PlayOnRemove","Behavior","boolean",true},{"RollOffMaxDistance","Emitter","float",true},{"RollOffMinDistance","Emitter","float",true},{"RollOffMode","Emitter","RollOffMode",true},{"SoundGroup","Routing","SoundGroup",true},{"SoundId","Asset","ContentId",true},{"TimeLength","Asset","double",false},{"TimePosition","Playback","double",true},{"Volume","Playback","float",true}}},
["SoundEffect"]={"Instance",{{"Enabled","State","boolean",true},{"Priority","State","int",true}}},
["SoundGroup"]={"Instance",{{"Volume","State","float",true}}},
["SoundService"]={"Instance",{{"AcousticSimulationEnabled","Data","boolean",true},{"AmbientReverb","Data","ReverbType",true},{"CharacterSoundsUseNewApi","Data","RolloutState",false},{"DefaultListenerLocation","Listening","ListenerLocation",true},{"DistanceFactor","Data","float",true},{"DopplerScale","Data","float",true},{"ListenerCFrame","Listening","CFrame",true},{"ListenerObject","Listening","Instance",true},{"ListenerType","Listening","ListenerType",true},{"RespectFilteringEnabled","Data","boolean",true},{"RolloffScale","Data","float",true}}},
["Sparkles"]={"Instance",{{"Enabled","Data","boolean",true},{"SparkleColor","Data","Color3",true},{"TimeScale","Data","float",true}}},
["SpawnLocation"]={"Part",{{"AllowTeamChangeOnTouch","Teams","boolean",true},{"Duration","Forcefield","int",true},{"Enabled","Behavior","boolean",true},{"Neutral","Teams","boolean",true},{"TeamColor","Teams","BrickColor",true}}},
["SpawnerService"]={"Instance",{}},
["SpecialMesh"]={"FileMesh",{{"MeshType","Data","MeshType",true}}},
["SphereHandleAdornment"]={"HandleAdornment",{{"DoubleSided","Appearance","boolean",true},{"Radius","Data","float",true},{"Shading","Data","AdornShading",true}}},
["SpotLight"]={"Light",{{"Angle","Appearance","float",true},{"Face","Appearance","NormalId",true},{"Range","Appearance","float",true}}},
["SpringConstraint"]={"Constraint",{{"Coils","Appearance","float",true},{"CurrentLength","Derived","float",false},{"Damping","Spring","float",true},{"FreeLength","Spring","float",true},{"LimitsEnabled","Spring","boolean",true},{"MaxForce","Spring","float",true},{"MaxLength","Limits","float",true},{"MinLength","Limits","float",true},{"Radius","Appearance","float",true},{"Stiffness","Spring","float",true},{"Thickness","Appearance","float",true}}},
["StandalonePluginScripts"]={"Instance",{}},
["StandardPages"]={"Pages",{}},
["StarterCharacterScripts"]={"StarterPlayerScripts",{}},
["StarterGear"]={"Instance",{}},
["StarterGui"]={"BasePlayerGui",{{"ScreenOrientation","Data","ScreenOrientation",true},{"ShowDevelopmentGui","Data","boolean",true}}},
["StarterPack"]={"Instance",{}},
["StarterPlayer"]={"Instance",{{"AutoJumpEnabled","Mobile","boolean",true},{"CameraMaxZoomDistance","Camera","float",true},{"CameraMinZoomDistance","Camera","float",true},{"CameraMode","Camera","CameraMode",true},{"CharacterBreakJointsOnDeath","Character","boolean",true},{"CharacterJumpHeight","Character Jump Settings","float",true},{"CharacterJumpPower","Character Jump Settings","float",true},{"CharacterMaxSlopeAngle","Character","float",true},{"CharacterUseJumpPower","Character Jump Settings","boolean",true},{"CharacterWalkSpeed","Character","float",true},{"ClassicDeath","Character","boolean",true},{"CreateDefaultPlayerModule","Controls","boolean",true},{"DevCameraOcclusionMode","Camera","DevCameraOcclusionMode",true},{"DevComputerCameraMovementMode","Camera","DevComputerCameraMovementMode",true},{"DevComputerMovementMode","Controls","DevComputerMovementMode",true},{"DevTouchCameraMovementMode","Camera","DevTouchCameraMovementMode",true},{"DevTouchMovementMode","Controls","DevTouchMovementMode",true},{"EnableMouseLockOption","Controls","boolean",true},{"HealthDisplayDistance","Data","float",true},{"LoadCharacterAppearance","Character","boolean",true},{"LuaCharacterController","Controls","CharacterControlMode",true},{"NameDisplayDistance","Data","float",true},{"UserEmotesEnabled","Character","boolean",true}}},
["StarterPlayerScripts"]={"Instance",{}},
["Stats"]={"Instance",{{"ContactsCount","Data","int",false},{"DataReceiveKbps","Data","float",false},{"DataSendKbps","Data","float",false},{"FrameTime","Data","float",false},{"HeartbeatTime","Data","float",false},{"InstanceCount","Data","int",false},{"MemoryTrackingEnabled","Data","boolean",false},{"MovingPrimitivesCount","Data","int",false},{"PhysicsReceiveKbps","Data","float",false},{"PhysicsSendKbps","Data","float",false},{"PhysicsStepTime","Data","float",false},{"PrimitivesCount","Data","int",false},{"RenderCPUFrameTime","Data","float",false},{"RenderGPUFrameTime","Data","float",false},{"SceneDrawcallCount","Data","int",false},{"SceneTriangleCount","Data","int",false},{"ShadowsDrawcallCount","Data","int",false},{"ShadowsTriangleCount","Data","int",false},{"UI2DDrawcallCount","Data","int",false},{"UI2DTriangleCount","Data","int",false},{"UI3DDrawcallCount","Data","int",false},{"UI3DTriangleCount","Data","int",false}}},
["StatsItem"]={"Instance",{}},
["Status"]={"Model",{}},
["StopWatchReporter"]={"Instance",{}},
["StringValue"]={"ValueBase",{{"Value","Data","string",true}}},
["Studio"]={"Instance",{{"LocalAssetsFolder","Directories","QDir",false}}},
["StudioCaptureService"]={"Instance",{}},
["StudioDeviceSimulatorService"]={"Instance",{}},
["StudioScreenshotCapture"]={"Instance",{}},
["StudioService"]={"Instance",{{"ActiveScript","State","Instance",false},{"DraggerSolveConstraints","Data","boolean",false},{"GridSize","Data","float",false},{"RotateIncrement","Data","float",false},{"ShowConstraintDetails","Data","boolean",false},{"StudioLocaleId","State","string",false},{"UseLocalSpace","Data","boolean",true}}},
["StudioTestService"]={"Instance",{}},
["StudioTheme"]={"Instance",{}},
["StyleBase"]={"Instance",{}},
["StyleDerive"]={"Instance",{{"Priority","Data","int",true},{"StyleSheet","Data","StyleSheet",true}}},
["StyleLink"]={"Instance",{{"StyleSheet","Data","StyleSheet",true}}},
["StyleQuery"]={"Instance",{{"IsActive","Behavior","boolean",false}}},
["StyleRule"]={"StyleBase",{{"Priority","Data","int",true},{"Selector","Data","string",true},{"SelectorError","Data","string",false}}},
["StyleSheet"]={"StyleBase",{}},
["SunRaysEffect"]={"PostEffect",{{"Intensity","State","float",true},{"Spread","State","float",true}}},
["SurfaceAppearance"]={"Instance",{{"AlphaMode","Appearance","AlphaMode",true},{"Color","Appearance","Color3",true},{"ColorMapContent","Appearance","Content",false},{"EmissiveMaskContent","Appearance","Content",false},{"EmissiveStrength","Appearance","float",true},{"EmissiveTint","Appearance","Color3",true},{"MetalnessMapContent","Appearance","Content",false},{"NormalMapContent","Appearance","Content",false},{"ResampleMode","Appearance","ResamplerMode",true},{"RoughnessMapContent","Appearance","Content",false}}},
["SurfaceGui"]={"SurfaceGuiBase",{{"AlwaysOnTop","Data","boolean",true},{"Brightness","Data","float",true},{"CanvasSize","Sizing","Vector2",true},{"ClipsDescendants","Behavior","boolean",true},{"LightInfluence","Data","float",true},{"MaxDistance","Data","float",true},{"PixelsPerStud","Sizing","float",true},{"SizingMode","Sizing","SurfaceGuiSizingMode",true},{"ToolPunchThroughDistance","Data","float",true},{"ZOffset","Appearance","float",true}}},
["SurfaceGuiBase"]={"LayerCollector",{{"Active","Data","boolean",true},{"Adornee","Data","Instance",true},{"Face","Data","NormalId",true}}},
["SurfaceLight"]={"Light",{{"Angle","Appearance","float",true},{"Face","Appearance","NormalId",true},{"Range","Appearance","float",true}}},
["SurfaceSelection"]={"PartAdornment",{{"TargetSurface","Data","NormalId",true}}},
["SwimController"]={"ControllerBase",{{"PitchMaxTorque","Balance","float",true},{"PitchSpeedFactor","Balance","float",true},{"RollMaxTorque","Balance","float",true},{"RollSpeedFactor","Balance","float",true}}},
["TaskScheduler"]={"Instance",{{"SchedulerDutyCycle","Diagnostics","double",false},{"SchedulerRate","Diagnostics","double",false},{"ThreadPoolConfig","Configuration","ThreadPoolConfig",true},{"ThreadPoolSize","Diagnostics","int",false}}},
["Team"]={"Instance",{{"AutoAssignable","Data","boolean",true},{"TeamColor","Data","BrickColor",true}}},
["Teams"]={"Instance",{}},
["TeleportAsyncResult"]={"Instance",{{"PrivateServerId","Data","string",false},{"ReservedServerAccessCode","Data","string",false}}},
["TeleportOptions"]={"Instance",{{"ForcePublicServer","Data","boolean",true},{"ReservedServerId","Data","string",true},{"VipServerId","Data","string",true},{"ServerInstanceId","Data","string",true}}},
["TeleportService"]={"Instance",{}},
["Terrain"]={"BasePart",{{"Decoration","Appearance","boolean",true},{"GrassLength","Appearance","float",true},{"MaxExtents","Data","Region3int16",false},{"WaterColor","Appearance","Color3",true},{"WaterReflectance","Appearance","float",true},{"WaterTransparency","Appearance","float",true},{"WaterWaveSize","Appearance","float",true},{"WaterWaveSpeed","Appearance","float",true}}},
["TerrainDetail"]={"Instance",{{"EmissiveStrength","Appearance","float",true},{"EmissiveTint","Appearance","Color3",true},{"Face","Appearance","TerrainFace",true},{"MaterialPattern","Appearance","MaterialPattern",true},{"StudsPerTile","Appearance","float",true}}},
["TerrainRegion"]={"Instance",{{"SizeInCells","Data","Vector3",false}}},
["TestCase"]={"Object",{{"SuiteName","Data","string",false},{"TestId","Data","string",false},{"TestName","Data","string",false},{"TimeoutSec","Data","double",false}}},
["TestExecutionContext"]={"Object",{}},
["TestFailure"]={"Object",{{"Line","Data","int",false},{"Matcher","Data","string",false},{"Message","Data","string",false},{"StackTrace","Data","string",false}}},
["TestResult"]={"Object",{{"Duration","Data","double",false},{"FailedChecks","Data","int",false},{"PassedChecks","Data","int",false},{"SkipReason","Data","string",false},{"Status","Data","TestCaseStatus",false},{"SuiteName","Data","string",false},{"TestId","Data","string",false},{"TestName","Data","string",false},{"UncaughtError","Data","string",false}}},
["TestRunResult"]={"Object",{{"Duration","Data","double",false},{"Failed","Data","int",false},{"Passed","Data","int",false},{"Skipped","Data","int",false},{"Status","Data","TestRunStatus",false},{"Summary","Data","string",false},{"Total","Data","int",false}}},
["TestService"]={"Instance",{{"Enabled","Data","boolean",false}}},
["TestSuite"]={"Object",{{"SuiteName","Data","string",false},{"TimeoutSec","Data","double",false}}},
["TextBox"]={"GuiObject",{{"ClearTextOnFocus","Data","boolean",true},{"ContentText","Text","string",false},{"CursorPosition","Data","int",true},{"FontFace","Text","Datatype.Font",true},{"LineHeight","Text","float",true},{"MaxVisibleGraphemes","Text","int",true},{"MultiLine","Data","boolean",true},{"OpenTypeFeatures","Text","string",true},{"OpenTypeFeaturesError","Text","string",false},{"PlaceholderColor3","Text","Color3",true},{"PlaceholderText","Text","string",true},{"RichText","Text","boolean",true},{"SelectionStart","Data","int",true},{"ShowNativeInput","Data","boolean",true},{"Text","Text","string",true},{"TextBounds","Text","Vector2",false},{"TextColor3","Text","Color3",true},{"TextDirection","Text","TextDirection",true},{"TextEditable","Data","boolean",true},{"TextFits","Text","boolean",false},{"TextScaled","Text","boolean",true},{"TextSize","Text","float",true},{"TextStrokeColor3","Text","Color3",true},{"TextStrokeTransparency","Text","float",true},{"TextTransparency","Text","float",true},{"TextTruncate","Text","TextTruncate",true},{"TextWrapped","Text","boolean",true},{"TextXAlignment","Text","TextXAlignment",true},{"TextYAlignment","Text","TextYAlignment",true}}},
["TextBoxService"]={"Instance",{}},
["TextButton"]={"GuiButton",{{"ContentText","Text","string",false},{"FontFace","Text","Datatype.Font",true},{"LineHeight","Text","float",true},{"MaxVisibleGraphemes","Text","int",true},{"OpenTypeFeatures","Text","string",true},{"OpenTypeFeaturesError","Text","string",false},{"RichText","Text","boolean",true},{"Text","Text","string",true},{"TextBounds","Text","Vector2",false},{"TextColor3","Text","Color3",true},{"TextDirection","Text","TextDirection",true},{"TextFits","Text","boolean",false},{"TextScaled","Text","boolean",true},{"TextSize","Text","float",true},{"TextStrokeColor3","Text","Color3",true},{"TextStrokeTransparency","Text","float",true},{"TextTransparency","Text","float",true},{"TextTruncate","Text","TextTruncate",true},{"TextWrapped","Text","boolean",true},{"TextXAlignment","Text","TextXAlignment",true},{"TextYAlignment","Text","TextYAlignment",true}}},
["TextChannel"]={"Instance",{{"DirectChatRequester","Data","Player",false}}},
["TextChannelWindow"]={"GuiObject",{{"Target","Data","TextChannel",true},{"FontFace","Appearance","Datatype.Font",true},{"UseDefaultFont","Appearance","boolean",true}}},
["TextChatCommand"]={"Instance",{{"MatchMode","Behavior","TextChatCommandMatchMode",true},{"AutocompleteVisible","Behavior","boolean",true},{"DeliverMessage","Behavior","boolean",true},{"Enabled","Behavior","boolean",true},{"PrimaryAlias","Behavior","string",true},{"SecondaryAlias","Behavior","string",true}}},
["TextChatConfigurations"]={"Instance",{}},
["TextChatMessage"]={"Instance",{{"BubbleChatMessageProperties","Data","BubbleChatMessageProperties",true},{"ChatWindowMessageProperties","Data","ChatWindowMessageProperties",true},{"MessageId","Data","string",true},{"Metadata","Data","string",true},{"PrefixText","Data","string",true},{"Status","Data","TextChatMessageStatus",true},{"Text","Data","string",true},{"TextChannel","Data","TextChannel",true},{"TextSource","Data","TextSource",true},{"Timestamp","Data","DateTime",true},{"Translation","Data","string",true}}},
["TextChatMessageProperties"]={"Instance",{{"PrefixText","Data","string",true},{"Text","Data","string",true},{"Translation","Data","string",true}}},
["TextChatService"]={"Instance",{{"ChatTranslationEnabled","Data","boolean",true},{"ChatVersion","Data","ChatVersion",false},{"CreateDefaultCommands","Data","boolean",true},{"CreateDefaultTextChannels","Data","boolean",true}}},
["TextFilterResult"]={"Instance",{}},
["TextFilterTranslatedResult"]={"Instance",{{"SourceLanguage","Data","string",false},{"SourceText","Data","TextFilterResult",false}}},
["TextGenerator"]={"Instance",{{"Seed","Data","int",true},{"SystemPrompt","Data","string",true},{"Temperature","Data","float",true},{"TopP","Data","float",true}}},
["TextLabel"]={"GuiLabel",{{"ContentText","Text","string",false},{"FontFace","Text","Datatype.Font",true},{"LineHeight","Text","float",true},{"MaxVisibleGraphemes","Text","int",true},{"OpenTypeFeatures","Text","string",true},{"OpenTypeFeaturesError","Text","string",false},{"RichText","Text","boolean",true},{"Text","Text","string",true},{"TextBounds","Text","Vector2",false},{"TextColor3","Text","Color3",true},{"TextDirection","Text","TextDirection",true},{"TextFits","Text","boolean",false},{"TextScaled","Text","boolean",true},{"TextSize","Text","float",true},{"TextStrokeColor3","Text","Color3",true},{"TextStrokeTransparency","Text","float",true},{"TextTransparency","Text","float",true},{"TextTruncate","Text","TextTruncate",true},{"TextWrapped","Text","boolean",true},{"TextXAlignment","Text","TextXAlignment",true},{"TextYAlignment","Text","TextYAlignment",true}}},
["TextService"]={"Instance",{}},
["TextSource"]={"Instance",{{"CanSend","Data","boolean",true},{"UserId","Data","int64",false}}},
["Texture"]={"Decal",{{"OffsetStudsU","Appearance","float",true},{"OffsetStudsV","Appearance","float",true},{"StudsPerTileU","Appearance","float",true},{"StudsPerTileV","Appearance","float",true}}},
["TimerService"]={"Instance",{}},
["Tool"]={"BackpackItem",{{"CanBeDropped","Behavior","boolean",true},{"Enabled","State","boolean",true},{"Grip","Transform","CFrame",true},{"ManualActivationOnly","Behavior","boolean",true},{"RequiresHandle","Behavior","boolean",true},{"ToolTip","Appearance","string",true}}},
["Torque"]={"Constraint",{{"RelativeTo","Torque","ActuatorRelativeTo",true},{"Torque","Torque","Vector3",true}}},
["TorsionSpringConstraint"]={"Constraint",{{"Coils","Appearance","float",true},{"CurrentAngle","Derived","float",false},{"Damping","Spring","float",true},{"LimitsEnabled","Spring","boolean",true},{"MaxAngle","Limits","float",true},{"MaxTorque","Spring","float",true},{"Radius","Appearance","float",true},{"Restitution","Limits","float",true},{"Stiffness","Spring","float",true}}},
["TotalCountTimeIntervalItem"]={"StatsItem",{}},
["TouchInputService"]={"Instance",{}},
["TouchTransmitter"]={"Instance",{}},
["Trail"]={"Instance",{{"Attachment0","Data","Attachment",true},{"Attachment1","Data","Attachment",true},{"Brightness","Appearance","float",true},{"Color","Appearance","ColorSequence",true},{"Enabled","Emission","boolean",true},{"FaceCamera","Appearance","boolean",true},{"Lifetime","Emission","float",true},{"LightEmission","Appearance","float",true},{"LightInfluence","Appearance","float",true},{"MaxLength","Emission","float",true},{"MinLength","Emission","float",true},{"Texture","Appearance","ContentId",true},{"TextureContent","Appearance","Content",true},{"TextureLength","Appearance","float",true},{"TextureMode","Appearance","TextureMode",true},{"Transparency","Appearance","NumberSequence",true},{"WidthScale","Emission","NumberSequence",true}}},
["Translator"]={"Instance",{{"LocaleId","Behavior","string",false}}},
["TremoloSoundEffect"]={"SoundEffect",{{"Depth","State","float",true},{"Duty","State","float",true},{"Frequency","State","float",true}}},
["TriangleMeshPart"]={"BasePart",{{"CollisionFidelity","Collision","CollisionFidelity",true},{"CollisionPrecision","Collision","float",false},{"FluidFidelity","Behavior","FluidFidelity",true},{"MeshSize","Data","Vector3",false}}},
["TrussPart"]={"BasePart",{{"Style","Part","Style",true}}},
["Tween"]={"TweenBase",{{"Instance","Data","Instance",false},{"TweenInfo","Data","TweenInfo",false}}},
["TweenBase"]={"Instance",{{"PlaybackState","Behavior","PlaybackState",false}}},
["TweenService"]={"Instance",{}},
["UIAspectRatioConstraint"]={"UIConstraint",{{"AspectRatio","Behavior","float",true},{"AspectType","Behavior","AspectType",true},{"DominantAxis","Behavior","DominantAxis",true}}},
["UIBase"]={"Instance",{}},
["UIBlur"]={"UIComponent",{{"Color","Appearance","Color3",true},{"Enabled","Data","boolean",true},{"Strength","Appearance","UIBlurStrength",true},{"Transparency","Appearance","float",true}}},
["UIComponent"]={"UIBase",{}},
["UIConstraint"]={"UIComponent",{}},
["UICorner"]={"UIComponent",{{"BottomLeftRadius","Individual Corners","UDim",true},{"BottomRightRadius","Individual Corners","UDim",true},{"CornerRadius","Appearance","UDim",true},{"TopLeftRadius","Individual Corners","UDim",true},{"TopRightRadius","Individual Corners","UDim",true}}},
["UIDragDetector"]={"UIComponent",{{"ActivatedCursorIcon","Image","ContentId",true},{"ActivatedCursorIconContent","Image","Content",true},{"BoundingBehavior","Behavior","UIDragDetectorBoundingBehavior",true},{"BoundingUI","Behavior","GuiBase2d",true},{"CursorIcon","Image","ContentId",true},{"CursorIconContent","Image","Content",true},{"DragAxis","Drag Directions","Vector2",true},{"DragRelativity","Behavior","UIDragDetectorDragRelativity",true},{"DragRotation","Dragged Amount","float",true},{"DragSpace","Behavior","UIDragDetectorDragSpace",true},{"DragStyle","Behavior","UIDragDetectorDragStyle",true},{"DragUDim2","Dragged Amount","UDim2",true},{"Enabled","Behavior","boolean",true},{"MaxDragAngle","Drag Limits","float",true},{"MaxDragTranslation","Drag Limits","UDim2",true},{"MinDragAngle","Drag Limits","float",true},{"MinDragTranslation","Drag Limits","UDim2",true},{"ReferenceUIInstance","Behavior","GuiObject",true},{"ResponseStyle","Behavior","UIDragDetectorResponseStyle",true},{"SelectionModeDragSpeed","Behavior","UDim2",true},{"SelectionModeRotateSpeed","Behavior","float",true},{"UIDragSpeedAxisMapping","Behavior","UIDragSpeedAxisMapping",true}}},
["UIFlexItem"]={"UIComponent",{{"FlexMode","Appearance","UIFlexMode",true},{"GrowRatio","Appearance","float",true},{"ItemLineAlignment","Appearance","ItemLineAlignment",true},{"ShrinkRatio","Appearance","float",true}}},
["UIGradient"]={"UIComponent",{{"Color","Appearance","ColorSequence",true},{"Enabled","Appearance","boolean",true},{"Offset","Appearance","Vector2",true},{"Rotation","Appearance","float",true},{"Scale","Appearance","float",true},{"TileMode","Appearance","GradientTileMode",true},{"Transparency","Appearance","NumberSequence",true},{"Type","Appearance","GradientType",true}}},
["UIGridLayout"]={"UIGridStyleLayout",{{"AbsoluteCellCount","Data","Vector2",false},{"AbsoluteCellSize","Data","Vector2",false},{"CellPadding","Appearance","UDim2",true},{"CellSize","Appearance","UDim2",true},{"FillDirectionMaxCells","Behavior","int",true},{"StartCorner","Behavior","StartCorner",true}}},
["UIGridStyleLayout"]={"UILayout",{{"AbsoluteContentSize","Data","Vector2",false},{"FillDirection","Behavior","FillDirection",true},{"HorizontalAlignment","Alignment","HorizontalAlignment",true},{"SortOrder","Behavior","SortOrder",true},{"VerticalAlignment","Alignment","VerticalAlignment",true}}},
["UILayout"]={"UIComponent",{}},
["UIListLayout"]={"UIGridStyleLayout",{{"HorizontalFlex","Alignment","UIFlexAlignment",true},{"ItemLineAlignment","Alignment","ItemLineAlignment",true},{"Padding","Appearance","UDim",true},{"VerticalFlex","Alignment","UIFlexAlignment",true},{"Wraps","Behavior","boolean",true}}},
["UIPadding"]={"UIComponent",{{"PaddingBottom","Behavior","UDim",true},{"PaddingLeft","Behavior","UDim",true},{"PaddingRight","Behavior","UDim",true},{"PaddingTop","Behavior","UDim",true}}},
["UIPageLayout"]={"UIGridStyleLayout",{{"Animated","Appearance","boolean",true},{"Circular","Appearance","boolean",true},{"CurrentPage","Data","GuiObject",false},{"EasingDirection","Appearance","EasingDirection",true},{"EasingStyle","Appearance","EasingStyle",true},{"GamepadInputEnabled","Input","boolean",true},{"Padding","Appearance","UDim",true},{"ScrollWheelInputEnabled","Input","boolean",true},{"TouchInputEnabled","Input","boolean",true},{"TweenTime","Appearance","float",true}}},
["UIScale"]={"UIComponent",{{"Scale","Behavior","float",true}}},
["UIShadow"]={"UIComponent",{{"BlurRadius","Appearance","UDim",true},{"Color","Appearance","Color3",true},{"Enabled","Data","boolean",true},{"Inset","Appearance","boolean",true},{"Mode","Appearance","ApplyShadowMode",true},{"Offset","Appearance","UDim2",true},{"ShowBehindParent","Appearance","boolean",true},{"Spread","Appearance","UDim2",true},{"Transparency","Appearance","float",true},{"ZIndex","Appearance","int",true}}},
["UISizeConstraint"]={"UIConstraint",{{"MaxSize","Behavior","Vector2",true},{"MinSize","Behavior","Vector2",true}}},
["UIStroke"]={"UIComponent",{{"ApplyStrokeMode","Appearance","ApplyStrokeMode",true},{"BorderOffset","Appearance","UDim",true},{"BorderStrokePosition","Appearance","BorderStrokePosition",true},{"Color","Appearance","Color3",true},{"Enabled","Data","boolean",true},{"LineJoinMode","Appearance","LineJoinMode",true},{"StrokeSizingMode","Appearance","StrokeSizingMode",true},{"Thickness","Appearance","float",true},{"Transparency","Appearance","float",true},{"ZIndex","Appearance","int",true}}},
["UITableLayout"]={"UIGridStyleLayout",{{"FillEmptySpaceColumns","Appearance","boolean",true},{"FillEmptySpaceRows","Appearance","boolean",true},{"MajorAxis","Behavior","TableMajorAxis",true},{"Padding","Appearance","UDim2",true}}},
["UITextSizeConstraint"]={"UIConstraint",{{"MaxTextSize","Behavior","int",true},{"MinTextSize","Behavior","int",true}}},
["UnionOperation"]={"PartOperation",{}},
["UniqueIdLookupService"]={"Instance",{}},
["UniversalConstraint"]={"Constraint",{{"LimitsEnabled","Universal","boolean",true},{"MaxAngle","Limits","float",true},{"Radius","Appearance","float",true},{"Restitution","Limits","float",true}}},
["UnreliableRemoteEvent"]={"BaseRemoteEvent",{}},
["UserGameSettings"]={"Instance",{{"ComputerCameraMovementMode","Control","ComputerCameraMovementMode",true},{"ComputerMovementMode","Control","ComputerMovementMode",true},{"ControlMode","Control","ControlMode",true},{"GamepadCameraSensitivity","Data","float",true},{"MouseSensitivity","Data","float",true},{"RCCProfilerRecordFrameRate","Data","int",true},{"RCCProfilerRecordTimeFrame","Data","int",true},{"RotationType","Control","RotationType",true},{"SavedQualityLevel","Appearance","SavedQualitySetting",true},{"TouchCameraMovementMode","Control","TouchCameraMovementMode",true},{"TouchMovementMode","Control","TouchMovementMode",true},{"VignetteEnabled","Data","boolean",false},{"VRSmoothRotationEnabled","Data","boolean",false}}},
["UserInputService"]={"Instance",{{"AccelerometerEnabled","Data","boolean",false},{"GamepadEnabled","Data","boolean",false},{"GyroscopeEnabled","Data","boolean",false},{"KeyboardEnabled","Data","boolean",false},{"MouseBehavior","Data","MouseBehavior",true},{"MouseDeltaSensitivity","Data","float",true},{"MouseEnabled","Data","boolean",false},{"MouseIcon","Data","ContentId",true},{"MouseIconContent","Data","Content",true},{"MouseIconEnabled","Data","boolean",true},{"OnScreenKeyboardPosition","Data","Vector2",false},{"OnScreenKeyboardSize","Data","Vector2",false},{"OnScreenKeyboardVisible","Data","boolean",false},{"PreferredInput","Data","PreferredInput",false},{"TouchEnabled","Data","boolean",false},{"VREnabled","Data","boolean",false}}},
["UserService"]={"Instance",{}},
["UserSettings"]={"GenericSettings",{}},
["VRService"]={"Instance",{{"AutomaticScaling","Behavior","VRScaling",true},{"AvatarGestures","Behavior","boolean",true},{"ControllerModels","Behavior","VRControllerModelMode",true},{"FadeOutViewOnCollision","Behavior","boolean",true},{"GuiInputUserCFrame","Behavior","UserCFrame",true},{"LaserPointer","Behavior","VRLaserPointerMode",true},{"ThirdPersonFollowCamEnabled","Data","boolean",false},{"VREnabled","Data","boolean",false}}},
["ValueBase"]={"Instance",{}},
["ValueCurve"]={"Instance",{{"Length","Data","int",false},{"ValueType","Data","string",false}}},
["Vector3Curve"]={"Instance",{}},
["Vector3Value"]={"ValueBase",{{"Value","Data","Vector3",true}}},
["VectorForce"]={"Constraint",{{"ApplyAtCenterOfMass","VectorForce","boolean",true},{"Force","VectorForce","Vector3",true},{"RelativeTo","VectorForce","ActuatorRelativeTo",true}}},
["VehicleController"]={"Controller",{}},
["VehicleSeat"]={"BasePart",{{"AreHingesDetected","Control","int",false},{"Disabled","Control","boolean",true},{"HeadsUpDisplay","Control","boolean",true},{"MaxSpeed","Control","float",true},{"Occupant","Control","Humanoid",false},{"Steer","Control","int",true},{"SteerFloat","Control","float",true},{"Throttle","Control","int",true},{"ThrottleFloat","Control","float",true},{"Torque","Control","float",true},{"TurnSpeed","Control","float",true}}},
["VelocityMotor"]={"JointInstance",{{"CurrentAngle","Data","float",true},{"DesiredAngle","Data","float",true},{"Hole","Data","Hole",true},{"MaxVelocity","Data","float",true}}},
["VideoCapture"]={"Capture",{{"TimeLength","Data","double",false}}},
["VideoCaptureService"]={"Instance",{}},
["VideoDisplay"]={"GuiObject",{{"ResampleMode","Video","ResamplerMode",true},{"ScaleType","Video","ScaleType",true},{"TileSize","Video","UDim2",true},{"VideoColor3","Video","Color3",true},{"VideoRectOffset","Video","Vector2",true},{"VideoRectSize","Video","Vector2",true},{"VideoTransparency","Video","float",true}}},
["VideoFrame"]={"GuiObject",{{"IsLoaded","Video","boolean",false},{"Looped","Video","boolean",true},{"Playing","Video","boolean",true},{"Resolution","Video","Vector2",false},{"RollOffMaxDistance","Video","float",true},{"RollOffMinDistance","Video","float",true},{"RollOffMode","Video","RollOffMode",true},{"TimeLength","Video","double",false},{"TimePosition","Video","double",true},{"Video","Video","ContentId",true},{"VideoContent","Video","Content",true},{"Volume","Video","float",true}}},
["VideoPlayer"]={"Instance",{{"IsLoaded","Asset","boolean",false},{"IsPlaying","Playback","boolean",false},{"Looping","Playback","boolean",true},{"PlaybackSpeed","Playback","float",true},{"Resolution","Asset","Vector2",false},{"TimeLength","Asset","double",false},{"TimePosition","Playback","double",true},{"VideoContent","Asset","Content",true},{"Volume","State","float",true}}},
["VideoSampler"]={"Object",{{"TimeLength","Data","double",false},{"VideoContent","Data","Content",false}}},
["VideoService"]={"Instance",{}},
["ViewportCamera"]={"Camera",{}},
["ViewportFrame"]={"GuiObject",{{"Ambient","Appearance","Color3",true},{"CurrentCamera","Data","Camera",true},{"ImageColor3","Image","Color3",true},{"ImageTransparency","Image","float",true},{"LightColor","Appearance","Color3",true},{"LightDirection","Appearance","Vector3",true}}},
["VirtualInput"]={"Object",{}},
["VirtualInputManager"]={"Instance",{}},
["VirtualUser"]={"Instance",{}},
["VisibilityCheckDispatcher"]={"Instance",{}},
["Visit"]={"Instance",{}},
["VoiceChatService"]={"Instance",{{"DefaultDistanceAttenuation","Behavior","VoiceChatDistanceAttenuationType",true},{"EnableDefaultVoice","Behavior","boolean",true},{"UseAudioApi","Behavior","AudioApiRollout",true}}},
["WebStreamClient"]={"Object",{{"ConnectionState","Data","WebStreamClientState",false}}},
["WedgePart"]={"FormFactorPart",{}},
["Weld"]={"JointInstance",{}},
["WeldConstraint"]={"Instance",{{"Active","Behavior","boolean",false},{"Enabled","Behavior","boolean",true},{"Part0","Parts","BasePart",true},{"Part1","Parts","BasePart",true}}},
["Wire"]={"Instance",{{"Connected","Connections","boolean",false},{"SourceInstance","Connections","Instance",true},{"SourceName","Connections","string",true},{"TargetInstance","Connections","Instance",true},{"TargetName","Connections","string",true}}},
["WireframeHandleAdornment"]={"HandleAdornment",{{"Scale","Data","Vector3",true},{"Thickness","Data","float",true}}},
["Workspace"]={"WorldRoot",{{"AirDensity","AirProperties","float",true},{"AirTurbulenceIntensity","AirProperties","float",true},{"AllowThirdPartySales","Behavior","boolean",true},{"AuthorityMode","Server Authority","AuthorityMode",true},{"ClientAnimatorThrottling","Behavior","ClientAnimatorThrottlingMode",true},{"CurrentCamera","Data","Camera",true},{"DistributedGameTime","Data","double",true},{"FallenPartsDestroyHeight","Behavior","float",true},{"FallHeightEnabled","Behavior","boolean",true},{"GlobalWind","AirProperties","Vector3",true},{"Gravity","Behavior","float",true},{"InsertPoint","Data","Vector3",true},{"LuauTypeCheckMode","Scripting","LuauTypeCheckMode",true},{"PredictiveStreamingMode","Streaming","PredictiveStreamingMode",true},{"NextGenerationPhysicsSolver","Behavior","RolloutState",true},{"Retargeting","Behavior","AnimatorRetargetingMode",true},{"StreamingEnabled","Streaming","boolean",true},{"StreamingIntegrityMode","Streaming","StreamingIntegrityMode",true},{"StreamingMinRadius","Streaming","int",true},{"StreamingTargetRadius","Streaming","int",true},{"StreamOutBehavior","Streaming","StreamOutBehavior",true},{"Terrain","Behavior","Terrain",false}}},
["WorldModel"]={"WorldRoot",{{"UseWorkspaceCollisionGroups","Behavior","boolean",true}}},
["WorldRoot"]={"Model",{}},
["WrapDeformer"]={"BaseWrap",{}},
["WrapLayer"]={"BaseWrap",{{"AutoSkin","Behavior","WrapLayerAutoSkin",true},{"BindOffset","Tuning","CFrame",true},{"Enabled","Behavior","boolean",true},{"NonUniformScaleContent","FittingMaps","Content",true},{"Order","Appearance","int",true},{"ReferenceMeshContent","Appearance","Content",true},{"ReferenceMeshId","Appearance","ContentId",true},{"ReferenceOrigin","Appearance","CFrame",true},{"ReferenceOriginWorld","Data","CFrame",false},{"RotateUniformScaleContent","FittingMaps","Content",true},{"TargetShaping","FittingMaps","float",true},{"UniformScaleContent","FittingMaps","Content",true}}},
["WrapTarget"]={"BaseWrap",{}},
["WrapTextureTransfer"]={"Instance",{{"ReferenceCageMeshContent","Appearance","Content",true},{"UVMaxBound","Appearance","Vector2",true},{"UVMinBound","Appearance","Vector2",true}}},
}
end)()
Modules.PropertyCatalog = (function()
local P={}
function P.schema(class)
    local out,seen={},{};local schema=Modules.PropertySchema;local visited={}
    while class and not visited[class] do
        visited[class]=true;local entry=schema[class];if not entry then break end
        for _,p in ipairs(entry[2]) do if not seen[p[1]] then seen[p[1]]=true;out[#out+1]=p end end
        class=entry[1]
    end
    table.sort(out,function(a,b) if a[2]==b[2] then return a[1]<b[1] end return a[2]<b[2] end)
    return out
end
function P.rows(obj)
    local out={};if not obj or not obj.Parent then return out end
    for _,p in ipairs(P.schema(obj.ClassName)) do
        local ok,v=pcall(function() return obj[p[1]] end)
        if ok then out[#out+1]={name=p[1],category=p[2],kind=p[3],writable=p[4],value=v} end
    end
    local attrs=obj:GetAttributes();for k,v in pairs(attrs) do if k~='SourceText' then out[#out+1]={name=k,category='Attributes',kind=typeof(v),value=v,attribute=true,writable=true} end end
    for _,v in ipairs(obj:GetTags()) do out[#out+1]={name=v,category='Tags',kind='tag',value=true} end
    table.sort(out,function(a,b) if a.category==b.category then return a.name<b.name end return a.category<b.category end)
    return out
end
function P.format(v)
    if typeof(v)=='Color3' then return string.format('%d, %d, %d',math.round(v.R*255),math.round(v.G*255),math.round(v.B*255)) end
    return tostring(v):sub(1,1000)
end
return P

end)()
Modules.ValueParser = (function()
local V={}
local function nums(text,n)
    local a=string.split(text,',');if #a~=n then return nil end
    for i=1,n do local x=tonumber(a[i]);if not x or x~=x or math.abs(x)==math.huge then return nil end;a[i]=x end
    return a
end
function V.parse(text,old)
    local kind=typeof(old)
    if kind=='string' then return true,text end
    if kind=='boolean' then if text=='true' then return true,true elseif text=='false' then return true,false end
    elseif kind=='number' then local n=tonumber(text);if n and n==n and math.abs(n)<math.huge then return true,n end
    elseif kind=='Vector2' then local a=nums(text,2);if a then return true,Vector2.new(table.unpack(a)) end
    elseif kind=='Vector3' then local a=nums(text,3);if a then return true,Vector3.new(table.unpack(a)) end
    elseif kind=='Color3' then local a=nums(text,3);if a and math.min(table.unpack(a))>=0 and math.max(table.unpack(a))<=255 then return true,Color3.fromRGB(table.unpack(a)) end
    elseif kind=='EnumItem' then local ok,v=pcall(function() return old.EnumType[text:gsub('^Enum%.[^.]+%.','')] end);if ok and typeof(v)=='EnumItem' then return true,v end
    end
    return false,'Unsupported value or invalid format'
end
function V.supports(v)
    return table.find({'string','boolean','number','Vector2','Vector3','Color3','EnumItem'},typeof(v))~=nil
end
return V

end)()
Modules.Properties = (function()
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

end)()
Modules.Lexer = (function()
local Lexer = {}
function Lexer.scan(s)
    assert(type(s)=="string" and #s<=200000,"Source limit: 200000 bytes")
    local t, i, line = {},1,1
    local function emit(j,kind)
        local x=s:sub(i,j-1)
        t[#t+1]={text=x,kind=kind,a=i,b=j-1,line=line}
        local _,n=x:gsub("\n",""); line+=n; i=j
    end
    local function longAt(p)
        local eq=s:sub(p):match("^%[(=*)%[")
        if eq then
            local _,b=s:find("]"..eq.."]",p+#eq+2,true)
            assert(b,"Unclosed long literal")
            return b+1
        end
    end
    while i<=#s do
        local c=s:sub(i,i); local j=i+1
        if c:match("%s") then
            while j<=#s and s:sub(j,j):match("%s") do j+=1 end
            emit(j,"space")
        elseif s:sub(i,i+1)=="--" then
            j=longAt(i+2) or s:find("\n",i+2,true) or #s+1
            emit(j,"comment")
        elseif c=="`" then error("Interpolated strings: no safe rename in this release")
        elseif c=="'" or c=='"' then
            while j<=#s and s:sub(j,j)~=c do
                if s:sub(j,j)=="\\" then j+=1 end
                j+=1
            end
            assert(j<=#s,"Unclosed string"); emit(j+1,"string")
        elseif c=="[" and longAt(i) then emit(longAt(i),"string")
        elseif c:match("[%a_]") then
            while j<=#s and s:sub(j,j):match("[%w_]") do j+=1 end
            emit(j,"id")
        else
            local two=s:sub(i,i+1)
            if two=="::" or two==".." or two=="==" or two=="~=" or two=="<=" or two==">=" then j+=1 end
            emit(j,"symbol")
        end
    end
    return t
end
return Lexer

end)()
Modules.DomainHints = (function()
local H={}
local methods={GetPropertyChangedSignal='propertyChangedSignal',GetAttributeChangedSignal='attributeChangedSignal',GetAppliedDescription='humanoidDescription',GetAccessories='accessories',GetBoundingBox='boundingBox',GetChildren='children',GetDescendants='descendants',GetComponents='components',GetWaypoints='waypoints',GetValueChangedSignal='valueChangedSignal',GetMemoryStoreService='memoryStore',GetPartBoundsInRadius='nearbyParts',GetPartsInPart='overlappingParts',FindPartOnRay='hitPart',GetGuiObjectsAtPosition='guiObjects',GetPlayingAnimationTracks='playingTracks',LoadAnimation='animationTrack',GetKeyframeSequenceAsync='keyframeSequence',GetSortedAsync='sortedPages',GetCurrentPage='currentPage',GetDataStore='dataStore',GetOrderedDataStore='orderedDataStore',GetTranslatorForPlayerAsync='translator',GetPlayerByUserId='player',GetFriendsAsync='friendPages',GetHumanoidDescriptionFromUserId='humanoidDescription'}
local calls={['math.fmod']='remainder',['math.acos']='angle',['math.asin']='angle',['math.atan']='angle',['math.cosh']='hyperbolicCosine',['math.sinh']='hyperbolicSine',['math.frexp']='mantissa',['math.ldexp']='scaledNumber',['math.modf']='integerPart',['string.reverse']='reversedText',['string.rep']='repeatedText',['string.byte']='byteValue',['string.char']='character',['string.pack']='packedBytes',['string.unpack']='unpackedValue',['table.freeze']='frozenTable',['table.isfrozen']='isFrozen',['buffer.create']='byteBuffer',['buffer.fromstring']='byteBuffer',['buffer.tostring']='bufferText',['buffer.len']='byteCount',['utf8.char']='character',['utf8.offset']='byteOffset',['coroutine.status']='threadStatus',['task.wait']='elapsedTime',['Vector3.FromNormalId']='normal',['Region3.new']='region',['Ray.new']='ray',['Axes.new']='axes',['Faces.new']='faces',['PathWaypoint.new']='waypoint'}
function H.infer(rhs)
    local method=rhs:match(':([%a_][%w_]*)%s*%(')
    local call=rhs:match('^([%a_][%w_%.]*)%s*%(')
    return (method and methods[method]) or (call and calls[call])
end
return H

end)()
Modules.FlowHints = (function()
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

end)()
Modules.ScopeMap = (function()
local S={}
local continuation={['=']=true,['(']=true,['[']=true,['{']=true,[',']=true,['return']=true,['+']=true,['-']=true,['*']=true,['/']=true,['//']=true,['%']=true,['^']=true,['..']=true,['and']=true,['or']=true,['not']=true,['==']=true,['~=']=true,['<']=true,['>']=true,['<=']=true,['>=']=true,['.']=true,[':']=true}
function S.build(sig)
    local root={kind='root'}
    local scope=root
    local function push(kind) scope={kind=kind,parent=scope} end
    local function pop(kind)
        if not scope.parent or (kind and scope.kind~=kind) then error('Ambiguous scope') end
        scope=scope.parent
    end
    for i,t in ipairs(sig) do
        t.scope=scope
        if t.kind=='id' then
            local v=t.text
            if v=='repeat' or v=='until' then error('repeat/until: original retained') end
            if v=='if' then
                local prev=sig[i-1]
                if prev and (continuation[prev.text] or (prev.line==t.line and not ({['then']=true,['do']=true,['else']=true,['end']=true,[';']=true})[prev.text])) then error('Possible if expression: original retained') end
            elseif v=='function' then push('function')
            elseif v=='then' then push('branch')
            elseif v=='do' then push('block')
            elseif v=='elseif' then pop('branch')
            elseif v=='else' then pop('branch');push('branch')
            elseif v=='end' then pop() end
        end
    end
    if scope~=root then error('Unbalanced scopes') end
    return root
end
function S.contains(parent,child)
    while child do if child==parent then return true end;child=child.parent end
    return false
end
return S

end)()
Modules.UsageHints = (function()
local U={}
local methods={GetChildren='container',FindFirstChild='container',WaitForChild='container',Connect='signal',Disconnect='connection',Destroy='instance',Fire='event',Play='playable',Stop='playable',Clone='template',GetAttribute='instance',SetAttribute='instance',GetFullName='instance',GetTextSize='textService',GetPlayers='playersService',GetPivot='model',Raycast='worldRoot',GetPropertyChangedSignal='instance'}
local props={Text='textObject',TextSize='textObject',CanvasSize='scrollingFrame',CanvasPosition='scrollingFrame',AbsoluteWindowSize='scrollingFrame',Scale='scaleObject',CFrame='part',Position='positionedObject',Character='player',Health='humanoid',WalkSpeed='humanoid',Magnitude='vector',Unit='vector',Parent='instance'}
function U.collect(sig)
    local scores={}
    local function vote(name,hint,weight)
        if not hint then return end
        local bucket=scores[name] or {};scores[name]=bucket;bucket[hint]=(bucket[hint] or 0)+weight
    end
    for i,t in ipairs(sig) do
        if t.kind=='id' then
            local nextToken=sig[i+1] and sig[i+1].text;local member=sig[i+2] and sig[i+2].text
            if nextToken==':' then vote(t.text,methods[member],3) elseif nextToken=='.' then vote(t.text,props[member],2) elseif nextToken=='[' then vote(t.text,'items',1) end
        end
    end
    local hints={}
    for name,bucket in pairs(scores) do
        local best,score,tie=nil,0,false
        for hint,n in pairs(bucket) do if n>score then best,score,tie=hint,n,false elseif n==score then tie=true end end
        if not tie and score>=3 then hints[name]=best end
    end
    return hints
end
return U

end)()
Modules.ContextHints = (function()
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

end)()
Modules.Renamer = (function()
local Lexer=Modules.Lexer
local Renamer={}
local function inferred(rhs)
    local n=rhs:match(':GetService%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)') or rhs:match(':WaitForChild%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)') or rhs:match(':FindFirstChild%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)')
    if n then return n end
    n=rhs:match('^Instance%.new%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)$')
    if n then return n end
    if rhs:match('^script%.Parent$') then return 'RootGui' end
    if rhs:match('^string%.split%s*%(') then return 'lines' end
    if rhs:match('^#%s*[%a_][%w_]*$') then return 'count' end
    if rhs:match('^%{%s*%}$') then return 'items' end
    n=Modules.ContextHints.infer(rhs) or Modules.FlowHints.infer(rhs); if n then return n end
    n=rhs:match('%.([%a_][%w_]*)$'); if n then return n end
end
local reserved={['and']=true,['break']=true,['do']=true,['else']=true,['elseif']=true,['end']=true,['false']=true,['for']=true,['function']=true,['if']=true,['in']=true,['local']=true,['nil']=true,['not']=true,['or']=true,['repeat']=true,['return']=true,['then']=true,['true']=true,['until']=true,['while']=true,['continue']=true,['type']=true,['export']=true}
function Renamer.run(source)
    local ok,t=pcall(Lexer.scan,source)
    if not ok then return source,{changed=0,reason=tostring(t)} end
    local sig,used,lines={}, {},{}
    for _,x in ipairs(t) do
        if x.kind~='space' and x.kind~='comment' then
            sig[#sig+1]=x; x.index=#sig
            lines[x.line]=lines[x.line] or {}; table.insert(lines[x.line],x)
            if x.kind=='id' then used[x.text]=true end
        end
    end
    local function at(i) return sig[i] and sig[i].text or '' end
    -- Typed source is not transformed by this deliberately conservative pass.
    for i,x in ipairs(sig) do
        if x.text=='::' or ((x.text=='type' or x.text=='export') and x.kind=='id') or (x.text==':' and at(i+2)~='(') then
            return source,{changed=0,reason='Unsupported type or method syntax; original retained'}
        end
    end
    local scoped,scopeError=pcall(Modules.ScopeMap.build,sig)
    if not scoped then return source,{changed=0,reason=tostring(scopeError)} end
    local candidates={}
    local usage=Modules.UsageHints.collect(sig)
    local function isGenerated(name) return name:match('^v%d+$') or name:match('^v_u_%d+$') or name:match('^var%d+$') or name:match('^r%d+$') or name:match('^l_%w+_%d+$') end
    local function add(old,token,name,stop,scope)
        if not isGenerated(old) or not name or not name:match('^[%a_][%w_]*$') then return end
        if candidates[old]~=nil then candidates[old]=false;return end
        candidates[old]={token=token,name=name,stop=stop,scope=scope}
    end
    local sourceLines=string.split(source,'\n')
    for line=1,(sig[#sig] and sig[#sig].line or 0) do
        local a=lines[line]
        if a and a[1].text=='local' and a[3] and a[3].text=='=' then
            local joined=table.clone(a);local depth=0
            for j=4,#joined do local v=joined[j].text;if v=='(' or v=='{' or v=='[' then depth+=1 elseif v==')' or v=='}' or v==']' then depth-=1 end end
            local nextLine=line+1
            while depth>0 and nextLine<=line+40 and nextLine<=(sig[#sig] and sig[#sig].line or 0) do
                for _,tok in ipairs(lines[nextLine] or {}) do
                    joined[#joined+1]=tok;local v=tok.text;if v=='(' or v=='{' or v=='[' then depth+=1 elseif v==')' or v=='}' or v==']' then depth-=1 end
                end
                nextLine+=1
            end
            if depth==0 then a=joined end
        end
        if a and a[1].text=='local' then
            if #a>=4 and a[2].text=='function' and a[3].kind=='id' and a[4].text=='(' then
                local hint=sourceLines[line]:match('%-%-%s*name:%s*([%a_][%w_]*)')
                add(a[3].text,a[3],hint,a[3].index,a[1].scope)
            elseif #a>=4 and a[2].kind=='id' and a[3].text=='=' then
                local balance,valid=0,true
                for k=4,#a do
                    local v=a[k].text
                    if v=='(' or v=='{' or v=='[' then balance+=1 elseif v==')' or v=='}' or v==']' then balance-=1 end
                    if balance<0 or v==';' or v=='function' or v=='if' or v=='then' or v=='do' or v=='end' or v=='local' or (v==',' and balance==0) then valid=false end
                end
                local last=a[#a]
                if last.kind=='symbol' and not ({[')']=true,['}']=true,[']']=true})[last.text] and not last.text:match('^%d$') then valid=false end
                local follow=at(last.index+1)
                if ({['(']=true,['{']=true,['.']=true,[':']=true,['[']=true,['+']=true,['-']=true,['*']=true,['/']=true,['%']=true,['^']=true,['..']=true,['and']=true,['or']=true,['==']=true,['~=']=true,['<']=true,['>']=true,['<=']=true,['>=']=true})[follow] or (sig[last.index+1] and sig[last.index+1].kind=='string') then valid=false end
                if valid and balance==0 then
                    local rhs=source:sub(a[4].a,last.b):gsub("%s+"," ")
                    add(a[2].text,a[2],inferred(rhs) or usage[a[2].text],last.index,a[1].scope)
                end
            end
        end
    end
    -- Mark all possible local/for/function binding headers. Ambiguity rejects that name.
    local headers={}
    for i,x in ipairs(sig) do
        if x.text=='local' or x.text=='for' then
            local j=i+1
            if at(j)=='function' then j+=1 end
            while sig[j] and sig[j].kind=='id' do
                headers[j]=true; j+=1
                if at(j)~=',' then break end
                j+=1
            end
        end
        if x.text=='function' then
            local j=i+1
            while sig[j] and at(j)~='(' do headers[j]=true; j+=1 end
            if sig[j] then
                j+=1; local d=1
                while sig[j] and d>0 do
                    if at(j)=='(' then d+=1 elseif at(j)==')' then d-=1 end
                    headers[j]=true; j+=1
                end
            end
        end
    end
    local replacements,report={},{}
    -- Build an identifier index once instead of rescanning all tokens for every candidate.
    local occurrences={};local curly=0
    for i,x in ipairs(sig) do
        if x.text=='{' then curly+=1 elseif x.text=='}' then curly-=1 end
        if x.kind=='id' and candidates[x.text] then
            local refs=occurrences[x.text] or {};occurrences[x.text]=refs
            refs[#refs+1]={token=x,index=i,curly=curly}
        end
    end
    local names={}; for old,c in pairs(candidates) do if c then names[#names+1]=old end end; table.sort(names)
    for _,old in ipairs(names) do
        local c=candidates[old]; local refs={}; local safe=true
        for _,entry in ipairs(occurrences[old] or {}) do
            local i,x=entry.index,entry.token
            if x==c.token then refs[#refs+1]=x
            elseif at(i-1)=='.' or at(i-1)==':' then -- Member name, not a binding.
            elseif i<=c.stop or headers[i] or not Modules.ScopeMap.contains(c.scope,x.scope) or (entry.curly>0 and at(i+1)=='=') then safe=false; break
            else refs[#refs+1]=x end
        end
        if safe and not reserved[c.name] then
            local n=c.name; local k=2
            while used[n] or reserved[n] do n=c.name..k; k+=1 end
            used[n]=true
            for _,x in ipairs(refs) do replacements[x.a]=n end
            report[#report+1]=old..' -> '..n
        end
    end
    local out={}; for _,x in ipairs(t) do out[#out+1]=replacements[x.a] or x.text end
    return table.concat(out),{changed=#report,renames=report,reason='Scope-aware conservative pass; names are inferred'}
end
return Renamer

end)()
Modules.Opcodes = (function()
-- Derived from official Luau Bytecode.h and BytecodeUtils.h (MIT).
return {
 [0]={name="NOP",size=1,jump=false,fast=false,fall=true},
 [1]={name="BREAK",size=1,jump=false,fast=false,fall=true},
 [2]={name="LOADNIL",size=1,jump=false,fast=false,fall=true},
 [3]={name="LOADB",size=1,jump=false,fast=false,fall=true},
 [4]={name="LOADN",size=1,jump=false,fast=false,fall=true},
 [5]={name="LOADK",size=1,jump=false,fast=false,fall=true},
 [6]={name="MOVE",size=1,jump=false,fast=false,fall=true},
 [7]={name="GETGLOBAL",size=2,jump=false,fast=false,fall=true},
 [8]={name="SETGLOBAL",size=2,jump=false,fast=false,fall=true},
 [9]={name="GETUPVAL",size=1,jump=false,fast=false,fall=true},
 [10]={name="SETUPVAL",size=1,jump=false,fast=false,fall=true},
 [11]={name="CLOSEUPVALS",size=1,jump=false,fast=false,fall=true},
 [12]={name="GETIMPORT",size=2,jump=false,fast=false,fall=true},
 [13]={name="GETTABLE",size=1,jump=false,fast=false,fall=true},
 [14]={name="SETTABLE",size=1,jump=false,fast=false,fall=true},
 [15]={name="GETTABLEKS",size=2,jump=false,fast=false,fall=true},
 [16]={name="SETTABLEKS",size=2,jump=false,fast=false,fall=true},
 [17]={name="GETTABLEN",size=1,jump=false,fast=false,fall=true},
 [18]={name="SETTABLEN",size=1,jump=false,fast=false,fall=true},
 [19]={name="NEWCLOSURE",size=1,jump=false,fast=false,fall=true},
 [20]={name="NAMECALL",size=2,jump=false,fast=false,fall=true},
 [21]={name="CALL",size=1,jump=false,fast=false,fall=true},
 [22]={name="RETURN",size=1,jump=false,fast=false,fall=false},
 [23]={name="JUMP",size=1,jump=true,fast=false,fall=false},
 [24]={name="JUMPBACK",size=1,jump=true,fast=false,fall=false},
 [25]={name="JUMPIF",size=1,jump=true,fast=false,fall=true},
 [26]={name="JUMPIFNOT",size=1,jump=true,fast=false,fall=true},
 [27]={name="JUMPIFEQ",size=2,jump=true,fast=false,fall=true},
 [28]={name="JUMPIFLE",size=2,jump=true,fast=false,fall=true},
 [29]={name="JUMPIFLT",size=2,jump=true,fast=false,fall=true},
 [30]={name="JUMPIFNOTEQ",size=2,jump=true,fast=false,fall=true},
 [31]={name="JUMPIFNOTLE",size=2,jump=true,fast=false,fall=true},
 [32]={name="JUMPIFNOTLT",size=2,jump=true,fast=false,fall=true},
 [33]={name="ADD",size=1,jump=false,fast=false,fall=true},
 [34]={name="SUB",size=1,jump=false,fast=false,fall=true},
 [35]={name="MUL",size=1,jump=false,fast=false,fall=true},
 [36]={name="DIV",size=1,jump=false,fast=false,fall=true},
 [37]={name="MOD",size=1,jump=false,fast=false,fall=true},
 [38]={name="POW",size=1,jump=false,fast=false,fall=true},
 [39]={name="ADDK",size=1,jump=false,fast=false,fall=true},
 [40]={name="SUBK",size=1,jump=false,fast=false,fall=true},
 [41]={name="MULK",size=1,jump=false,fast=false,fall=true},
 [42]={name="DIVK",size=1,jump=false,fast=false,fall=true},
 [43]={name="MODK",size=1,jump=false,fast=false,fall=true},
 [44]={name="POWK",size=1,jump=false,fast=false,fall=true},
 [45]={name="AND",size=1,jump=false,fast=false,fall=true},
 [46]={name="OR",size=1,jump=false,fast=false,fall=true},
 [47]={name="ANDK",size=1,jump=false,fast=false,fall=true},
 [48]={name="ORK",size=1,jump=false,fast=false,fall=true},
 [49]={name="CONCAT",size=1,jump=false,fast=false,fall=true},
 [50]={name="NOT",size=1,jump=false,fast=false,fall=true},
 [51]={name="MINUS",size=1,jump=false,fast=false,fall=true},
 [52]={name="LENGTH",size=1,jump=false,fast=false,fall=true},
 [53]={name="NEWTABLE",size=2,jump=false,fast=false,fall=true},
 [54]={name="DUPTABLE",size=1,jump=false,fast=false,fall=true},
 [55]={name="SETLIST",size=2,jump=false,fast=false,fall=true},
 [56]={name="FORNPREP",size=1,jump=true,fast=false,fall=true},
 [57]={name="FORNLOOP",size=1,jump=true,fast=false,fall=true},
 [58]={name="FORGLOOP",size=2,jump=true,fast=false,fall=true},
 [59]={name="FORGPREP_INEXT",size=1,jump=true,fast=false,fall=false},
 [60]={name="FASTCALL3",size=2,jump=false,fast=true,fall=true},
 [61]={name="FORGPREP_NEXT",size=1,jump=true,fast=false,fall=false},
 [62]={name="NATIVECALL",size=1,jump=false,fast=false,fall=true},
 [63]={name="GETVARARGS",size=1,jump=false,fast=false,fall=true},
 [64]={name="DUPCLOSURE",size=1,jump=false,fast=false,fall=true},
 [65]={name="PREPVARARGS",size=1,jump=false,fast=false,fall=true},
 [66]={name="LOADKX",size=2,jump=false,fast=false,fall=true},
 [67]={name="JUMPX",size=1,jump=false,fast=false,fall=false},
 [68]={name="FASTCALL",size=1,jump=false,fast=true,fall=true},
 [69]={name="COVERAGE",size=1,jump=false,fast=false,fall=true},
 [70]={name="CAPTURE",size=1,jump=false,fast=false,fall=true},
 [71]={name="SUBRK",size=1,jump=false,fast=false,fall=true},
 [72]={name="DIVRK",size=1,jump=false,fast=false,fall=true},
 [73]={name="FASTCALL1",size=1,jump=false,fast=true,fall=true},
 [74]={name="FASTCALL2",size=2,jump=false,fast=true,fall=true},
 [75]={name="FASTCALL2K",size=2,jump=false,fast=true,fall=true},
 [76]={name="FORGPREP",size=1,jump=true,fast=false,fall=false},
 [77]={name="JUMPXEQKNIL",size=2,jump=true,fast=false,fall=true},
 [78]={name="JUMPXEQKB",size=2,jump=true,fast=false,fall=true},
 [79]={name="JUMPXEQKN",size=2,jump=true,fast=false,fall=true},
 [80]={name="JUMPXEQKS",size=2,jump=true,fast=false,fall=true},
 [81]={name="IDIV",size=1,jump=false,fast=false,fall=true},
 [82]={name="IDIVK",size=1,jump=false,fast=false,fall=true},
 [83]={name="GETUDATAKS",size=2,jump=false,fast=false,fall=true},
 [84]={name="SETUDATAKS",size=2,jump=false,fast=false,fall=true},
 [85]={name="NAMECALLUDATA",size=2,jump=false,fast=false,fall=true},
 [86]={name="NEWCLASSMEMBER",size=2,jump=false,fast=false,fall=true},
 [87]={name="CALLFB",size=2,jump=false,fast=false,fall=true},
 [88]={name="CMPPROTO",size=2,jump=true,fast=false,fall=true},
 [89]={name="FASTPCALL",size=1,jump=false,fast=true,fall=true},
 [90]={name="NEWCLASS",size=2,jump=false,fast=false,fall=true},
 [91]={name="CONSTRUCT",size=2,jump=false,fast=false,fall=true},
 [92]={name="FINCONSTRUCT",size=1,jump=false,fast=true,fall=true},
 [93]={name="GETPRIVATEFIELD",size=2,jump=false,fast=false,fall=true},
 [94]={name="SETPRIVATEFIELD",size=2,jump=false,fast=false,fall=true}
}

end)()
Modules.ControlFlow = (function()
local F={}
function F.analyze(words)
    local ops=Modules.Opcodes;local rows,byPc={},{};local pc=1
    while pc<=#words do
        local w=words[pc];local o=assert(ops[bit32.band(w,255)],'Unknown opcode')
        assert(pc+o.size-1<=#words,'Missing AUX')
        local a,b,c=bit32.extract(w,8,8),bit32.extract(w,16,8),bit32.extract(w,24,8)
        local d=bit32.extract(w,16,16);if d>=32768 then d-=65536 end
        local target
        if o.jump then target=pc+d+1 elseif o.fast then target=pc+c+2 elseif o.name=='LOADB' and c~=0 then target=pc+c+1 elseif o.name=='JUMPX' then local e=bit32.extract(w,8,24);if e>=8388608 then e-=16777216 end;target=pc+e+1 end
        local r={pc=pc,name=o.name,a=a,b=b,c=c,d=d,target=target,nextPc=pc+o.size,fall=o.fall and not(o.name=='LOADB' and c~=0),aux=o.size==2 and words[pc+1] or nil}
        rows[#rows+1]=r;byPc[pc]=r;pc+=o.size
    end
    local leaders={[1]=true};local branches=0
    for _,r in ipairs(rows) do
        if r.target then assert(byPc[r.target],'Invalid jump target');leaders[r.target]=true;branches+=1 end
        if (r.target or not r.fall) and byPc[r.nextPc] then leaders[r.nextPc]=true end
    end
    local blocks=0;local lines={};local backwardEdges,returns,conditionalEdges=0,0,0
    for _,r in ipairs(rows) do
        if r.target and r.target<=r.pc then backwardEdges+=1 end
        if r.target and r.fall then conditionalEdges+=1 end
        if r.name=='RETURN' then returns+=1 end
        if leaders[r.pc] then blocks+=1;lines[#lines+1]='-- Block '..blocks end
        lines[#lines+1]=string.format('%04d %-18s A=%d B=%d C=%d D=%d',r.pc,r.name,r.a,r.b,r.c,r.d)..(r.aux and string.format(' AUX=%08x',r.aux) or '')..(r.target and (' -> '..r.target) or '')
    end
    local visited,stack={},{};if byPc[1] then stack[1]=1 end
    while #stack>0 do local pc0=table.remove(stack);if not visited[pc0] then visited[pc0]=true;local r=byPc[pc0];if r.target and not visited[r.target] then stack[#stack+1]=r.target end;if r.fall and byPc[r.nextPc] and not visited[r.nextPc] then stack[#stack+1]=r.nextPc end end end
    local reachable,unreachable=0,0;for _,r in ipairs(rows) do if visited[r.pc] then reachable+=1 else unreachable+=1 end end
    return table.concat(lines,'\n'),{blocks=blocks,branches=branches,operations=#rows,backwardEdges=backwardEdges,conditionalEdges=conditionalEdges,returns=returns,reachable=reachable,unreachable=unreachable}
end
return F

end)()
Modules.Bytecode = (function()
-- Standalone reader for explicitly provided, unencrypted official Luau bytecode.
-- Supported subset: one prototype, straight-line register operations, primitive constants.
local Bytecode={}
function Bytecode.decode(data,mode)
    assert(type(data)=='string' and #data<=262144,'Bytecode size limit')
    local p=1
    local function take(n) assert(n>=0 and p+n-1<=#data,'Truncated bytecode'); local x=data:sub(p,p+n-1);p+=n;return x end
    local function u8() return string.byte(take(1)) end
    local function var()
        local n=0; for k=0,4 do local b=u8(); n+=(b%128)*2^(k*7); if b<128 then assert(n<=4294967295,'Varint overflow'); return n end end; error('Bad varint')
    end
    local function u32() return (string.unpack('<I4',take(4))) end
    local version=u8(); assert(version==6 or version==14,'Unsupported version '..version)
    local tv=u8(); assert(tv>=1 and tv<=3,'Unsupported type version')
    local strings={}; local ns=var(); assert(ns<=10000,'String limit'); for i=1,ns do strings[i]=take(var()) end
    if tv==3 then for i=1,256 do local tag=u8(); if tag==0 then break end; var(); assert(i<256,'Remapping limit') end end
    assert(var()==1,'Only single-prototype chunks supported')
    local protoEnd=nil; if version>=12 then local size=var(); protoEnd=p+size; assert(protoEnd<=#data,'Bad prototype size') end
    local stack,params,ups,va=u8(),u8(),u8(),u8(); assert(params==0 and ups==0,'Parameters/upvalues unsupported'); u8(); take(var())
    local count=var(); assert(count>0 and count<=20000,'Instruction limit')
    local ins={}; for i=1,count do ins[i]=u32() end
    local constants={}; local nk=var(); assert(nk<=10000,'Constant limit')
    for i=1,nk do
        local tag=u8()
        if tag==0 then constants[i]='nil'
        elseif tag==1 then local b=u8(); assert(b<=1,'Bad boolean'); constants[i]=b==1 and 'true' or 'false'
        elseif tag==2 then local n=string.unpack('<d',take(8)); assert(n==n and math.abs(n)<math.huge,'Nonfinite constant'); constants[i]=string.format('%.17g',n); if n==0 and 1/n<0 then constants[i]='-0.0' end
        elseif tag==3 then constants[i]=string.format('%q',assert(strings[var()],'Bad string index'))
        else error('Unsupported constant tag '..tag) end
    end
    assert(var()==0,'Nested prototypes unsupported'); var(); var()
    if u8()~=0 then local gap=u8(); assert(gap<=31,'Bad line gap'); take(count+4*(math.floor((count-1)/2^gap)+1)) end
    if u8()~=0 then local n=var(); assert(n<=10000,'Debug limit'); for _=1,n do var();var();var();u8() end; n=var();assert(n<=10000,'Debug limit');for _=1,n do var() end end
    if protoEnd then assert(p<=protoEnd,'Prototype overflow');take(protoEnd-p) end
    assert(var()==0 and p==#data+1,'Invalid main/trailing bytes')
    if mode=='inspect' then return Modules.ControlFlow.analyze(ins) end
    local out,regs={},{}
    local function read(r) assert(r<stack and regs[r],'Unknown register '..r); return 'r'..r end
    local function write(r,v) assert(r<stack,'Register outside stack'); out[#out+1]=(regs[r] and '' or 'local ')..'r'..r..' = '..v; regs[r]=true end
    local function k(i) return assert(constants[i+1],'Bad constant index') end
    local ops={[33]='+',[34]='-',[35]='*',[36]='/',[37]='%',[38]='^',[81]='//'}
    local kop={[39]='+',[40]='-',[41]='*',[42]='/',[43]='%',[44]='^',[82]='//'}
    local pc=1; local ended=false
    while pc<=#ins do
        local w=ins[pc]; local op=bit32.band(w,255); local a=bit32.extract(w,8,8); local b=bit32.extract(w,16,8); local c=bit32.extract(w,24,8); local d=bit32.extract(w,16,16)
        if op==0 or op==65 then -- NOP/PREPVARARGS
        elseif op==2 then write(a,'nil')
        elseif op==3 then assert(c==0 and b<=1,'Branching LOADB unsupported');write(a,b==1 and 'true' or 'false')
        elseif op==4 then write(a,tostring(d>=32768 and d-65536 or d))
        elseif op==5 then write(a,k(d))
        elseif op==6 then write(a,read(b))
        elseif ops[op] then write(a,read(b)..' '..ops[op]..' '..read(c))
        elseif kop[op] then write(a,read(b)..' '..kop[op]..' ('..k(c)..')')
        elseif op==13 then write(a,read(b)..'['..read(c)..']')
        elseif op==14 then out[#out+1]=read(b)..'['..read(c)..'] = '..read(a)
        elseif op==15 or op==16 then
            pc+=1;local key=k(assert(ins[pc],'Missing AUX'));assert(key:sub(1,1)=='"','Expected string key')
            if op==15 then write(a,read(b)..'['..key..']') else out[#out+1]=read(b)..'['..key..'] = '..read(a) end
        elseif op==17 then write(a,read(b)..'['..(c+1)..']')
        elseif op==18 then out[#out+1]=read(b)..'['..(c+1)..'] = '..read(a)
        elseif op==53 then pc+=1;assert(ins[pc],'Missing AUX');write(a,'{}')
        elseif op==55 then
            pc+=1;local start=assert(ins[pc],'Missing AUX');assert(c>0,'Variable SETLIST unsupported')
            for j=0,c-2 do out[#out+1]=read(a)..'['..(start+j)..'] = '..read(b+j) end
        elseif op==45 or op==46 then write(a,read(b)..(op==45 and ' and ' or ' or ')..read(c))
        elseif op==47 or op==48 then write(a,read(b)..(op==47 and ' and ' or ' or ')..'('..k(c)..')')
        elseif op==49 then local vals={};assert(c>=b,'Invalid concat');for j=b,c do vals[#vals+1]=read(j) end;write(a,table.concat(vals,' .. '))
        elseif op==50 or op==51 or op==52 then write(a,({[50]='not ',[51]='-',[52]='#'})[op]..read(b))
        elseif op==66 then pc+=1; write(a,k(assert(ins[pc],'Missing AUX')))
        elseif op==22 then
            assert(b>=1,'Variable return unsupported');local ret={};for i=0,b-2 do ret[#ret+1]=read(a+i) end
            out[#out+1]='return'..(#ret>0 and ' '..table.concat(ret,', ') or '');assert(pc==#ins,'Instructions after return unsupported'); ended=true
        else error('Unsupported opcode '..op..' at word '..pc) end
        pc+=1
    end
    assert(ended,'Missing return');return table.concat(out,'\n'),{version=version,instructions=count,constants=nk}
end
function Bytecode.hex(text,mode)
    local h=text:gsub('%s','');assert(#h<=524288 and #h%2==0 and not h:find('[^%da-fA-F]'),'Invalid hex')
    local data=h:gsub('..',function(s) return string.char(tonumber(s,16)) end)
    return Bytecode.decode(data,mode)
end
return Bytecode

end)()
Modules.SyntaxGuard = (function()
local Guard={}
function Guard.check(source)
    if type(loadstring)~='function' then return nil,'Compiler unavailable' end
    -- Compile only: never invoke the returned function.
    local ok,fn,err=pcall(loadstring,source)
    if not ok then return false,tostring(fn) end
    return type(fn)=='function',err
end
return Guard

end)()
Modules.Pipeline = (function()
local P={}
local C=Modules.Config
function P.clear() end
function P.open(record,player)
    local source,reason=Modules.SourceProvider.open(record,player==true)
    if not source then return nil,reason end
    if type(source)~='string' then return nil,'Source unavailable' end
    if #source>C.MaxSource then return nil,'Source exceeds mobile limit; not truncated.' end
    return source,reason or 'Source ready'
end
function P.rename(source)
    if #source>C.MaxSource then return source,{changed=0,reason='Mobile limit'} end
    local ok,result,report=pcall(Modules.Renamer.run,source)
    if not ok then return source,{changed=0,reason='Original retained: '..tostring(result)} end
    if result==source then return source,report end
    local original=Modules.SyntaxGuard.check(source)
    local valid,err=Modules.SyntaxGuard.check(result)
    if original==false or valid==false then
        return source,{changed=0,reason='Syntax check rejected transformation: '..tostring(err or 'compiler unavailable or invalid original')}
    end
    if valid==true and original==true then report.reason='Syntax checked; semantic equivalence not proven';report.verified=true else report.reason='Unverified preview: compiler unavailable; original retained separately';report.verified=false end
    return result,report
end
return P

end)()
Modules.Highlighter = (function()
local H={}
local keywords={}
for k in ('and break do else elseif end false for function if in local nil not or repeat return then true until while continue type export'):gmatch('%S+') do keywords[k]=true end
local builtin={}
for k in ('game workspace script Enum Instance Vector2 Vector3 CFrame Color3 UDim UDim2 math string table task os pairs ipairs print warn error assert require typeof type pcall xpcall tonumber tostring'):gmatch('%S+') do builtin[k]=true end
local colors={comment='#8B8B8B',string='#ADF195',keyword='#F86D7C',number='#FFC600',builtin='#84D6F7',member='#61A1F1'}
function H.escape(s) return (s:gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;')) end
function H.lines(source)
    local ok,t=pcall(Modules.Lexer.scan,source)
    local lines,rawLengths={},{}
    local pieces,n={},0
    local function flush() lines[#lines+1]=table.concat(pieces);rawLengths[#rawLengths+1]=n;pieces={};n=0 end
    local function append(text,color)
        local start=1
        while true do
            local stop=text:find('\n',start,true)
            local part=stop and text:sub(start,stop-1) or text:sub(start)
            part=part:gsub('\t','    '):gsub('\r','')
            local room=math.max(0,1000-n)
            local visible=part:sub(1,room)
            if #visible>0 then
                local escaped=H.escape(visible)
                pieces[#pieces+1]=color and ('<font color="'..color..'">'..escaped..'</font>') or escaped
            end
            if n<=1000 and n+#part>1000 then pieces[#pieces+1]=' …' end
            n+=#part
            if not stop then break end
            flush();start=stop+1
        end
    end
    if ok then
        local prev=''
        for _,x in ipairs(t) do
            local c=colors[x.kind]
            if x.kind=='id' then c=keywords[x.text] and colors.keyword or builtin[x.text] and colors.builtin or (prev=='.' or prev==':') and colors.member or nil end
            if x.kind=='symbol' and x.text:match('^%d') then c=colors.number end
            append(x.text,c)
            if x.kind~='space' and x.kind~='comment' then prev=x.text end
        end
    else append(source) end
    flush()
    return lines,rawLengths,ok
end
return H

end)()
Modules.Diff = (function()
local D={}
function D.summary(a,b)
    local x,y=string.split(a,'\n'),string.split(b,'\n');local out={};local count=0
    for i=1,math.max(#x,#y) do
        if x[i]~=y[i] then count+=1;if #out<400 then out[#out+1]='@@ line '..i; if x[i] then out[#out+1]='- '..x[i] end;if y[i] then out[#out+1]='+ '..y[i] end end end
    end
    if #out==0 then return 'No changes' end
    table.insert(out,1,tostring(count)..' changed line positions (not a full diff)')
    return table.concat(out,'\n')
end
return D

end)()
Modules.Theme = (function()
return function()
    local rgb=Color3.fromRGB
    return {bg=rgb(42,42,42),panel=rgb(42,42,42),surface=rgb(52,52,52),text=rgb(232,232,232),muted=rgb(158,158,158),accent=rgb(0,102,204),blue=rgb(132,214,247),purple=rgb(191,158,255),outline=rgb(28,28,28),hover=rgb(68,68,68)}
end

end)()
Modules.IconAtlas = (function()
-- Class coordinates from Dex++ (MIT, see docs/DEXPLUS-LICENSE.txt). Not an official distribution.
return {image="rbxassetid://135148380892747",cell=32,columns=18,indices={
Accessory=1,
Actor=2,
AdGui=3,
AdPortal=4,
AirController=5,
AlignOrientation=6,
AlignPosition=7,
AngularVelocity=8,
Animation=9,
AnimationConstraint=10,
AnimationController=11,
AnimationFromVideoCreatorService=12,
Animator=13,
ArcHandles=14,
Atmosphere=15,
Attachment=16,
AudioAnalyzer=17,
AudioChannelMixer=18,
AudioChannelSplitter=19,
AudioChorus=20,
AudioCompressor=21,
AudioDeviceInput=22,
AudioDeviceOutput=23,
AudioDistortion=24,
AudioEcho=25,
AudioEmitter=26,
AudioEqualizer=27,
AudioFader=28,
AudioFilter=29,
AudioFlanger=30,
AudioGate=31,
AudioLimiter=32,
AudioListener=33,
AudioPitchShifter=34,
AudioPlayer=35,
AudioRecorder=36,
AudioReverb=37,
AudioTextToSpeech=38,
AuroraScript=39,
AvatarEditorService=40,
AvatarSettings=41,
Backpack=42,
BallSocketConstraint=43,
BasePlate=44,
Beam=45,
BillboardGui=46,
BindableEvent=47,
BindableFunction=48,
BlockMesh=49,
BloomEffect=50,
BlurEffect=51,
BodyAngularVelocity=52,
BodyColors=53,
BodyForce=54,
BodyGyro=55,
BodyPosition=56,
BodyThrust=57,
BodyVelocity=58,
Bone=59,
BoolValue=60,
BoxHandleAdornment=61,
Breakpoint=62,
BrickColorValue=63,
BubbleChatConfiguration=64,
Buggaroo=65,
Camera=66,
CanvasGroup=67,
CFrameValue=68,
ChannelTabsConfiguration=69,
CharacterControllerManager=70,
CharacterMesh=71,
Chat=72,
ChatInputBarConfiguration=73,
ChatWindowConfiguration=74,
ChorusSoundEffect=75,
Class=76,
Cleanup=77,
ClickDetector=78,
ClientReplicator=79,
ClimbController=80,
Clouds=81,
Color=82,
ColorCorrectionEffect=83,
CompressorSoundEffect=84,
ConeHandleAdornment=85,
Configuration=86,
Constant=87,
Constructor=88,
Controller=89,
CoreGui=90,
CornerWedgePart=91,
CylinderHandleAdornment=92,
CylindricalConstraint=93,
Decal=94,
DepthOfFieldEffect=95,
Dialog=96,
DialogChoice=97,
DistortionSoundEffect=98,
DragDetector=99,
EchoSoundEffect=100,
EditableImage=101,
EditableMesh=102,
Enum=103,
EnumMember=104,
EqualizerSoundEffect=105,
Event=106,
Explosion=107,
FaceControls=108,
Field=109,
File=110,
Fire=111,
FlangeSoundEffect=112,
Folder=113,
ForceField=114,
Frame=115,
Function=116,
GameSettings=117,
GroundController=118,
Handles=119,
HapticEffect=120,
HapticService=121,
HeightmapImporterService=122,
Highlight=123,
HingeConstraint=124,
Humanoid=125,
HumanoidDescription=126,
IKControl=127,
ImageButton=128,
ImageHandleAdornment=129,
ImageLabel=130,
InputAction=131,
InputBinding=132,
InputContext=133,
Interface=134,
IntersectOperation=135,
Keyword=136,
Lighting=137,
LinearVelocity=138,
LineForce=139,
LineHandleAdornment=140,
LocalFile=141,
LocalizationService=142,
LocalizationTable=143,
LocalScript=144,
MaterialService=145,
MaterialVariant=146,
MemoryStoreService=147,
MeshPart=148,
Meshparts=149,
MessagingService=150,
Method=151,
Model=152,
Modelgroups=153,
Module=154,
ModuleScript=155,
Motor6D=156,
NegateOperation=157,
NetworkClient=158,
NoCollisionConstraint=159,
Operator=160,
PackageLink=161,
Pants=162,
Part=163,
ParticleEmitter=164,
Path2D=165,
PathfindingLink=166,
PathfindingModifier=167,
PathfindingService=168,
PitchShiftSoundEffect=169,
Place=170,
Placeholder=171,
Plane=172,
PlaneConstraint=173,
Player=174,
Players=175,
PluginGuiService=176,
PointLight=177,
PrismaticConstraint=178,
Property=179,
ProximityPrompt=180,
PublishService=181,
Reference=182,
RemoteEvent=183,
RemoteFunction=184,
RenderingTest=185,
ReplicatedFirst=186,
ReplicatedScriptService=187,
ReplicatedStorage=188,
ReverbSoundEffect=189,
RigidConstraint=190,
RobloxPluginGuiService=191,
RocketPropulsion=192,
RodConstraint=193,
RopeConstraint=194,
Rotate=195,
ScreenGui=196,
Script=197,
ScrollingFrame=198,
Seat=199,
Selected_Workspace=200,
SelectionBox=201,
SelectionSphere=202,
ServerScriptService=203,
ServerStorage=204,
Service=205,
Shirt=206,
ShirtGraphic=207,
SkinnedMeshPart=208,
Sky=209,
Smoke=210,
Snap=211,
Snippet=212,
SocialService=213,
Sound=214,
SoundEffect=215,
SoundGroup=216,
SoundService=217,
Sparkles=218,
SpawnLocation=219,
SpecialMesh=220,
SphereHandleAdornment=221,
SpotLight=222,
SpringConstraint=223,
StandalonePluginScripts=224,
StarterCharacterScripts=225,
StarterGui=226,
StarterPack=227,
StarterPlayer=228,
StarterPlayerScripts=229,
Struct=230,
StyleDerive=231,
StyleLink=232,
StyleRule=233,
StyleSheet=234,
SunRaysEffect=235,
SurfaceAppearance=236,
SurfaceGui=237,
SurfaceLight=238,
SurfaceSelection=239,
SwimController=240,
TaskScheduler=241,
Team=242,
Teams=243,
Terrain=244,
TerrainDetail=245,
TestService=246,
TextBox=247,
TextBoxService=248,
TextButton=249,
TextChannel=250,
TextChatCommand=251,
TextChatService=252,
TextLabel=253,
TextString=254,
Texture=255,
Tool=256,
Torque=257,
TorsionSpringConstraint=258,
Trail=259,
TremoloSoundEffect=260,
TrussPart=261,
TypeParameter=262,
UGCValidationService=263,
UIAspectRatioConstraint=264,
UICorner=265,
UIDragDetector=266,
UIFlexItem=267,
UIGradient=268,
UIGridLayout=269,
UIListLayout=270,
UIPadding=271,
UIPageLayout=272,
UIScale=273,
UISizeConstraint=274,
UIStroke=275,
UITableLayout=276,
UITextSizeConstraint=277,
UnionOperation=278,
Unit=279,
UniversalConstraint=280,
UnreliableRemoteEvent=281,
UpdateAvailable=282,
UserService=283,
Value=284,
Variable=285,
VectorForce=286,
VehicleSeat=287,
VideoDisplay=288,
VideoFrame=289,
VideoPlayer=290,
ViewportFrame=291,
VirtualUser=292,
VoiceChannel=293,
Voicechat=294,
VoiceChatService=295,
VRService=296,
WedgePart=297,
Weld=298,
WeldConstraint=299,
Wire=300,
WireframeHandleAdornment=301,
Workspace=302,
WorldModel=303,
WrapDeformer=304,
WrapLayer=305,
WrapTarget=306,
Color3Value=284,
IntValue=284,
NumberValue=284,
ObjectValue=284,
RayValue=284,
StringValue=284,
Vector3Value=284,
}}
end)()
Modules.Icons = (function()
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

end)()
Modules.Widgets = (function()
local W={}
function W.new(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent;return o
end
function W.frame(parent,size,pos,color)
    return W.new('Frame',parent,{Size=size,Position=pos,BackgroundColor3=color,BorderSizePixel=0,ClipsDescendants=true})
end
function W.label(parent,text,size,pos,C)
    return W.new('TextLabel',parent,{Text=text,Size=size,Position=pos,BackgroundTransparency=1,TextColor3=C.text,Font=Enum.Font.SourceSans,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
function W.button(parent,text,size,pos,C,fn)
    local b=W.new('TextButton',parent,{Text=text,Size=size,Position=pos,BackgroundColor3=C.surface,TextColor3=C.text,Font=Enum.Font.SourceSans,TextSize=16,BorderSizePixel=0})
    if fn then b.Activated:Connect(fn) end;return b
end
function W.input(parent,size,pos,C,placeholder)
    return W.new('TextBox',parent,{Size=size,Position=pos,Text='',PlaceholderText=placeholder,ClearTextOnFocus=false,BackgroundColor3=C.bg,TextColor3=C.text,PlaceholderColor3=C.muted,TextSize=16,Font=Enum.Font.SourceSans,BorderSizePixel=0})
end
function W.scroll(parent,size,pos,C)
    return W.new('ScrollingFrame',parent,{Size=size,Position=pos,BackgroundColor3=C.bg,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=5,ScrollingDirection=Enum.ScrollingDirection.XY})
end
function W.clear(parent) for _,o in ipairs(parent:GetChildren()) do o:Destroy() end end
return W

end)()
Modules.VirtualList = (function()
local V={}
function V.window(count,offset,height,rowHeight)
    local first=math.max(1,math.min(count,math.floor(math.max(0,offset)/rowHeight)+1-2))
    local last=math.min(count,math.ceil((offset+height)/rowHeight)+2)
    return first,last
end
function V.attach(scroll,rowHeight,make,bind)
    local items,pool={},{};local width=0;local api={};local queued=false
    local function draw()
        if not scroll.Parent then return end
        local first,last=V.window(#items,scroll.CanvasPosition.Y,scroll.AbsoluteWindowSize.Y,rowHeight)
        local count=math.max(0,last-first+1)
        for j=1,count do
            if not pool[j] then pool[j]=make(scroll) end
            local row=pool[j];row.frame.Visible=true;row.frame.Size=width>0 and UDim2.fromOffset(width,rowHeight) or UDim2.new(1,-5,0,rowHeight);row.frame.Position=UDim2.fromOffset(0,(first+j-2)*rowHeight);bind(row,items[first+j-1],first+j-1)
        end
        for j=count+1,#pool do pool[j].frame.Visible=false end
    end
    local function schedule() if queued then return end;queued=true;task.defer(function() queued=false;draw() end) end
    scroll:GetPropertyChangedSignal('CanvasPosition'):Connect(schedule);scroll:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(schedule)
    function api.set(new,reset,newWidth) items=new;width=newWidth or 0;scroll.CanvasSize=UDim2.fromOffset(width,#items*rowHeight);if reset then scroll.CanvasPosition=Vector2.zero end;draw() end
    function api.refresh() draw() end
    function api.jump(line) scroll.CanvasPosition=Vector2.new(scroll.CanvasPosition.X,math.max(0,(line-1)*rowHeight));draw() end
    return api
end
return V

end)()
Modules.Documents = (function()
local D={}
function D.new(limit) return {items={},active=nil,limit=limit or 8,nextId=0} end
function D.open(state,key,name,source)
    for _,doc in ipairs(state.items) do if doc.key==key then state.active=doc;return doc end end
    if #state.items>=state.limit then return nil,'Close a tab before opening another' end
    state.nextId+=1
    local doc={id=state.nextId,key=key,name=name,original=source or '',result='',report='',mode='Source',page=1}
    state.items[#state.items+1]=doc;state.active=doc;return doc
end
function D.select(state,id)
    for _,doc in ipairs(state.items) do if doc.id==id then state.active=doc;return doc end end
end
function D.close(state,id)
    for i,doc in ipairs(state.items) do
        if doc.id==id then
            table.remove(state.items,i)
            if state.active==doc then state.active=state.items[math.min(i,#state.items)] end
            return true
        end
    end
    return false
end
function D.update(doc,source,limit)
    if #source>limit then return false,'Source exceeds limit' end
    doc.original=source;doc.result='';doc.report='';doc.page=1;return true
end
return D

end)()
Modules.SearchText = (function()
local S={}
function S.find(source,query,after)
    if query=='' then return nil end
    local a,b=source:lower():find(query:lower(),math.max(1,after or 1),true)
    if not a then a,b=source:lower():find(query:lower(),1,true) end
    if not a then return nil end
    local _,lines=source:sub(1,a-1):gsub('\n','')
    return a,b,lines+1
end
return S

end)()
Modules.Outline = (function()
local O={}
function O.scan(source)
    local ok,tokens=pcall(Modules.Lexer.scan,source);if not ok then return {} end
    local t={};for _,x in ipairs(tokens) do if x.kind~='space' and x.kind~='comment' then t[#t+1]=x end end
    local out={}
    for i,x in ipairs(t) do
        if x.kind=='id' and x.text=='function' then
            local names={};local j=i+1
            while t[j] and (t[j].kind=='id' or t[j].text=='.' or t[j].text==':') and #names<20 do names[#names+1]=t[j].text;j+=1 end
            if #names==0 and t[i-1] and t[i-1].text=='=' and t[i-2] and t[i-2].kind=='id' then names[1]=t[i-2].text end
            out[#out+1]={name=#names>0 and table.concat(names) or '(anonymous)',line=x.line};if #out>=500 then break end
        end
    end
    return out
end
O.list=O.scan
return O

end)()
Modules.Host = (function()
local H={}
function H.create(C)
    local W=Modules.Widgets;local studio=plugin~=nil and game:GetService('RunService'):IsStudio();local gui,main
    if studio then
        gui=plugin:CreateDockWidgetPluginGuiAsync('ExpPlusWorkspaceV7',DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float,true,false,1050,700,420,320));gui.Title='Exp++'
        local b=plugin:CreateToolbar('Exp++'):CreateButton('ExpPlus','Open Exp++','');b.Click:Connect(function() gui.Enabled=not gui.Enabled end)
        main=W.frame(gui,UDim2.fromScale(1,1),UDim2.new(),C.outline)
    else
        local player=assert(game:GetService('Players').LocalPlayer,'LocalScript required')
        local parent=assert(player:WaitForChild('PlayerGui',10),'PlayerGui unavailable');local old=parent:FindFirstChild('ExpPlus');if old then old:Destroy() end
        gui=W.new('ScreenGui',parent,{Name='ExpPlus',ResetOnSpawn=false,DisplayOrder=20,IgnoreGuiInset=false})
        pcall(function() gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
        main=W.frame(gui,UDim2.fromScale(1,1),UDim2.new(),C.outline)
    end
    return gui,main,studio
end
return H

end)()
Modules.ClassicMetrics = (function()
-- Compact classic Explorer metrics; independent of Roblox for layout tests.
local M={row=22,header=24,search=24,indent=15,icon=16,font=14,footer=18}
function M.tree(depth,flat)
    local x=flat and 0 or math.clamp(depth,0,30)*M.indent
    return x+3,x+19,x+39
end
function M.plan(w,h,focus,solo,editorOpen,propsOpen,rightWidth,split)
    w=math.max(1,w);h=math.max(1,h)
    local area=math.max(1,h-M.footer)
    if solo or w<560 then return {mode='single',area=area,right=w} end
    local right=math.clamp(rightWidth or math.floor(w*.39),190,math.min(w-100,math.floor(w*.62)))
    local upper=math.floor(area*math.clamp(split or .62,.30,.75))
    if not editorOpen then
        return {mode=propsOpen and h>=350 and 'dockSplit' or 'dock',area=area,right=right,upper=upper}
    end
    return {mode=propsOpen and h>=350 and 'triple' or 'dual',area=area,right=right,upper=upper}
end
return M

end)()
Modules.Layout = (function()
local L={}
function L.plan(w,h,focus,solo,rightWidth,split)
    local top=60;local bottom=20;local area=math.max(1,h-top-bottom)
    if solo or w<560 then return {mode='single',top=top,area=area} end
    local right=math.clamp(rightWidth or math.floor(w*.36),180,math.max(180,math.floor(w*.52)))
    if h<460 then return {mode='dual',top=top,area=area,right=right} end
    local upper=math.floor(area*math.clamp(split or .55,.3,.7))
    return {mode='triple',top=top,area=area,right=right,upper=upper}
end
function L.arrange(ctx)
    local p,s=ctx.panels,ctx.splitters
    local w,h=ctx.main.AbsoluteSize.X,ctx.main.AbsoluteSize.Y
    local plan=Modules.ClassicMetrics.plan(w,h,ctx.focus,ctx.solo,ctx.editorOpen,ctx.propsOpen,ctx.rightWidth,ctx.split)
    local area,right=plan.area,plan.right;local gap=5
    for _,panel in pairs(p) do panel.Visible=false end
    if s then s.vertical.Visible=plan.mode~='single';s.horizontal.Visible=plan.mode=='triple' or plan.mode=='dockSplit' end
    local function place(name,x,y,width,height)
        local panel=p[name];panel.Position=UDim2.fromOffset(x,y);panel.Size=UDim2.fromOffset(math.max(1,width),math.max(1,height));panel.Visible=true
    end
    if plan.mode=='single' then
        place(ctx.focus,0,0,w,area)
    else
        local x=w-right
        if plan.mode=='dual' or plan.mode=='triple' then place('Editor',0,0,x-gap,area) end
        if plan.mode=='triple' or plan.mode=='dockSplit' then
            place('Explorer',x,0,right,plan.upper)
            place('Properties',x,plan.upper+gap,right,area-plan.upper-gap)
            if s then s.horizontal.Position=UDim2.fromOffset(x,plan.upper);s.horizontal.Size=UDim2.fromOffset(right,gap) end
        else
            place(ctx.sideFocus or 'Explorer',x,0,right,area)
        end
        if s then s.vertical.Position=UDim2.fromOffset(x-gap,0);s.vertical.Size=UDim2.fromOffset(gap,area) end
    end
    if ctx.statusLabel then
        local statusWidth=(plan.mode=='dock' or plan.mode=='dockSplit') and right or w
        ctx.statusLabel.Position=UDim2.fromOffset(w-statusWidth,area)
        ctx.statusLabel.Size=UDim2.fromOffset(statusWidth,Modules.ClassicMetrics.footer)
    end
end
return L

end)()
Modules.ModelPreview = (function()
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

end)()
Modules.PropertiesPanel = (function()
local P={}
function P.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local selected;local collapsed={};local rows={}
    local header=W.frame(panel,UDim2.new(1,0,0,24),UDim2.new(),C.surface)
    local head=W.label(header,'Properties',UDim2.new(1,-100,1,0),UDim2.new(),C);head.TextXAlignment=Enum.TextXAlignment.Center;head.TextSize=14
    W.button(header,'⌄',UDim2.fromOffset(24,24),UDim2.new(1,-96,0,0),C,function() ctx.menu() end).BackgroundTransparency=1
    W.button(header,'□',UDim2.fromOffset(24,24),UDim2.new(1,-72,0,0),C,function() ctx.toggleFocus('Properties') end).BackgroundTransparency=1
    local title=W.label(panel,'No selection',UDim2.new(1,-8,0,20),UDim2.fromOffset(4,24),C);title.TextColor3=C.muted
    local filter=W.input(panel,UDim2.new(1,-8,0,24),UDim2.fromOffset(4,44),C,'Filter Properties')
    local scroll=W.scroll(panel,UDim2.new(1,0,1,-69),UDim2.fromOffset(0,69),C);scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    local render,refresh
    local virtual=Modules.VirtualList.attach(scroll,22,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,22),UDim2.new(),C.bg)
        row.label=W.label(row.frame,'',UDim2.new(.49,-4,1,0),UDim2.fromOffset(4,0),C)
        row.value=W.label(row.frame,'',UDim2.new(.51,-4,1,0),UDim2.new(.49,4,0,0),C)
        row.label.TextSize=14;row.value.TextSize=14;row.value.TextColor3=C.muted
        row.toggle=W.button(row.frame,'',UDim2.fromScale(1,1),UDim2.new(),C,function() local r=row.record;if r and r.header then collapsed[r.category]=not collapsed[r.category];render() end end);row.toggle.TextXAlignment=Enum.TextXAlignment.Left;row.toggle.TextSize=14
        row.edit=W.input(row.frame,UDim2.new(.51,-4,1,-2),UDim2.new(.49,4,0,1),C,'Value');row.edit.TextSize=15
        row.edit.FocusLost:Connect(function(enter)
            local r=row.record;if not enter or not r or r.header or not ctx.studio or not selected or row.boundObject~=selected then return end
            local ok,v=Modules.ValueParser.parse(row.edit.Text,r.value);if not ok then ctx.status(v);refresh();return end
            local success,err=pcall(function() if r.attribute then selected:SetAttribute(r.name,v) else selected[r.name]=v end end)
            ctx.status(success and ('Updated '..r.name) or tostring(err));refresh()
        end)
        return row
    end,function(row,r,i)
        if row.edit:IsFocused() then if row.record==r then return end;row.record=nil;row.edit:ReleaseFocus(false) end
        row.record=r;row.boundObject=selected;row.frame.BackgroundColor3=i%2==0 and C.panel or C.bg
        row.toggle.Visible=r.header==true;row.label.Visible=not r.header;row.value.Visible=false;row.edit.Visible=false
        if r.header then row.toggle.Text='  '..(collapsed[r.category] and '▸ ' or '▾ ')..r.category;return end
        row.label.Text=r.name;local text=Modules.PropertyCatalog.format(r.value)
        local editable=ctx.studio and r.writable and r.name~='Parent' and Modules.ValueParser.supports(r.value)
        row.edit.Visible=editable;row.value.Visible=not editable;row.edit.Text=text;row.value.Text=text
    end)
    render=function(reset)
        local visible,last={},nil;local q=filter.Text:lower()
        for _,r in ipairs(rows) do if q=='' or (r.name..' '..r.category):lower():find(q,1,true) then
            if last~=r.category then last=r.category;visible[#visible+1]={header=true,category=last} end
            if not collapsed[last] or q~='' then visible[#visible+1]=r end
        end end
        virtual.set(visible,reset)
    end
    refresh=function() if selected and selected.Parent then rows=Modules.PropertyCatalog.rows(selected);title.Text=selected.Name..' : '..selected.ClassName else rows={};title.Text='No live selection' end;render() end
    W.button(panel,'3D',UDim2.fromOffset(24,24),UDim2.new(1,-48,0,0),C,function() Modules.ModelPreview.show(ctx,selected) end)
    W.button(panel,'↻',UDim2.fromOffset(24,24),UDim2.new(1,-24,0,0),C,refresh)
    filter:GetPropertyChangedSignal('Text'):Connect(function() render(true) end)
    local conn;local queued=false
    local function disconnect() if conn then conn:Disconnect();conn=nil end end
    panel.Destroying:Connect(disconnect)
    return {show=function(obj)
        disconnect();selected=obj;refresh();scroll.CanvasPosition=Vector2.zero
        if selected then conn=selected.Changed:Connect(function()
            if queued then return end;queued=true
            task.delay(.4,function() queued=false;if not panel.Parent or not selected then return end
                local focused=game:GetService('UserInputService'):GetFocusedTextBox()
                if focused and focused:IsDescendantOf(scroll) then return end
                refresh()
            end)
        end) end
    end}
end
return P

end)()
Modules.ExplorerPanel = (function()
local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local M=Modules.ClassicMetrics
    local records,expanded,stars={}, {},setmetatable({},{__mode='k'})
    local chosen,scanning,mode,showSystem,filter,fi=nil,false,'Project',false,'All',1
    local filters={'All','Scripts','LocalScript','ModuleScript','Stars'}
    local header=W.frame(panel,UDim2.new(1,0,0,M.header),UDim2.new(),C.surface)
    local title=W.label(header,'Explorer',UDim2.new(1,-76,1,0),UDim2.fromOffset(4,0),C);title.TextXAlignment=Enum.TextXAlignment.Center;title.TextSize=M.font
    local function action(text,x,fn)
        local b=W.button(header,text,UDim2.fromOffset(24,M.header),UDim2.new(1,x,0,0),C,fn);b.BackgroundTransparency=1;b.TextSize=15;return b
    end
    action('⌄',-72,function() ctx.menu() end)
    action('□',-48,function() ctx.toggleFocus('Explorer') end)
    action('×',-24,function() ctx.hide() end)
    local searchbar=W.frame(panel,UDim2.new(1,0,0,M.search),UDim2.fromOffset(0,M.header),C.bg)
    local filterBtn=W.button(searchbar,'≡',UDim2.fromOffset(25,M.search),UDim2.new(),C,function() ctx.menu() end);filterBtn.BackgroundTransparency=1;filterBtn.TextSize=15
    local search=W.input(searchbar,UDim2.new(1,-27,1,-2),UDim2.fromOffset(25,1),C,'Filter workspace');search.TextXAlignment=Enum.TextXAlignment.Left;search.TextSize=M.font
    W.frame(panel,UDim2.new(1,0,0,1),UDim2.fromOffset(0,M.header+M.search),C.outline)
    local list=W.scroll(panel,UDim2.new(1,0,1,-M.header-M.search-1),UDim2.fromOffset(0,M.header+M.search+1),C);list.ScrollingDirection=Enum.ScrollingDirection.XY;list.ScrollBarThickness=4
    local render,scan;local tapObj,tapTime
    local virtual=Modules.VirtualList.attach(list,M.row,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,M.row),UDim2.new(),C.bg)
        row.arrow=W.button(row.frame,'',UDim2.fromOffset(18,M.row),UDim2.new(),C,function() local r=row.record;if r and r.hasChildren then expanded[r.object]=not expanded[r.object];render() end end);row.arrow.BackgroundTransparency=1;row.arrow.TextSize=13
        row.icon=W.new('ImageLabel',row.frame,{Size=UDim2.fromOffset(M.icon,M.icon),BackgroundTransparency=1,ZIndex=3})
        row.fallback=W.label(row.frame,'',UDim2.fromOffset(M.icon,M.row),UDim2.new(),C);row.fallback.TextSize=14;row.fallback.ZIndex=2
        row.name=W.button(row.frame,'',UDim2.new(),UDim2.new(),C,function()
            local r=row.record;if not r or not r.object.Parent then return end
            local now=os.clock();local double=tapObj==r.object and now-(tapTime or 0)<.45;tapObj=r.object;tapTime=now;chosen=r.object;ctx.select(r,double);render()
        end);row.name.TextXAlignment=Enum.TextXAlignment.Left;row.name.BackgroundTransparency=1;row.name.TextSize=M.font;row.name.TextTruncate=Enum.TextTruncate.AtEnd
        return row
    end,function(row,r)
        row.record=r;local a,b,c=M.tree(r.depth,search.Text~='' or filter~='All')
        row.frame.BackgroundColor3=chosen==r.object and C.accent or C.bg
        row.arrow.Position=UDim2.fromOffset(a,0);row.arrow.Text=r.hasChildren and (expanded[r.object] and '▾' or '▸') or ''
        row.icon.Position=UDim2.fromOffset(b,3);row.fallback.Position=UDim2.fromOffset(b,0);Modules.Icons.apply(row.icon,row.fallback,r.class,ctx.studio)
        row.name.Position=UDim2.fromOffset(c,0);row.name.Size=UDim2.new(1,-c-3,1,0);row.name.Text=(stars[r.object] and '★ ' or '')..r.name
    end)
    render=function(reset)
        local rows=Modules.Tree.visible(records,expanded,search.Text,filter,stars);local width=math.max(1,list.AbsoluteWindowSize.X-5)
        for _,r in ipairs(rows) do local _,_,x=M.tree(r.depth,search.Text~='' or filter~='All');width=math.max(width,x+math.min(#r.name,200)*8+14) end
        virtual.set(rows,reset,width);ctx.status(string.format('%s · %s · %d / %d',mode,filter,#rows,#records))
    end
    scan=function()
        if scanning then return end;scanning=true;ctx.status('Scanning project…')
        task.spawn(function()
            local roots=Modules.Roots.get(ctx.studio,mode);local ok,items,limited=pcall(Modules.Tree.collect,roots,function() return ctx.gui.Parent~=nil end,function(n) ctx.status('Scanned '..n) end,showSystem)
            scanning=false;if not ctx.gui.Parent then return end
            if not ok then ctx.status(items);return end
            records=items;render(true)
            ctx.status(#roots==0 and 'No authorized project roots' or (#records..' objects'..(limited and ' (limit)' or '')))
        end)
    end
    local token=0;search:GetPropertyChangedSignal('Text'):Connect(function() token+=1;local n=token;task.delay(.18,function() if ctx.gui.Parent and n==token then render(true) end end) end)
    list:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(function() if list.Parent then render() end end)
    return {scan=scan,render=render,open=function() for _,r in ipairs(records) do if r.object==chosen then ctx.select(r,true);break end end end,
        cycleFilter=function() fi=fi%#filters+1;filter=filters[fi];render(true) end,
        switchMode=function() if scanning then return end;mode=mode=='Project' and 'Runtime' or 'Project';chosen=nil;scan() end,
        toggleSystem=function() if scanning then return end;showSystem=not showSystem;scan() end,
        star=function() if chosen then stars[chosen]=not stars[chosen];render() end end}
end
return E

end)()
Modules.CodeSurface = (function()
local S={}
function S.create(ctx,parent)
    local W,C=Modules.Widgets,ctx.C
    local scroll=W.scroll(parent,UDim2.fromScale(1,1),UDim2.new(),C);scroll.ScrollingDirection=Enum.ScrollingDirection.XY
    local lineHeight=19;local fontSize=15;local rows={};local selected=nil;local raw='';local widths={};local highlighted={};local baseWidth=0;local virtual
    virtual=Modules.VirtualList.attach(scroll,lineHeight,function(p)
        local r={frame=W.frame(p,UDim2.new(),UDim2.new(),C.bg)}
        r.code=W.label(r.frame,'',UDim2.new(1,-58,1,0),UDim2.fromOffset(58,0),C);r.code.Font=Enum.Font.Code;r.code.TextSize=fontSize;r.code.TextTruncate=Enum.TextTruncate.None;r.code.RichText=true
        r.gutter=W.label(r.frame,'',UDim2.fromOffset(48,lineHeight),UDim2.new(),C);r.gutter.Font=Enum.Font.Code;r.gutter.TextSize=fontSize;r.gutter.TextXAlignment=Enum.TextXAlignment.Right;r.gutter.TextColor3=C.muted;r.gutter.BackgroundTransparency=0;r.gutter.BackgroundColor3=C.bg;r.gutter.ZIndex=3
        return r
    end,function(r,line,i)
        r.code.TextSize=fontSize;r.gutter.TextSize=fontSize;r.gutter.Size=UDim2.fromOffset(48,lineHeight);r.code.Text=line;r.frame.BackgroundColor3=selected==i and C.surface or C.bg
        r.gutter.Position=UDim2.fromOffset(scroll.CanvasPosition.X,0);r.gutter.Text=tostring(i)..' ';r.gutter.TextColor3=selected==i and C.text or C.muted
    end)
    local function dimensions(reset)
        virtual.set(rows,reset,math.max(baseWidth,scroll.AbsoluteWindowSize.X-5))
    end
    local api={scroll=scroll}
    function api.set(source,reset)
        raw=source;highlighted,widths=Modules.Highlighter.lines(source);rows=highlighted;selected=nil;baseWidth=0
        for _,w in ipairs(widths) do baseWidth=math.max(baseWidth,math.min(1002,w)*9+80) end
        dimensions(reset)
    end
    function api.jump(line)
        line=math.clamp(math.floor(tonumber(line) or 1),1,math.max(1,#rows));selected=line;virtual.jump(line);return line
    end
    function api.zoom(delta)
        fontSize=math.clamp(fontSize+delta,11,18);baseWidth=0
        for _,w in ipairs(widths) do baseWidth=math.max(baseWidth,math.min(1002,w)*math.ceil(fontSize*.67)+80) end
        dimensions(false)
    end
    function api.count() return #rows end
    function api.text() return raw end
    function api.position() return scroll.CanvasPosition end
    function api.restore(pos) if pos then scroll.CanvasPosition=pos;virtual.refresh() end end
    scroll:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(function() dimensions(false) end)
    return api
end
return S

end)()
Modules.EditorPanel = (function()
local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local docs=Modules.Documents.new(16);local config=Modules.Config;local opening=false;local generation=0
    local header=W.frame(panel,UDim2.new(1,0,0,29),UDim2.new(),C.panel)
    local title=W.label(header,'  Script Editor',UDim2.new(1,-110,1,0),UDim2.new(),C)
    W.button(header,'⌄',UDim2.fromOffset(35,28),UDim2.new(1,-110,0,0),C,function() ctx.menu() end)
    W.button(header,'+',UDim2.fromOffset(35,28),UDim2.new(1,-74,0,0),C,function() ctx.newDocument() end)
    W.button(header,'□',UDim2.fromOffset(35,28),UDim2.new(1,-37,0,0),C,function() ctx.toggleFocus('Editor') end)
    local tabstrip=W.scroll(panel,UDim2.new(1,0,0,32),UDim2.fromOffset(0,29),C);tabstrip.ScrollingDirection=Enum.ScrollingDirection.X
    local tools=W.scroll(panel,UDim2.new(1,0,0,33),UDim2.fromOffset(0,61),C);tools.ScrollingDirection=Enum.ScrollingDirection.X
    local searchbar=W.frame(panel,UDim2.new(1,0,0,33),UDim2.fromOffset(0,94),C.panel);searchbar.Visible=false
    local find=W.input(searchbar,UDim2.new(1,-88,1,-4),UDim2.fromOffset(3,2),C,'Find text or line number')
    local body=W.frame(panel,UDim2.new(1,0,1,-115),UDim2.fromOffset(0,94),C.bg)
    local surface=Modules.CodeSurface.create(ctx,body)
    local draft=W.input(body,UDim2.fromScale(1,1),UDim2.new(),C,'Paste source or HEX bytecode');draft.MultiLine=true;draft.TextWrapped=true;draft.Font=Enum.Font.Code;draft.TextSize=15;draft.TextXAlignment=Enum.TextXAlignment.Left;draft.TextYAlignment=Enum.TextYAlignment.Top;draft.Visible=false
    local outline=W.scroll(body,UDim2.new(1,0,1,0),UDim2.new(),C);outline.Visible=false;outline.ZIndex=5;outline.ScrollingDirection=Enum.ScrollingDirection.Y
    local footer=W.label(panel,'  Ln 1 | Luau',UDim2.new(1,-6,0,21),UDim2.new(0,3,1,-21),C);footer.TextColor3=C.muted;footer.TextSize=13
    local buttons={};local matchPos=1;local query='';local outlineOpen=false;local activeText='';local modeButtons={}
    local function commit()
        local d=docs.active
        if d and d.mode=='Edit' and draft.Text~=d.original then
            local ok,err=Modules.Documents.update(d,draft.Text,config.MaxSource);if not ok then ctx.status(err);return false end
        end
        return true
    end
    local function resize()
        local y=searchbar.Visible and 127 or 94;body.Position=UDim2.fromOffset(0,y);body.Size=UDim2.new(1,0,1,-y-21)
    end
    local function redrawOutline()
        W.clear(outline);local entries=Modules.Outline.list(activeText);local h=29
        for i,r in ipairs(entries) do
            local b=W.button(outline,r.line..'   '..r.name,UDim2.new(1,-6,0,h-1),UDim2.fromOffset(2,(i-1)*h),C,function() outline.Visible=false;outlineOpen=false;surface.jump(r.line);footer.Text='  Ln '..r.line..' | Luau' end);b.TextXAlignment=Enum.TextXAlignment.Left;b.TextTruncate=Enum.TextTruncate.AtEnd;b.ZIndex=6
        end
        if #entries==0 then W.label(outline,'  No functions detected',UDim2.new(1,0,0,30),UDim2.new(),C).ZIndex=6 end
        outline.CanvasSize=UDim2.fromOffset(0,#entries*h)
    end
    local function refresh(reset)
        local d=docs.active;local mode=d and d.mode or 'Source';title.Text='  Script Editor'..(d and (' - '..d.name) or '')
        for name,b in pairs(modeButtons) do b.BackgroundColor3=name==mode and C.accent or C.surface end
        outlineOpen=false;outline.Visible=false
        draft.Visible=d~=nil and mode=='Edit';surface.scroll.Visible=not draft.Visible
        if draft.Visible then draft.Text=d.original;footer.Text='  Draft mode | changes remain in this tab';return end
        activeText=d and (mode=='Result' and d.result or mode=='Diff' and Modules.Diff.summary(d.original,d.result) or mode=='Info' and d.report or mode=='Outline' and (function() local o={} for _,f in ipairs(Modules.Outline.scan(d.original)) do o[#o+1]=string.format('%d  %s',f.line,f.name) end return #o>0 and table.concat(o,'\n') or '-- No named functions found' end)() or d.original) or '-- Select a script in Explorer or tap + to create a document.'
        surface.set(activeText,reset);footer.Text='  '..surface.count()..' lines | '..#activeText..' bytes | Luau';matchPos=1;query=''
    end
    local redrawTabs
    local function remember() local d=docs.active;if d and d.mode~='Edit' then d.scrollPosition=surface.position() end end
    local function select(id)
        if not commit() then return end;remember();local d=Modules.Documents.select(docs,id);refresh(true);if d then surface.restore(d.scrollPosition) end;redrawTabs()
    end
    redrawTabs=function()
        W.clear(tabstrip);local x=0
        for _,d in ipairs(docs.items) do
            local tab=W.frame(tabstrip,UDim2.fromOffset(170,30),UDim2.fromOffset(x,0),d==docs.active and C.bg or C.panel)
            local image=W.new('ImageLabel',tab,{BackgroundTransparency=1,Size=UDim2.fromOffset(18,18),Position=UDim2.fromOffset(6,6)})
            local fallback=W.label(tab,'',UDim2.fromOffset(18,30),UDim2.fromOffset(6,0),C);Modules.Icons.apply(image,fallback,d.class or 'ModuleScript',ctx.studio)
            local b=W.button(tab,d.name,UDim2.fromOffset(116,30),UDim2.fromOffset(26,0),C,function() select(d.id) end);b.BackgroundTransparency=1;b.TextTruncate=Enum.TextTruncate.AtEnd;b.TextXAlignment=Enum.TextXAlignment.Left
            local close=W.button(tab,'×',UDim2.fromOffset(27,30),UDim2.fromOffset(143,0),C,function() if commit() then Modules.Documents.close(docs,d.id);redrawTabs();refresh(true) end end);close.BackgroundTransparency=1
            if d==docs.active then W.frame(tab,UDim2.new(1,0,0,2),UDim2.new(),C.blue) end
            x+=171
        end
        tabstrip.CanvasSize=UDim2.fromOffset(x,0)
    end
    local x=0
    local function tool(name,width,fn,mode)
        local b=W.button(tools,name,UDim2.fromOffset(width,29),UDim2.fromOffset(x,1),C,fn);x+=width+2;if mode then modeButtons[name]=b end;tools.CanvasSize=UDim2.fromOffset(x,0);return b
    end
    for _,name in ipairs({'Source','Result','Diff','Info','Outline','Edit'}) do tool(name,59,function() if docs.active and commit() then remember();docs.active.mode=name;refresh(true) end end,true) end
    tool('Rename',70,function()
        if not docs.active or not commit() then return end;local d=docs.active
        local result,r=Modules.Pipeline.rename(d.original);d.result=result;d.report=tostring(r.changed)..' bindings renamed\n'..tostring(r.reason)..'\n'..table.concat(r.renames or {},'\n');d.mode='Result';ctx.status(tostring(r.changed)..' bindings renamed');refresh(true)
    end)
    local function decode(inspect)
        if not docs.active or not commit() then return end;local d=docs.active
        local ok,text,meta=pcall(Modules.Bytecode.hex,d.original,inspect and 'inspect' or nil)
        d.result=ok and text or '-- Unsupported: '..tostring(text);d.report=ok and 'Offline bytecode analysis' or tostring(text)
        if ok then for k,v in pairs(meta or {}) do d.report..='\n'..k..': '..tostring(v) end end
        d.mode='Result';ctx.status(ok and 'Analysis complete' or 'Unsupported input');refresh(true)
    end
    tool('Select text',90,function() if not docs.active or body:FindFirstChild('ExpSelectionClose') then return end;local d=docs.active;local chosen=d.mode=='Edit' and draft.Text or activeText;local overlay=W.input(body,UDim2.new(1,0,1,-30),UDim2.new(),C,'Select and copy');overlay.ZIndex=12;overlay.MultiLine=true;overlay.TextWrapped=true;overlay.Font=Enum.Font.Code;overlay.Text=chosen;overlay.TextEditable=false;local close=W.button(body,'Close selection',UDim2.new(1,0,0,30),UDim2.new(0,0,1,-30),C,function() overlay:Destroy();body.ExpSelectionClose:Destroy() end);close.Name='ExpSelectionClose';close.ZIndex=12 end)
    tool('Decode HEX',96,function() decode(false) end);tool('Opcodes',76,function() decode(true) end)
    tool('A−',40,function() surface.zoom(-1) end);tool('A+',40,function() surface.zoom(1) end)
    tool('Find',51,function() searchbar.Visible=not searchbar.Visible;resize();if searchbar.Visible then find:CaptureFocus() end end)
    tool('Functions',84,function() if not docs.active or docs.active.mode=='Edit' then return end;outlineOpen=not outlineOpen;outline.Visible=outlineOpen;if outlineOpen then redrawOutline() end end)
    local function findNext()
        if not docs.active or docs.active.mode=='Edit' then return end
        local n=tonumber(find.Text);if n then local line=surface.jump(n);footer.Text='  Ln '..line..' | Luau';return end
        if find.Text~=query then query=find.Text;matchPos=1 end
        local a,b,line=Modules.SearchText.find(activeText,query,matchPos)
        if a then matchPos=b+1;surface.jump(line);footer.Text='  Ln '..line..' | Match' else ctx.status('No match') end
    end
    W.button(searchbar,'Next',UDim2.fromOffset(51,29),UDim2.new(1,-85,0,2),C,findNext)
    W.button(searchbar,'×',UDim2.fromOffset(29,29),UDim2.new(1,-31,0,2),C,function() searchbar.Visible=false;resize() end)
    find.FocusLost:Connect(function(enter) if enter then findNext() end end)
    ctx.newDocument=function()
        if not commit() then return end;remember();local d,err=Modules.Documents.open(docs,{},'Untitled.luau','');if not d then ctx.status(err);return end;d.mode='Edit';redrawTabs();refresh(true);ctx.focus='Editor';Modules.Layout.arrange(ctx)
    end
    resize();refresh(true)
    return {open=function(r)
        if not commit() then return end
        if opening then ctx.status('Source reader busy');return end
        for _,d in ipairs(docs.items) do if d.key==r.object then if not d.failed then select(d.id);return end;Modules.Documents.close(docs,d.id);break end end
        remember();opening=true;generation+=1;local id=generation;ctx.status('Opening '..r.name..'…')
        task.delay(10,function() if opening and generation==id and ctx.gui.Parent then ctx.status('Reader still busy. Native calls cannot be safely cancelled.') end end)
        task.spawn(function()
            local ok,text,why=pcall(Modules.Pipeline.open,r,ctx.studio)
            opening=false;if not ctx.gui.Parent or id~=generation then return end
            if not commit() then return end
            local d,err=Modules.Documents.open(docs,r.object,r.name,ok and text or '')
            if not d then ctx.status(err);return end;d.class=r.class
            d.report=ok and tostring(why) or tostring(text);d.failed=not ok or not text;if d.failed then d.mode='Info' end
            ctx.status(d.report);redrawTabs();refresh(true)
        end)
    end}
end
return E

end)()
Modules.Splitters = (function()
local S={}
function S.attach(ctx)
    local W,C=Modules.Widgets,ctx.C;local main=ctx.main;local input=game:GetService('UserInputService')
    local vertical=W.frame(main,UDim2.new(),UDim2.new(),C.surface);vertical.Active=true;vertical.ZIndex=8
    local horizontal=W.frame(main,UDim2.new(),UDim2.new(),C.surface);horizontal.Active=true;horizontal.ZIndex=8
    local drag,kind;local connections={}
    local function begin(k,i)
        if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=i;kind=k end
    end
    vertical.InputBegan:Connect(function(i) begin('vertical',i) end);horizontal.InputBegan:Connect(function(i) begin('horizontal',i) end)
    connections[1]=input.InputChanged:Connect(function(i)
        if not drag or not ctx.gui.Parent then return end
        if i~=drag and not (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
        local p=i.Position;local origin=main.AbsolutePosition;local size=main.AbsoluteSize
        if kind=='vertical' then ctx.rightWidth=size.X-(p.X-origin.X) else ctx.split=math.clamp((p.Y-origin.Y)/math.max(1,size.Y-Modules.ClassicMetrics.footer),.28,.72) end
        Modules.Layout.arrange(ctx)
    end)
    connections[2]=input.InputEnded:Connect(function(i) if i==drag then drag=nil;kind=nil end end)
    main.Destroying:Connect(function() for _,c in ipairs(connections) do c:Disconnect() end end)
    ctx.splitters={vertical=vertical,horizontal=horizontal}
end
return S

end)()
Modules.CommandPalette = (function()
local P={}
function P.search(commands,query)
    local out={};query=query:lower()
    for _,c in ipairs(commands) do if c.name:lower():find(query,1,true) then out[#out+1]=c end end
    return out
end
function P.open(ctx,commands)
    local W,C=Modules.Widgets,ctx.C
    local old=ctx.main:FindFirstChild('ExpCommandPalette');if old then old:Destroy() end
    local frame=W.frame(ctx.main,UDim2.new(.8,0,.8,0),UDim2.fromScale(.1,.1),C.panel);frame.Name='ExpCommandPalette';frame.ZIndex=25
    W.label(frame,'  Command Palette',UDim2.new(1,-50,0,30),UDim2.new(),C).ZIndex=26
    W.button(frame,'×',UDim2.fromOffset(44,28),UDim2.new(1,-44,0,0),C,function() frame:Destroy() end).ZIndex=27
    local input=W.input(frame,UDim2.new(1,-10,0,30),UDim2.fromOffset(5,32),C,'Search commands');input.ZIndex=26
    local list=W.scroll(frame,UDim2.new(1,-8,1,-68),UDim2.fromOffset(4,65),C);list.ZIndex=26;list.ScrollingDirection=Enum.ScrollingDirection.Y
    local function render()
        W.clear(list);local items=P.search(commands,input.Text)
        for i,c in ipairs(items) do local b=W.button(list,c.name,UDim2.new(1,-5,0,33),UDim2.fromOffset(0,(i-1)*35),C,function() frame:Destroy();c.run() end);b.TextXAlignment=Enum.TextXAlignment.Left;b.ZIndex=27 end
        list.CanvasSize=UDim2.fromOffset(0,#items*35)
    end
    input:GetPropertyChangedSignal('Text'):Connect(render);render()
end
return P

end)()
Modules.UI = (function()
local UI={}
function UI.start()
    local C,W=Modules.Theme(),Modules.Widgets;local gui,main,studio=Modules.Host.create(C)
    local ctx={C=C,gui=gui,main=main,studio=studio,focus='Explorer',sideFocus='Explorer',panels={},editorOpen=false,propsOpen=false}
    if not studio then main.BackgroundTransparency=1 end
    local status=W.label(main,'  Ready',UDim2.new(),UDim2.new(),C);status.TextColor3=C.muted;status.TextSize=12;status.BackgroundTransparency=0;status.BackgroundColor3=C.surface;ctx.statusLabel=status
    ctx.status=function(message) if gui.Parent then status.Text='  '..tostring(message) end end
    for _,name in ipairs({'Editor','Explorer','Properties'}) do ctx.panels[name]=W.frame(main,UDim2.new(),UDim2.new(),C.panel) end
    local restore
    if not studio then
        restore=W.button(gui,'Exp++',UDim2.fromOffset(64,28),UDim2.new(1,-70,0,6),C,function() main.Visible=true;restore.Visible=false end);restore.Visible=false
    end
    ctx.hide=function() if studio then gui.Enabled=false else main.Visible=false;restore.Visible=true end end
    ctx.toggleFocus=function(name) ctx.focus=name;ctx.solo=not ctx.solo;if name=='Editor' then ctx.editorOpen=true end;Modules.Layout.arrange(ctx) end
    ctx.go=function(name)
        ctx.focus=name;ctx.solo=false
        if name=='Editor' then ctx.editorOpen=true else ctx.sideFocus=name;if name=='Properties' then ctx.propsOpen=true end end
        Modules.Layout.arrange(ctx)
    end
    local props=Modules.PropertiesPanel.create(ctx,ctx.panels.Properties);local editor=Modules.EditorPanel.create(ctx,ctx.panels.Editor)
    ctx.select=function(record,open)
        ctx.selected=record.object;props.show(record.object)
        if open and record.object:IsA('LuaSourceContainer') then ctx.editorOpen=true;ctx.focus='Editor';editor.open(record)
        elseif open then ctx.go('Properties') end
        Modules.Layout.arrange(ctx)
    end
    local explorer=Modules.ExplorerPanel.create(ctx,ctx.panels.Explorer)
    local commands={
        {name='Explorer',run=function() ctx.go('Explorer') end},
        {name='Properties',run=function() ctx.go('Properties') end},
        {name='Script Editor',run=function() ctx.go('Editor') end},
        {name='Show / hide Properties split',run=function() ctx.propsOpen=not ctx.propsOpen;ctx.sideFocus='Explorer';Modules.Layout.arrange(ctx) end},
        {name='Close editor / return to game',run=function() ctx.editorOpen=false;ctx.focus='Explorer';ctx.sideFocus='Explorer';ctx.solo=false;Modules.Layout.arrange(ctx) end},
        {name='Open selected script',run=explorer.open},
        {name='Refresh Explorer',run=explorer.scan},
        {name='Switch Project / Runtime',run=explorer.switchMode},
        {name='Cycle class filter',run=explorer.cycleFilter},
        {name='Show / hide default scripts',run=explorer.toggleSystem},
        {name='Star selected object',run=explorer.star},
        {name='New source document',run=function() ctx.go('Editor');ctx.newDocument() end},
        {name='Preview selected model',run=function() Modules.ModelPreview.show(ctx,ctx.selected) end},
        {name='Restore workspace layout',run=function() ctx.solo=false;Modules.Layout.arrange(ctx) end},
    }
    ctx.menu=function() Modules.CommandPalette.open(ctx,commands) end
    Modules.Splitters.attach(ctx);main:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() Modules.Layout.arrange(ctx) end)
    Modules.Layout.arrange(ctx);explorer.scan();return gui
end
return UI

end)()
if game ~= nil then Modules.UI.start() end
return Modules
