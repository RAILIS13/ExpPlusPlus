local V=require('../dist/MiniDex').TraceVerifier
local model=V.learn({{before='Closed',event='Open',after='Open'},{before='Closed',event='Open',after='Open'},{before='Open',event='Close',after='Closed'},{before='Open',event='Close',after='Closed'}})
print(V.generate(model))
