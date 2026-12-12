# Exp++ Classic V16 — reference audit and navigation

## Scope
11 supplied ZIPs (10 unique archive hashes), including Highlighter as a supporting reference. All 81 Lua/Luau file occurrences were decoded and scanned line by line for lexical UI/navigation/editor/lifecycle markers; 72 have distinct file hashes. 366,636 line occurrences, 331,706 in distinct files. This includes generated Roblox API metadata, blank lines and comments. This is an automated inventory, not a complete manual semantic audit. RuntimeGameExplorer contains no Lua/Luau file. FxkeDex ZIPs are identical. Reference source was not executed or copied into V16. License paths are recorded, not a determination that all sources are licensed for reuse. No new executor-specific hooks, remote inspection, access escalation or third-party script extraction were incorporated.

## Targeted source review and decisions
The following line numbers refer to the original ZIP members, not to Exp++.

| Archive / path | Lines | Decision |
|---|---:|---|
| Atlas-Explorer / Modules/AtlasTree.lua | 121–152, 188–227, 250–282 | Preserve expansion and refresh batching; ancestor context for search; own iterative implementation. |
| Dex / modules/Explorer.lua | 1773–1795 | Keep parents visible while finding descendants. |
| DeX-Explorer / modules/Explorer.lua | 2122–2159 | Separate normal expansion state from search visibility. Retain our literal query parser, not dynamic generated search code. |
| DexPlusPlus-main / modules/Explorer.lua | 2138–2159 | Same ancestor context pattern. |
| DexPlusPlus-stable-3.0 / modules/Explorer.lua | 2138–2159 | Same pattern; no duplicate integration. |
| DeaDEX / DeaDEX.lua | 5368–5428 | Separate matching rows from structural context. Only ordinary indexed project rows included. |
| FxkeDex / fxkedex.lua | 5463–5490 | Empty states and visual feedback for lists; preserve V15 virtualization instead of rebuilding all rows. |
| OpenDex / modules/CommandPalette.lua | 80–112 | Close palette before command dispatch; isolate failures. V16 also implements independent token ranking. |
| Highlighter / src/labels.luau | 393–425 | Explicit lifecycle cleanup; release recycled row references. |
| RuntimeGameExplorer | no source | Not used. |

## Changes
- Hierarchical search enabled in Explorer; matching descendants keep their indexed ancestors visible. Ancestor-only rows have muted text. Command palette allows flat results. Normal expansion flags unchanged by search.
- Preserve the top visible object's identity and offset across refreshes when it remains indexed; otherwise use the previous scroll offset, clamped to available rows. Queued refresh requests during scans are coalesced.
- Weak keys for expansion state; case-insensitive sibling sorting with tie breakers.
- Virtual list cleanup disconnects subscriptions and releases pooled rows on disposal; optional recycling callback clears Explorer and Properties row references and releases stale property focus.
- Command search ranks exact and prefix matches first and accepts multiple literal words in any order. Empty results have an explicit message. Command execution failures are reported rather than escaping the callback.
- No change to decompiler, source provider or behavior engine from V15.

## Tests and limits
Run tools/test_v8.py with the official Luau CLI and compiler. 26 additional assertions, 416 total. Includes an iterative synthetic 20,000-deep hierarchy case and error isolation for command callbacks. No Roblox GUI runtime or Android device test; disposal, gestures, actual scroll behavior and refresh timing still need Studio testing. Timings in the test log are host timings, not mobile FPS. No claim of comprehensive code correctness or full manual inspection.
