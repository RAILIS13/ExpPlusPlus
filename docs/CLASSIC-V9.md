# Classic V9 — reference-driven UI change

Visual reference: user-supplied screenshot 1000324131.jpg, specifically its Explorer panel. This revision is a UI refactor of Fusion V8, not a new decompiler or a complete Studio clone. The screenshot was not redistributed.

- 22-unit rows instead of 30, class icons 16 units, indentation 15 units, compact centered header and a single workspace filter.
- Default wide-screen layout: right Explorer dock with transparent game area to the left. Editor opens on demand. Properties split is optional; portrait is single-panel.
- Less frequently used controls moved to the dropdown command palette; no permanent global navigation ribbon.
- Retains virtualized tree, class atlas and fallback, source authorization, independent analysis and rename engine from V8. No new privileges or source-access APIs.
- Tested with official Luau CLI and compiler: 110 prior assertions plus 13 new layout/metrics assertions, and three separate exact stripped-bytecode comparisons. No Android/Roblox GUI rendering or asset-loading tests were possible. Logical UI dimensions are not physical screen pixels.
