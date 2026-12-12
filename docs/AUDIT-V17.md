# V17 — line inventory and UI reliability

## Scope and limitations
All 11 reference ZIPs were reopened. The 81 Lua/Luau occurrences comprise 366,636 lines; 72 distinct SHA-256 files comprise 331,706 lines. Every distinct line is represented by an inclusive range in REFERENCE-LINES-V17.json. Duplicates point to their first occurrence. Categories: 188,548 known standalone API catalog lines; 12,866 blank; 3,654 comment-prefix; 126,638 other text. Other text is NOT necessarily executable code (multiline comments, bundled data and strings remain). The lexical markers are not an AST, semantic review or security certification. RuntimeGameExplorer has no Lua/Luau sources. No source from references was executed or imported. Review is targeted, not an exhaustive manual interpretation of 331,706 lines. No extraction/access escalation, remote interception or execution of third-party scripts added.

## Targeted source review
| Reference | Lines | Decision |
|---|---|---|
| OpenDex/modules/Console.lua | 345–363, 379–385, 470–496 | Independently implement literal search, severity filtering, count, optional follow and bounded storage using our virtual list. |
| Highlighter/src/richtext.luau | 14–18, 40–58, 70–81 | Independently normalize display-only control characters and perform single-pass markup escaping; source unchanged. |
| Atlas-Explorer/Modules/AtlasContextMenu.lua | 45–80, 118–139 | Reviewed cleanup and bounds; existing geometry retained; add independent callback failure isolation. |
| Atlas-Explorer/Modules/AtlasProperties.lua | 255–291 | Reviewed subscription cleanup and focused editor handling; defer integration pending real Studio UI tests. |
| DexPlusPlus-main/modules/SettingsWindow.lua | 48–70, 98–117 | Reviewed compact controls; no direct integration in this release. |
| DeX-Explorer/modules/Console.lua | 662, 700, 762 | Identified scrolling/lifecycle markers; only these lines reviewed this pass. |

All prior V16 decisions and audit reports retained. Virtual list rejects invalid row heights and ignores calls after disposal. Output stays Studio-only, reuses visible rows, searches literal text, cycles severity modes, shows visible/total count, has Follow/Pause, and avoids rebuilding while hidden. Code highlighter normalizes display only, not source. No changes to decompiler or behavior engine. No runtime UI validation; new assertions cover pure helpers, not Roblox rendering, event order or actual UI performance. Official CLI compilation and full prior suite plus 27 assertions passed (443 total). No claim that all code is correct or that every line was manually read.

Repeat: `python tools/audit_lines_v17.py /path/to/reference/zips > docs/REFERENCE-LINES-V17.json`.
