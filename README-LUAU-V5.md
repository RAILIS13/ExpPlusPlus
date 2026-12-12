# MiniDex++ V5 — Project Inspector
Pure Luau runtime, modular build, touch layout, authorized project sources. No executor APIs, privilege elevation, remote loaders or network calls. This is not a drop-in Delta decompiler. Source is supplied explicitly or read using official Studio plugin API.

## Update existing checkout from Termux
Download `MiniDexPlusPlus_v5.zip` to Downloads. From the existing checkout (do not run git init again):
```
cd ~
unzip -o ~/storage/downloads/MiniDexPlusPlus_v5.zip
cd ~/MiniDexPlusPlus
python tools/build_luau.py
git add src_luau tests_luau dist tools/build_luau.py tools/verify_rename.py tools/rename_file.py modules.json build-luau.sh docs examples_v5 README-LUAU-V5.md
git commit -m "V5 - Project Inspector and Semantic Engine"
git push origin main
```
Old Delta modules from V3/V4 are not part of this build. If desired remove legacy files from the checkout: `git rm -r --ignore-unmatch src_luau/Delta src_luau/Explorer/Scanner.luau`. V1 native components are not used by V5.

## Use
- Studio plugin: create a local plugin Script with the contents of `dist/MiniDex.lua`. It opens a dockable window and reads source through ScriptEditorService. Actual Roblox class icons come from StudioService:GetClassIcon; the icon art is not distributed as PNGs.
- Own mobile experience: put the generated script in a LocalScript in StarterPlayerScripts. The inspector only traverses a folder named `MiniDexProject` under ReplicatedStorage or Workspace. Put your own debug objects there. For a source preview, explicitly set a string attribute `SourceText` on your own script (do not publish sensitive source). Alternatively select New and paste source or hexadecimal bytecode. Mobile fallback uses letters for script classes; Studio's icon API is plugin-only.
- Explorer: tap +/− to expand, tap a row to inspect, cycle filters, search full path, star selected objects. The Props pane is read-only. Refresh manually. No automatic code execution or property modification.
- Source / Result / Diff / Props / Info / Edit: transformations are previews. Decode HEX generates source only for supported straight-line instructions in a single prototype. Opcodes displays instruction words, jump targets and block boundaries; it is not a full control-flow decompiler. Unsupported data is rejected, not guessed. No client bytecode extraction.
- Rename: inference from methods, properties, literals, usage and debug name comments, with conservative scope safeguards. Type syntax, interpolated strings, repeat/until, ambiguous shadowing, several multi-declarations and more complex syntax may be retained unchanged. No claim of complete semantic equivalence. In runtime without compiler, preview is explicitly unverified. The original remains available until you edit/select another item.

## Offline on Termux (official Luau CLI required)
```
python tools/rename_file.py examples_v5/before.luau ~/editor-renamed.luau
python tools/verify_rename.py examples_v5/before.luau examples_v5/after.luau
```
The renamer does not execute user source. It saves a new file only if compiled bytecode matches at O0, O1 and O2 with debug info disabled. Use `--luau` and `--compiler` to specify paths if necessary.

## Tests
```
python tools/build_luau.py
luau-compile --null dist/MiniDex.lua
for f in tests_luau/*.luau; do luau "$f" || break; done
```
The official CLI was available in the development environment; no Android/Studio runtime test was performed. See docs/TESTES-V5.md. No binaries included. `modules.json` controls the build order; each module exports a table or constructor and can access prior module tables through `Modules`.
