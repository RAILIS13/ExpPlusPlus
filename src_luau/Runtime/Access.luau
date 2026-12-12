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
