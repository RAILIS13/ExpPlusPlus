# MiniDex++ V2 — Luau edition

This overlay adds a standalone Luau application to the V1 repository. The runtime uses no Rust, C++, Python, external network calls, executor APIs, privilege elevation or protected source extraction. Build via `sh build-luau.sh` (only shell and cat). The bundled output is `dist/MiniDex.lua`.

## Roblox use
In your own Roblox experience, copy `dist/MiniDex.lua` into a LocalScript under StarterPlayerScripts and test Play. The UI accepts pasted Luau source or hexadecimal official Luau bytecode. For optional file browsing, create `ReplicatedStorage.MiniDexSources` and add StringValues containing your own source, or instances with a string `SourceText` attribute. This intentionally replicates source to clients; never put secrets or server-only source there. No protected source is read. Use Source, Rename, Decode HEX and Result tabs. The example opens automatically.

## Scope
- Lexer preserves comments and strings. Conservative semantic hints cover service names, child names, properties, script.Parent, and simple expressions. Only eligible leading single-line local declarations are renamed. Ambiguous shadowing, types, interpolation and unsupported contexts are left unchanged. This is not a full Luau parser and does not promise behavioral equivalence. Inspect output; compiler checking is external.
- Bytecode reader accepts explicit unencrypted bytecode version 6 or 14, one prototype, primitive constants, straight-line arithmetic, register moves, unary operations, and fixed returns. Version 14 tested; version 6 format support is experimental and not verified. Unsupported instructions/constants/functions/branches are rejected. It never executes supplied bytecode.
- No native Roblox/Delta decompile integration, no automatic decompilation of game scripts. No guarantee of 0% errors. UI has not been tested on Android or in Roblox.

## Test
With official Luau CLI on PATH: `luau tests_luau/test.luau`. With Luau compiler: `luau-compile --null dist/MiniDex.lua`. Tests include a real official version-14 bytecode fixture and check reconstructed arithmetic in a controlled CLI sample. `loadstring` appears only in that test to evaluate known generated fixture text.

## GitHub update from Termux
Unzip this overlay in the parent directory of your existing `MiniDexPlusPlus` checkout (or clone first). `cd MiniDexPlusPlus && sh build-luau.sh && git add src_luau dist/MiniDex.lua tests_luau build-luau.sh README-LUAU-V2.md && git commit -m "V2 pure Luau edition" && git push`.

References: official Luau Bytecode.h, VM/src/lvmload.cpp (format and opcode references). New implementation; no copied third-party implementation files.
