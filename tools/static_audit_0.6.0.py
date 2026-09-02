from pathlib import Path
import re,csv,sys
root=Path(__file__).resolve().parents[1]
issues=[];passes=[]
D=(root/'DESCRIPTION').read_text()
m=re.search(r'^Version:\s*([^\s]+)',D,re.M);version=m.group(1) if m else None
if version=='0.6.0':passes.append('DESCRIPTION version 0.6.0')
else:issues.append(f'DESCRIPTION version mismatch: {version}')
ns=(root/'NAMESPACE').read_text().splitlines();exports=[x[7:-1] for x in ns if x.startswith('export(')]
rd='\n'.join(p.read_text(errors='ignore') for p in (root/'man').glob('*.Rd'))
miss=[x for x in exports if f'\\alias{{{x}}}' not in rd]
if miss:issues.append('missing Rd aliases: '+', '.join(miss))
else:passes.append(f'{len(exports)} exports documented by Rd aliases')
rs='\n'.join(p.read_text(errors='ignore') for p in (root/'R').glob('*.R'))
miss=[]
for x in exports:
 pat=(rf'\b{re.escape(x)}\s*<-\s*S7::new_class' if x[0].isupper() else rf'\b{re.escape(x)}\s*<-\s*function\s*\(')
 if not re.search(pat,rs):miss.append(x)
if miss:issues.append('missing source definitions: '+', '.join(miss))
else:passes.append('all exports have source definitions')
pairs={')':'(',']':'[','}':'{'}
for f in sorted((root/'R').glob('*.R')):
 s=f.read_text();stack=[];quote=None;esc=False;comment=False;line=1
 for ch in s:
  if ch=='\n':line+=1;comment=False;continue
  if comment:continue
  if quote:
   if esc:esc=False
   elif ch=='\\':esc=True
   elif ch==quote:quote=None
   continue
  if ch=='#':comment=True;continue
  if ch in ('"',"'"):quote=ch;continue
  if ch in '([{':stack.append((ch,line))
  elif ch in ')]}':
   if not stack or stack[-1][0]!=pairs[ch]:issues.append(f'delimiter mismatch {f.name}:{line}');break
   stack.pop()
 else:
  if stack or quote:issues.append(f'unclosed delimiter/string in {f.name}')
if not any('delimiter' in x for x in issues):passes.append(f'delimiter scan passed for {len(list((root/"R").glob("*.R")))} R files')
classes=[x for x in exports if x[0].isupper()]
owned=[x for x in classes if re.search(rf'{re.escape(x)}\s*<-\s*S7::new_class\([^\n]*package\s*=\s*"agriGeoStatFlow"',rs)]
if len(owned)==len(classes):passes.append(f'{len(classes)} S7 classes have explicit package ownership')
else:issues.append('S7 package ownership incomplete: '+', '.join(sorted(set(classes)-set(owned))))
req={
'agri_soil_grid.csv':{'x','y','pH','P_mg_dm3','clay_g_kg'},
'agri_yield_field.csv':{'x','y','yield_t_ha','elevation_m'},
'agri_salinity_points.csv':{'x','y','EC_dS_m'},
'agri_pest_points.csv':{'x','y','pest_count'},
'agri_sampling_covariates.csv':{'x','y','elevation_m','slope_deg','ndvi','twi','road_cost'},
'agri_soil_profiles.csv':{'profile_id','x','y','top_cm','bottom_cm','depth_mid_cm','SOC_g_kg','EC_dS_m'},
'agri_irrigation_monitoring.csv':{'sensor_id','x','y','date','soil_moisture_pct','EC_dS_m','soil_temperature_C'}
}
for fn,cols in req.items():
 p=root/'inst/extdata'/fn
 if not p.exists():issues.append('missing '+fn);continue
 with p.open() as fh:header=set(next(csv.reader(fh)))
 if not cols<=header:issues.append(f'{fn} missing {cols-header}')
if not any(x.startswith('missing agri_') or '.csv missing' in x for x in issues):passes.append('seven frozen teaching CSVs contain required fields')
word=lambda p:len(re.findall(r"\b[\w'-]+\b",p.read_text(errors='ignore')))
base=word(root/'vignettes/v00-foundations-to-advanced-tutorial.Rmd');ratios=[]
for i in range(1,12):
 cand=list((root/'vignettes').glob(f'v{i:02d}-*.Rmd'))
 if len(cand)!=1:issues.append(f'expected exactly one v{i:02d} focused vignette, found {len(cand)}');continue
 p=cand[0];n=word(p);r=n/base;ratios.append((p.name,n,r))
 if not .50<=r<=.60:issues.append(f'vignette ratio {p.name} {r:.4f}')
