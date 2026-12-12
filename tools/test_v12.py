import argparse, pathlib, subprocess, sys
p=argparse.ArgumentParser();p.add_argument('--luau',default='luau');p.add_argument('--compiler',default='luau-compile');a=p.parse_args()
root=pathlib.Path(__file__).resolve().parents[1]
def run(args,**kw): return subprocess.run(args,cwd=root,check=True,**kw)
run([sys.executable,'tools/build_luau.py']);run([sys.executable,'tools/export_trace_lab.py'])
for f in ['dist/MiniDex.lua','studio/TraceLab.luau','examples_v12/studio-test.example.luau']:
    run([a.compiler,f],stdout=subprocess.DEVNULL)
for f in ('test','v3','v4','v5','v6','v7','bytecode_v5','v8','v9','v10','v11','v12'):
    run([a.luau,'tests_luau/'+f+'.luau'])
for version in ('v8','v10'):
    run([sys.executable,'tools/verify_rename.py',f'examples_{version}/before.luau',f'examples_{version}/after.luau','--compiler',a.compiler])
source=run([a.luau,'tests_luau/emit_v12.luau'],capture_output=True,text=True).stdout
(root/'examples_v12/generated-model.luau').write_text(source)
run([a.compiler,'examples_v12/generated-model.luau'],stdout=subprocess.DEVNULL)
print('PASS: bundled project, standalone Studio helper and emitted example compile')
