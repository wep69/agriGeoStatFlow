from pathlib import Path
import re,sys
root=Path(__file__).resolve().parents[1]
fail=[];passed=[]
def gate(name,ok,detail=''):
    (passed if ok else fail).append((name,detail));print(('PASS' if ok else 'FAIL'),name,detail)
D=(root/'DESCRIPTION').read_text(encoding='utf-8')
gate('DESCRIPTION version',bool(re.search(r'(?m)^Version:\s*1\.0\.0\s*$',D)))
imports=re.search(r'(?ms)^Imports:\s*(.*?)(?=\nSuggests:)',D).group(1)
suggests=re.search(r'(?ms)^Suggests:\s*(.*?)(?=\nVignetteBuilder:)',D).group(1)
gate('reticulate remains optional','reticulate' in suggests and 'reticulate' not in imports)
gate('publication renderers remain optional',all(x in suggests for x in ['flextable','quarto','rmarkdown']))
gate('reproducibility deps imported',all(x in imports for x in ['digest','jsonlite']))
exports=[]
for line in (root/'NAMESPACE').read_text().splitlines():
    m=re.match(r'export\(([^)]+)\)',line.strip())
    if m:exports.append(m.group(1))
gate('139 unique exports',len(exports)==139 and len(set(exports))==139,f'n={len(exports)}')
funcs=set();classes=set();rfiles=sorted((root/'R').glob('*.R'))
# string/comment aware delimiter scanner
def balanced(src):
    par=bra=0;i=0;quote=None;esc=False;comment=False
    while i<len(src):
        c=src[i]
        if comment:
            if c=='\n':comment=False
            i+=1;continue
        if quote:
            if esc:esc=False
            elif c=='\\':esc=True
            elif c==quote:quote=None
            i+=1;continue
        if c=='#':comment=True
        elif c in ('"',"'"):quote=c
        elif c=='(':par+=1
        elif c==')':par-=1
        elif c=='{':bra+=1
        elif c=='}':bra-=1
        if par<0 or bra<0:return False,par,bra
        i+=1
    return quote is None and par==0 and bra==0,par,bra
for p in rfiles:
    s=p.read_text(encoding='utf-8')
    funcs.update(re.findall(r'(?m)^([A-Za-z][A-Za-z0-9_.]*)\s*<-\s*function\s*\(',s))
    classes.update(re.findall(r'(?m)^([A-Za-z][A-Za-z0-9_.]*)\s*<-\s*S7::new_class\(',s))
    ok,pa,br=balanced(s);gate(f'delimiters {p.name}',ok,f'paren={pa} brace={br}')
gate('101 R source files',len(rfiles)==101,f'n={len(rfiles)}')
gate('100 public function definitions',len(set(exports)&funcs)==100,f'n={len(set(exports)&funcs)}')
gate('39 exported S7 classes',len(set(exports)&classes)==39,f'n={len(set(exports)&classes)}')
gate('all exports defined',set(exports)<=funcs|classes,f'missing={sorted(set(exports)-funcs-classes)}')
# S7 ownership
owners=True
for p in rfiles:
    s=p.read_text(encoding='utf-8')
    for m in re.finditer(r'S7::new_class\((.*?)\)',s,re.S):
        if 'package' not in m.group(1):owners=False
gate('S7 explicit package ownership',owners)
# Rd aliases
aliases=[]
for p in (root/'man').glob('*.Rd'):aliases+=re.findall(r'\\alias\{([^}]+)\}',p.read_text(encoding='utf-8'))
gate('every export has Rd alias',set(exports)<=set(aliases),f'missing={sorted(set(exports)-set(aliases))}')
new={'gs_table','gs_plot','gs_report','gs_reproducibility_bundle','gs_tour'}
gate('1.0 public functions exported',new<=set(exports))
for f in ['table.R','plot.R','report.R','reproducibility.R','tour.R']:gate(f'1.0 source {f}',(root/'R'/f).exists())
# communication no hidden fitting calls
comm='\n'.join((root/'R'/f).read_text() for f in ['table.R','plot.R','report.R','reproducibility.R','tour.R'])
for bad in ['gs_fit(','gs_bayes(','gs_ml(','gs_auto(','gs_fit_st(']:gate(f'communication no hidden {bad}',bad not in comm)
gate('bundle raw-data opt-in','include_data = FALSE' in (root/'R/reproducibility.R').read_text() and 'include_data = TRUE' not in (root/'R/reproducibility.R').read_text().split("#' @export")[1].split('{',1)[0])
gate('package version fallback 1.0.0','error = function(e) "1.0.0"' in (root/'R/utils.R').read_text())
# no python on load
allr='\n'.join(p.read_text(encoding='utf-8') for p in rfiles)
gate('no package-load Python initialization',not bool(re.search(r'\.onLoad[\s\S]{0,1200}reticulate::(?:import|py_require|use_)',allr)))
# datasets
csv=sorted((root/'inst/extdata').glob('agri_*.csv'));gate('nine frozen synthetic datasets',len(csv)==9,f'n={len(csv)}')
# vignettes
pat=re.compile(r"[A-Za-z0-9_'-]+")
def wc(p):return len(pat.findall(p.read_text(encoding='utf-8')))
base=wc(root/'vignettes/v00-foundations-to-advanced-tutorial.Rmd')
focus=[p for p in sorted((root/'vignettes').glob('v*.Rmd')) if re.match(r'v(0[1-9]|1[0-5])-',p.name)]
rat=[wc(p)/base for p in focus]
gate('15 focused vignettes',len(focus)==15,f'n={len(focus)}')
gate('vignette 50-60 percent policy',all(.5<=x<=.6 for x in rat),f'base={base}; range={min(rat):.4f}-{max(rat):.4f}')
gate('v15 exists',(root/'vignettes/v15-publication-reproducibility-teaching.Rmd').exists())
gate('all vignettes use final bibliography',all('references_1.0.0.bib' in p.read_text(encoding='utf-8') for p in [root/'vignettes/v00-foundations-to-advanced-tutorial.Rmd']+focus))
# catalog every public function
cat=(root/'vignettes/v98-api-example-catalog.Rmd').read_text(encoding='utf-8');public=sorted(set(exports)-classes);missing=[x for x in public if not re.search(r'\b'+re.escape(x)+r'\s*\(',cat)]
gate('API catalog covers 100 public functions',not missing,f'missing={missing}')
# docs
for f in ['ARCHITECTURE.md','ENGINE_CONTRACT.md','INTEROPERABILITY.md','PYTHON_ENGINE_POLICY.md','THREE_D_CONVENTIONS.md','SAMPLING_INFERENCE.md','BENCHMARK_PROTOCOL.md','REPRODUCIBILITY.md','VALIDATION_WINDOWS.md','ROADMAP.md','API_FREEZE_1.0.0.md']:
    gate(f'architecture artifact {f}',(root/f).exists())
gate('CITATION exists',(root/'inst/CITATION').exists())
for f in ['references_1.0.0.bib','references_1.0.0_verified.ris']:
    gate(f'reference artifact {f}',(root/'inst/references'/f).exists())
old=list(root.glob('FREEZE_MANIFEST_0.*.md'));gate('no inherited pre-1.0 freeze manifest',not old,f'found={[p.name for p in old]}')
print('\nSUMMARY:',len(passed),'PASS,',len(fail),'FAIL')
if fail:sys.exit(1)
