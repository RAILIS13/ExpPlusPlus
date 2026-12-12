local P={}
local EXAMPLE='{"training":[{"before":"Closed","event":"Open","after":"Open","seconds":0.2},{"before":"Closed","event":"Open","after":"Open","seconds":0.3}],"validation":[{"before":"Closed","event":"Open","after":"Open"}],"minSupport":2}'
function P.open(ctx)
    if not ctx.studio then ctx.status('Trace Lab is available in the Studio plugin');return end
    local W,C=Modules.Widgets,ctx.C
    local old=ctx.main:FindFirstChild('ExpTraceLab');if old then old:Destroy() end
    local panel=W.frame(ctx.main,UDim2.new(.94,0,.94,0),UDim2.fromScale(.03,.03),C.panel);panel.Name='ExpTraceLab';panel.ZIndex=40
    local function label(text,size,pos) local l=W.label(panel,text,size,pos,C);l.ZIndex=41;l.TextSize=14;return l end
    local function button(text,size,pos,fn) local b=W.button(panel,text,size,pos,C,fn);b.ZIndex=42;b.TextSize=14;return b end
    label('  Trace Lab | Authorized Studio tests',UDim2.new(1,-38,0,26),UDim2.new())
    button('X',UDim2.fromOffset(34,26),UDim2.new(1,-34,0,0),function() panel:Destroy() end)
    label('Paste explicit training and independent validation JSON',UDim2.new(1,-12,0,22),UDim2.fromOffset(6,26))
    local function editor(y,height,placeholder,editable)
        local scroll=W.scroll(panel,height,y,C);scroll.ZIndex=41;scroll.ScrollingDirection=Enum.ScrollingDirection.XY
        local input=W.input(scroll,UDim2.fromOffset(200,100),UDim2.new(),C,placeholder);input.ZIndex=42;input.MultiLine=true;input.TextWrapped=false;input.TextXAlignment=Enum.TextXAlignment.Left;input.TextYAlignment=Enum.TextYAlignment.Top;input.Font=Enum.Font.Code;input.TextSize=14;input.TextEditable=editable
        local function fit()
            local size=game:GetService('TextService'):GetTextSize(input.Text,input.TextSize,input.Font,Vector2.new(100000,100000));local x=math.max(scroll.AbsoluteWindowSize.X,size.X+16);local h=math.max(scroll.AbsoluteWindowSize.Y,size.Y+18);input.Size=UDim2.fromOffset(x,h);scroll.CanvasSize=UDim2.fromOffset(x,h)
        end
        input:GetPropertyChangedSignal('Text'):Connect(fit);scroll:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(fit);fit();return input
    end
    local input=editor(UDim2.fromOffset(6,49),UDim2.new(1,-12,.30,0),'Training and validation JSON',true)
    local output=editor(UDim2.new(0,6,.30,108),UDim2.new(1,-12,.70,-114),'Report or generated source',false)
    local summary,source=nil,nil
    input:GetPropertyChangedSignal('Text'):Connect(function() summary=nil;source=nil;output.Text='' end)
    local function reportError(err) output.Text='Error: '..tostring(err);summary=nil;source=nil end
    local y=UDim2.new(0,6,.30,53)
    button('Example',UDim2.fromOffset(84,24),y,function() input.Text=EXAMPLE;output.Text='';summary=nil;source=nil end)
    button('Learn + verify',UDim2.fromOffset(108,24),UDim2.new(0,94,.30,53),function()
        local ok,a,b=pcall(function()
            assert(#input.Text<=500000,'Input limit: 500 KB')
            local data=game:GetService('HttpService'):JSONDecode(input.Text)
            local model,validation,partitions
            if data.sessions then
                assert(data.training==nil and data.validation==nil,'Choose sessions or flat arrays, not both')
                model,validation,partitions=Modules.TraceSessions.evaluate(data.sessions,data.minSupport)
            else
                model=Modules.TraceVerifier.learn(data.training,data.minSupport)
                validation=Modules.TraceVerifier.verify(model,data.validation or {})
            end
            local summary=Modules.TraceVerifier.describe(model,validation)
            if partitions then summary=string.format("Training sessions: %d | Validation sessions: %d\n",partitions.trainingSessions,partitions.validationSessions)..summary end
            if data.sequences then summary..='\n'..Modules.TraceSequence.describe(Modules.TraceSequence.verify(model,data.sequences)) end
            return summary,Modules.TraceVerifier.generate(model)
        end)
        if ok then summary,source=a,b;output.Text=summary else reportError(a) end
    end)
    button('Report',UDim2.fromOffset(84,24),UDim2.new(0,6,.30,80),function() if summary then output.Text=summary end end)
    button('Luau source',UDim2.fromOffset(108,24),UDim2.new(0,94,.30,80),function() if source then output.Text=source end end)
end
return P
