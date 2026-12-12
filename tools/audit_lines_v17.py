"""Classify all reference lines without executing or copying reference source.
Categories are lexical heuristics; not a semantic or security certification.
"""
import hashlib,json,re,sys,zipfile
from collections import Counter
from pathlib import Path
roots=re.compile(r'^(Atlas-Explorer|DeX-Explorer|DeaDEX|Dex-master|DexPlusPlus|FxkeDex|OpenDex|RuntimeGameExplorer|Highlighter)',re.I)
patterns={
 'ui':re.compile(r'\b(?:GuiObject|TextLabel|TextButton|TextBox|ScrollingFrame|UDim2|ZIndex|AbsoluteSize|CanvasPosition|UIStroke)\b'),
 'lifecycle':re.compile(r'\b(?:Connect|Disconnect|Destroy|Destroying|cleanup|dispose|task\.defer)\b',re.I),
 'editor':re.compile(r'\b(?:RichText|lexer|highlight\w*|cursor\w*|caret\w*|undo|redo)\b',re.I),
 'navigation':re.compile(r'\b(?:filter\w*|search\w*|sort\w*|expand\w*|selection|scroll\w*)\b',re.I),
 'diagnostics':re.compile(r'\b(?:MessageOut|GetLogHistory|pcall|xpcall|warn|diagnostic\w*)\b',re.I),
 'performance':re.compile(r'\b(?:cache\w*|pool\w*|virtual\w*|batch\w*|debounce\w*)\b',re.I),
}
seen={};archives=[];total=Counter();occ=0
for p in sorted(Path(sys.argv[1]).glob('*.zip')):
 if not roots.match(p.name):continue
 a={'archive':p.name,'files':[]};archives.append(a)
 with zipfile.ZipFile(p) as z:
  for member in z.infolist():
   if not member.filename.lower().endswith(('.lua','.luau')):continue
   raw=z.read(member);sha=hashlib.sha256(raw).hexdigest();lines=raw.decode('utf-8-sig',errors='replace').splitlines();occ+=len(lines)
   f={'path':member.filename,'sha256':sha,'lines':len(lines),'duplicate_of':seen.get(sha)};a['files'].append(f)
   if sha in seen:continue
   seen[sha]=p.name+':'+member.filename
   # Only the known standalone API catalog is marked metadata; bundled data may remain in other files.
   catalog=member.filename.endswith('/API/RobloxAPI.lua')
   groups=[];counts=Counter();marks=Counter()
   for i,line in enumerate(lines,1):
    s=line.lstrip();kind='catalog' if catalog else 'blank' if not s else 'comment_prefix' if s.startswith('--') else 'other_text'
    tags=tuple(k for k,v in patterns.items() if kind=='other_text' and v.search(line))
    counts[kind]+=1;marks.update(tags)
    sig=[kind,*tags]
    if groups and groups[-1][2]==sig:groups[-1][1]=i
    else:groups.append([i,i,sig])
   assert sum(counts.values())==len(lines)
   total.update(counts);f.update(class_counts=dict(counts),marker_counts=dict(marks),ranges=groups)
print(json.dumps({'method':'Every line assigned a lexical category and optional overlapping markers. Comment prefixes only, not a full parser. Duplicate files refer to first hash; known standalone API catalog excluded from functional markers. No original source included.','archive_count':len(archives),'unique_files':len(seen),'line_occurrences':occ,'unique_line_categories':dict(total),'archives':archives},ensure_ascii=False,separators=(',',':')))
