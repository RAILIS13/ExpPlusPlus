from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
order=json.loads((root/'modules.json').read_text())
assert len({x.split('/')[-1] for x in order})==len(order),'Duplicate module key'
parts=['-- Exp++ Classic V18 | Pure Luau | authorized project inspector','local Modules = {}']
for name in order:
    parts += ['Modules.'+name.split('/')[-1]+' = (function()', (root/'src_luau'/f'{name}.luau').read_text(), 'end)()']
parts += ['if game ~= nil then Modules.UI.start() end','return Modules','']
out=root/'dist/MiniDex.lua';out.parent.mkdir(exist_ok=True)
tmp=out.with_suffix('.tmp');tmp.write_text('\n'.join(parts));tmp.replace(out)
print('Built',out,'|',len(order),'modules')
