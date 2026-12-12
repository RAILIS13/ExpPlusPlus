import argparse, pathlib, subprocess, sys
p=argparse.ArgumentParser();p.add_argument('--luau',default='luau');p.add_argument('--compiler',default='luau-compile');a=p.parse_args()
root=pathlib.Path(__file__).resolve().parents[1]
def run(args,**kw):
    return subprocess.run(args,cwd=root,check=True,**kw)
run([sys.executable,'tools/build_luau.py'])
run([a.compiler,'dist/MiniDex.lua'],stdout=subprocess.DEVNULL)
for f in ('test','v3','v4','v5','v6','v7','bytecode_v5','v8','v9'):
    run([a.luau,'tests_luau/'+f+'.luau'])
run([sys.executable,'tools/verify_rename.py','examples_v8/before.luau','examples_v8/after.luau','--compiler',a.compiler])
