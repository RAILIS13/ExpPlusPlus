# Exp++ V11 — Script Intelligence

This release extends V10 (classic interface preserved). Offline analysis accepts explicitly supplied, unencrypted Luau bytecode versions 6 and 14. The parser reads multiple prototypes, debug local names, constants, child references and feedback metadata. Opcodes/CFG can inspect nested functions and captures; Decode HEX generates candidate source only for supported straight-line prototypes without captured upvalues. Fixed-arity calls, multiple fixed results and immediate open tail returns are supported. No code from the input is executed by the analyzer. Unsupported cases are rejected; output is not guaranteed equivalent. The included behavioral tests execute only controlled fixtures authored for this release.

Rename: extra API/property hints, a supplementary conservative pass for uniquely named parameters, event parameters, numeric and generic for variables, and recognized multi-result calls. Ambiguous bindings, interpolation, type syntax and unsupported scope structures are retained. The mobile syntax check does not prove equivalence. The offline `tools/rename_file.py` verifies stripped bytecode at O0/O1/O2 before writing a separate output file. Seven V11 fixtures were verified using the official compiler. Existing native adapter is unchanged and restricted to personally owned places; no elevation or server extraction is implemented.

ScriptContext labels script classes and private server containers based on metadata, not source availability or privileged inspection. Studio can read authorized project source. Offline server script analysis requires a source or bytecode file supplied by the owner. Client-side identity cannot make server-only bytecode available. Server state machines, data persistence, and game rules should remain server-side, with validated requests from clients.

## References
- https://create.roblox.com/docs/projects/client-server
- https://create.roblox.com/docs/scripting/security/access-control
- https://create.roblox.com/docs/scripting/locations
- https://create.roblox.com/docs/reference/engine/enums/RunContext
- https://create.roblox.com/docs/reference/engine/classes/ServerScriptService
- https://luau.org/grammar/
- https://github.com/luau-lang/luau/blob/master/Common/include/Luau/Bytecode.h
- https://github.com/luau-lang/luau/blob/master/VM/src/lvmload.cpp

## Build
`python tools/build_luau.py` generates dist/MiniDex.lua. Run `luau tests_luau/v11.luau` from project root using official Luau CLI. Android UI not tested; native executor availability not tested.
