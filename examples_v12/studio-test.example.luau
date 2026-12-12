-- In your own Studio test: place the provided studio/TraceLab.luau in a
-- ModuleScript named TraceLab under ServerScriptService; use this in a Script.
local RunService=game:GetService('RunService')
if not RunService:IsStudio() then return end
local Lab=require(game:GetService('ServerScriptService'):WaitForChild('TraceLab'))
local recorder=Lab.TestTraceRecorder.new(RunService)
-- Demonstration with an explicitly authored, synthetic system, no remote calls.
local state='Closed'
for _=1,3 do
    recorder.begin(state,'Open');state='Open';recorder.finish(state)
    recorder.begin(state,'Close');state='Closed';recorder.finish(state)
end
local samples=recorder.snapshot()
local training={samples[1],samples[2],samples[3],samples[4]}
local validation={samples[5],samples[6]}
local model=Lab.TraceVerifier.learn(training)
print(Lab.TraceVerifier.describe(model,Lab.TraceVerifier.verify(model,validation)))
print(Lab.TraceVerifier.generate(model))
print(game:GetService('HttpService'):JSONEncode({training=training,validation=validation,minSupport=2}))
