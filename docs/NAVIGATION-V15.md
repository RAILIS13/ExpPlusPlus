# V15 — Navigation, validation and local editing

## Changes
- Explorer: quoted search terms, literal wildcard (`*`), negation and name/path/class filters. Compile query once per refresh, not per row. Limits: 512 bytes and 32 terms. Case-insensitive ASCII; not full Unicode case folding. Flat search behavior retained.
- Virtual list: clamps stale offsets; old V7 test updated to verify corrected viewport behavior.
- ScriptViewer: only Source/Renamed views, indexed search with previous/next and match count, maximum 5,000 matches. Correct width after source changes at custom zoom. Menu disclosure in editor/properties uses geometric Frames rather than font glyphs.
- Rename: extra fallback suggestions for regular language/library operations, conservative scope validation remains. Earlier rules take priority. New fixture checked with official compiler at O0/O1/O2. No guarantee for arbitrary input.
- Trace Lab: optionally accepts `sequences` of manually supplied test steps, verifies entire predicted path and reports failure or unknown at first divergence. Does not observe or reconstruct private server code. This is an independent test only if supplied sequences really were held out.
- Local Scene: cylinder, clone, redo, bounded history. Still only a Studio client playtest; no execution of arbitrary code. Properties edits restricted to Studio edit mode, not during play.
- Offline diagnostics: tools/check_source.py invokes official compiler without executing source. Optional official luau-analyze path, not bundled or tested here.

## References examined
Public Roblox documentation: https://create.roblox.com/docs/studio/explorer , https://create.roblox.com/docs/studio/overview , https://create.roblox.com/docs/performance-optimization/improve , https://create.roblox.com/docs/reference/engine/classes/ScriptEditorService . Luau docs: https://luau.org/getting-started/ , https://luau.org/lint/ , https://github.com/luau-lang/luau .
Local reference archives: README files of Dex-master, DexPlusPlus-main, DexPlusPlus-stable-3.0, DeX-Explorer-main, FxkeDex-main, OpenDex-main, Atlas-Explorer-main, RuntimeGameExplorer-main. FxkeDex duplicate upload not counted twice. Public OpenDex and AndycScpt/dex repository descriptions checked. Navigation, search, classic icons and virtual scrolling are design inspirations only; no external Dex implementation copied. Not an exhaustive review of all wikis or each line of these archives.

## Limits
No Roblox engine, Studio or Android runtime available. Synthetic benchmarks are CLI only, not FPS or device latency. The supplied-bytecode decompiler core is unchanged from V14; no claim of complete closure/loop reconstruction. No new native executor adapters, remote interception, permission bypass, runtime script replacement or private-server extraction. Existing personally-owned place guard retained. GUI gestures and Roblox-specific Scene redo not tested on real engine.
