# Sources and architecture
- Uploaded Dex-master.zip (MIT, LorekeeperZinnia 2021): main.lua 1,104 lines, Explorer.lua 2,228 lines, Lib.lua 5,746 lines, Properties.lua 1,907 lines; ScriptViewer.lua calls external env.decompile, and has a demonstration fallback. V5 borrows the architectural separation of explorer, properties, code viewer and bundle build, not the executor integrations. Dex's license is retained.
- Uploaded official Luau source: Common/include/Luau/Bytecode.h and BytecodeUtils.h, opcode enumeration, instruction length, jumps, fallthrough. MIT notice included. Decoder is a limited independent implementation for supplied official bytecode.
- https://create.roblox.com/docs/reference/engine/classes/StudioService — GetClassIcon returns Image, ImageRectOffset, ImageRectSize. Plugin security.
- https://create.roblox.com/docs/reference/engine/classes/ScriptEditorService — GetEditorSource. Plugin security.
- https://create.roblox.com/docs/studio/build-studio-widgets — plugin dock widgets.
- V4 baseline code and highlighter retained and extended. No external runtime assets or library downloads.
