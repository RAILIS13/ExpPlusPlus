-- Exp++ V12: inferred TEST model; NOT recovered source.
-- Pure state transition function. No Roblox side effects.
local transitions = {
    ["Closed"] = {
        ["Open"] = "Open", -- 2 observations
    },
    ["Open"] = {
        ["Close"] = "Closed", -- 2 observations
    },
}
return function(state, event)
    local events = transitions[state]
    if events and events[event] ~= nil then return events[event], true end
    return nil, false -- Unknown; do not invent a transition.
end
