# Fusion V8 — integration report

## Source study

Nine distinct reference archives were reopened (the two FxkeDex archives have identical SHA-256). Eight contain Lua/Luau source; RuntimeGameExplorer contains only its README. The inventory records the exact archive filenames, hashes and source paths. This is a targeted source review, not a complete audit of every instruction. No supplied executor implementation was run or blindly merged.

| Reference | Relevant material reviewed | Design retained or adapted |
|---|---|---|
| Dex classic | Explorer/Properties/Lib/ScriptViewer, README and MIT license | Tree, property categories, independent panels |
| Dex++ main | modules/Explorer.lua, modules/Lib.lua, modules/Properties.lua, README, MIT | Sprite atlas and familiar layout inherited from V7 |
| Dex++ stable | Corresponding modules and README, MIT | Classic layout and consistent modules |
| DeX Explorer | Explorer filter/search, Lib and module organization, MIT | Layout and search concepts |
| DeaDEX | DeaDEX.lua, TreeView:Refresh and Properties:SetFilter, README | Viewport-based row recycling; no source redistributed |
| OpenDex | CommandPalette.lua, Flowchart.lua and ScriptViewer.lua functions, README and MIT | Local command palette and bytecode flow diagnostics |
| FxkeDex | Embedded modules, render/refresh routines and README | Separation of diagnostics and user interface; no executor code redistributed |
| Atlas Explorer | AtlasTree.lua, AtlasProperties.lua and APIService.lua, README and MIT | Tree and reflection-driven properties |
| Runtime Game Explorer | README only | Runtime vs. project inspection concept |

V8 builds upon the user's Exp++ V7 rather than concatenating incompatible full applications. Existing notices for Dex, Dex++, Creator Docs and Luau are retained. Only the local, written-for-this-project modules and inherited V7 catalog/atlas are shipped. No assets or code from unlicensed reference projects are redistributed in this update.

## New changes

- Compact dual-pane layout on short landscape screens, triple-pane on larger displays and single-pane on portrait. The actual device decides using available GUI size.
- Separate Project and Runtime roots; explicit default-system-name filter. Not a perfect origin classifier: project names under PlayerScripts may be skipped, and dynamically created scripts are not necessarily system scripts.
- Optional owner-checked native source adapter, asynchronous open, failed-read retry, and a separate source selection view.
- Additional inference rules for properties, attributes, named classes and required modules, plus indexed identifier occurrence lookup rather than a full token scan for every candidate.
- Reachability diagnostics for supported bytecode chunks. Does not reconstruct complex control flow.
- Local command palette and approximate 3D preview.
- Existing V7 property catalog (648 classes, 2,381 definitions) retained; public properties only. No hidden-field access.

## Verification

The `test_v8.py` runner recompiles the bundle and runs all seven older suites and the new V8 suite, then verifies the supplied renaming fixture with the official compiler. Tests are offline and not a Roblox/Delta simulation.
