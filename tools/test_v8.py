import argparse, pathlib, subprocess, sys
p=argparse.ArgumentParser();p.add_argument('--luau',default='luau');p.add_argument('--compiler',default='luau-compile');a=p.parse_args()
root=pathlib.Path(__file__).resolve().parents[1]
def run(args,**kw):
    return subprocess.run(args,cwd=root,check=True,**kw)
run([sys.executable,'tools/build_luau.py'])
run([a.compiler,'dist/MiniDex.lua'],stdout=subprocess.DEVNULL)
for f in ('test','v3','v4','v5','v6','v7','bytecode_v5','v8','v9','v10','v11','v12','v13','v14','v15','v16','v17','v18'):
    run([a.luau,'tests_luau/'+f+'.luau'])
run([sys.executable,'tools/verify_rename.py','examples_v8/before.luau','examples_v8/after.luau','--compiler',a.compiler])

run([sys.executable,'tools/verify_rename.py','examples_v10/before.luau','examples_v10/after.luau','--compiler',a.compiler])

run([a.compiler,'examples_v13/LocalGame.client.luau'],stdout=subprocess.DEVNULL)

run([sys.executable,'tools/verify_rename.py','examples_v14/before.luau','examples_v14/after.luau','--compiler',a.compiler])

run([sys.executable,'tools/verify_rename.py','examples_v15/before.luau','examples_v15/after.luau','--compiler',a.compiler])
run([sys.executable,'tools/check_source.py','examples_v15/after.luau','--compiler',a.compiler])
