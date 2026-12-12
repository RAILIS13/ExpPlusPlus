-- Font-independent, texture-independent classic disclosure triangle.
local D={}
function D.geometry(open)
    local rows={}
    if open then
        for i=0,4 do rows[#rows+1]={x=2+i,y=4+i,w=9-2*i,h=1} end
    else
        for i=0,8 do rows[#rows+1]={x=3,y=2+i,w=9-2*math.abs(i-4),h=1} end
    end
    return rows
end
function D.attach(button)
    local parts={}
    button.Text='';button.AutoButtonColor=false
    for i=1,9 do
        local f=Modules.Widgets.frame(button,UDim2.fromOffset(1,1),UDim2.new(),Color3.new(1,1,1))
        f.ZIndex=button.ZIndex+1;f.Active=false;f.Visible=false;parts[i]=f
    end
    return function(visible,open,color)
        local geometry=D.geometry(open)
        for i,f in ipairs(parts) do
            local r=geometry[i];f.Visible=visible and r~=nil
            if r then
                f.Position=UDim2.new(0,r.x,0.5,r.y-6)
                f.Size=UDim2.fromOffset(r.w,r.h);f.BackgroundColor3=color
            end
        end
    end
end
return D
