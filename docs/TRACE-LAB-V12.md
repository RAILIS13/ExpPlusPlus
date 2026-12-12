# Exp++ Classic V12 — Trace Lab

## Scope
V12 preserves the V11 source-analysis features and changes the Explorer/Properties disclosure controls. It adds a pure Luau verifier for explicitly supplied test observations and a Studio-plugin interface. It is not a server decompiler, does not discover or intercept arbitrary scripts/events, and does not infer the author of a replicated change. It does not automate game actions, run generated code, or modify the original script. Original source and inferred test models are separate artifacts.

## Explorer
The disclosure triangle is drawn using local GUI Frames, not a glyph, image, or remote asset. Right = collapsed, down = expanded. The entire existing 18 x 22 hit region remains a TextButton with Activated support. Flat searches suppress expansion controls. Indexed children determine visibility, rather than counting filtered-out children. Properties category headers use the same geometric disclosure.

## Trace Lab
1. In the Studio plugin, use the Explorer menu > Trace Lab (Studio test models). Load Example or paste `examples_v12/door-traces.json`.
2. Use Learn + verify. Report gives transition support, observed time intervals, and separate validation coverage/accuracy.
3. Luau source displays an independently generated pure function `(state, event) -> (nextState, known)`. It has no Roblox API calls or side effects and returns `nil, false` for unsupported transitions. Copy it to a test ModuleScript, not into the original script automatically.
4. To record labeled observations in your own Studio tests, copy `studio/TraceLab.luau` into a ModuleScript in ServerScriptService, and use `examples_v12/studio-test.example.luau` as a starting point. The recorder requires `RunService:IsStudio()` and explicit begin/finish calls. `HttpService:JSONEncode` exports the manually labeled samples locally; no HTTP requests are made.

## Method and limitations
- Exact state/event labels are supplied by the developer. The algorithm does not discover latent states, parameters, or causes automatically.
- Groups identical (before,event) pairs, rejects conflicting destinations, and requires minimum support (default two observations). Timing is descriptive, never a synthesized timer.
- Validation rows are supplied separately. The tool cannot prove that the user collected them independently. Accuracy counts only supported predictions; coverage includes all validation observations. Empty validation yields N/A. A model is only a hypothesis about supplied traces.
- Limit: 4096 observations per array, labels 80 UTF-8 bytes, durations 0–86400s, panel input 500 KB. Time complexity is roughly O(n + k log k), with indexed predictions; k is distinct state/event pairs.
- No mobile or Studio GUI runtime test was available. Only Luau CLI compilation, fixture execution, geometry and other algorithm checks were performed. The likely font-rendering issue has not been independently reproduced in Android.

## Research references (inspiration, not code copied)
- Synoptic: https://github.com/ModelInference/synoptic — log-based state-machine inference.
- Daikon: https://plse.cs.washington.edu/daikon/ — likely invariants, not proof.
- Roblox RunService: https://create.roblox.com/docs/reference/engine/classes/RunService
- Roblox Bindable events: https://create.roblox.com/docs/scripting/events/bindable — explicit same-side test communication; not required by this implementation.
- Roblox TestService: https://create.roblox.com/docs/reference/engine/classes/TestService — Studio automated tests.

## Build and test
`python tools/build_luau.py` builds the existing inspector. `python tools/export_trace_lab.py` builds the standalone test helper. `python tools/test_v12.py --luau PATH --compiler PATH` runs the full local regression suite. No extra package is required.
