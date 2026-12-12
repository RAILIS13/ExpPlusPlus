# Design sources and verification

Eight user-provided archives were inspected (file listings, README, relevant implementation modules and available screenshots). The interface is independently adapted from their design patterns, not a wholesale executable fork.

| Reference | Observed and used |
|---|---|
| Dex-master | separate Explorer, Properties, ScriptViewer, library; hierarchy and classic layout |
| DexPlusPlus-main | mobile resizing, screenshot and class sprite mapping; MIT coordinate mapping reused (see DEXPLUS-LICENSE.txt) |
| DexPlusPlus-stable-3.0 | stable fork reference for docking and icon mapping |
| DeX-Explorer-main | Explorer/icon organization and touch resize reference |
| OpenDex-main | function navigation, tabs and code search; no runtime tracing copied |
| DeaDEX-main | README and screenshots: virtualized tree, compact toolbars and categorized properties; no code or images redistributed |
| Atlas-Explorer-main | modular property and tree architecture; no executable modules copied |
| RuntimeGameExplorer-main | README describes virtual scrolling and live properties; no source in the supplied ZIP |

Official documentation: https://create.roblox.com/docs/studio/explorer ; https://create.roblox.com/docs/studio/properties ; https://create.roblox.com/docs/studio/script-editor ; https://create.roblox.com/docs/reference/engine/classes/StudioService . Creator documentation supplied previously contains public API class YAML and Studio reference images. PropertySchema is generated from those YAML definitions: 648 class records, 2,379 public, nondeprecated, scriptable, nonhidden property definitions plus the public Position and Orientation aliases, 2,381 total. These counts are metadata, not guaranteed runtime readability. The inspector checks public reads individually with pcall. Source and LinkedSource excluded. Creator docs license files preserved. The class sprite mapping is from Dex++'s MIT Lib module, 313 entries; image ID is a reference only, not an official Roblox image distribution or proof of asset permission.

## Test evidence

Luau compiler: dist/MiniDex.lua compiled successfully. CLI suites: V2 12, V3 6, V4 13, V5 18, V6 13, V7 21; real bytecode fixture tests 3. Total 86 checks. V7 checks property inheritance, read-only fields, exclusion of Source, schema counts, sprite indices, virtual row ranges, compound queries, typed parsing and function outline. No engine/UI runtime tests were performed. Some existing historical docs describe earlier implementations and are not current compatibility claims.

Limitations: not pixel-identical, no full Studio feature parity, no native Delta integration, no hidden properties or privilege escalation, no automatic extraction of protected scripts. Mobile read-only Properties; Studio editing supports selected types only. No automated verification of the external icon asset or of layout on Android. Lexer and rename remain conservative, and full control-flow decompilation remains unsupported.