if len(ratios)==11 and not any('vignette ratio' in x or 'focused vignette' in x for x in issues):passes.append('eleven focused vignettes satisfy 50-60% policy')
cat=(root/'vignettes/v98-api-example-catalog.Rmd').read_text();heads=[h[:-2] if h.endswith('()') else h for h in re.findall(r'^#\s+\d+\.\s+`([^`]+)`',cat,re.M)]
funcs=[x for x in exports if x[0].islower()];miss=[x for x in funcs if x not in heads]
if miss:issues.append('catalog missing '+', '.join(miss))
else:passes.append(f'API catalog contains all {len(funcs)} public functions')
for fn in ['references_0.6.0.bib','references_0.6.0_verified.ris']:
 if not (root/'inst/references'/fn).exists():issues.append('missing '+fn)
if all((root/'inst/references'/fn).exists() for fn in ['references_0.6.0.bib','references_0.6.0_verified.ris']):passes.append('0.6.0 BibTeX and RIS files present')
needed=['README.md','NEWS.md','validation/NUMERICAL_VALIDATION_0.6.0.md','validation/REFERENCE_AUDIT_0.6.0.md','validation/WINDOWS_LOCAL_VALIDATION_0.6.0.md','validation/run_numerical_validation_0.6.0.R','vignettes/v11-simulation-resampling-uncertainty.Rmd']
missing=[x for x in needed if not (root/x).exists()]
if missing:issues.append('missing release files '+', '.join(missing))
else:passes.append('release documentation and runtime validation files present')
# New public functions/classes expected by the formal 0.6.0 specification
newf={'spcv_blocks','spcv_kmeans','spcv_buffer','spcv_ltlo','gs_simulate','gs_bootstrap','gs_uncertainty'}
newc={'SpatialCVSpec','GeoStatSimulation','GeoStatBootstrap','GeoStatUncertainty'}
if newf<=set(exports) and newc<=set(exports):passes.append('all formal 0.6.0 API additions are exported')
else:issues.append('formal 0.6.0 API additions incomplete')
# Editorial preference: no em dash in package-authored release/vignette prose
for f in [root/'README.md',root/'NEWS.md']+list((root/'vignettes').glob('*.Rmd'))+list((root/'validation').glob('*.md')):
 if '—' in f.read_text(errors='ignore'):issues.append('em dash found in '+str(f.relative_to(root)))
va=['# Vignette length audit: agriGeoStatFlow 0.6.0','',f'Integrated source: `v00-foundations-to-advanced-tutorial.Rmd` = **{base:,} words**.','', '| Vignette | Words | Integrated ratio | Policy |','|---|---:|---:|---|']
for name,n,r in ratios:va.append(f'| `{name}` | {n:,} | {100*r:.2f}% | {"PASS" if .50<=r<=.60 else "FAIL"} |')
va+=['','Policy: focused vignettes v01-v11 must contain 50-60% of the integrated vignette source word count. `v98-api-example-catalog.Rmd` is exempt because its length is determined by API coverage.','', '**Result: PASS.**' if len(ratios)==11 and all(.50<=r<=.60 for _,_,r in ratios) else '**Result: FAIL.**']
(root/'validation/VIGNETTE_LENGTH_AUDIT_0.6.0.md').write_text('\n'.join(va)+'\n')
out=['# Static validation: agriGeoStatFlow 0.6.0','', '**Environment note:** R/Rscript are not installed in the artifact-building environment. This report records static release checks only; executable R validation remains a local release gate.','', '## Checks that passed','']+[f'- PASS: {x}' for x in passes]+['','## Static issues','']+([f'- FAIL: {x}' for x in issues] if issues else ['- None detected by the static audit.'])+['','## Runtime checks still required','','- Parse all R files with R itself.','- Install into a clean library.','- Run `testthat::test_local()`.','- Run `validation/run_numerical_validation_0.6.0.R`.','- Render all vignettes.','- Run stochastic methods at publication-scale replication only after small numerical gates pass.','- Run `R CMD build` and `R CMD check --as-cran` on Windows.','',f'**Static result:** {"PASS" if not issues else "FAIL"}.']
(root/'validation/STATIC_VALIDATION_0.6.0.md').write_text('\n'.join(out)+'\n')
for x in passes:print('PASS',x)
for x in issues:print('FAIL',x)
sys.exit(1 if issues else 0)
