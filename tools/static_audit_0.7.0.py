from pathlib import Path
import re,csv,sys
root=Path(__file__).resolve().parents[1]
issues=[];passes=[]
D=(root/'DESCRIPTION').read_text()
m=re.search(r'^Version:\s*([^\s]+)',D,re.M);version=m.group(1) if m else None
if version=='0.7.0':passes.append('DESCRIPTION version 0.7.0')
else:issues.append(f'DESCRIPTION version mismatch: {version}')

ns=(root/'NAMESPACE').read_text().splitlines();exports=[x[7:-1] for x in ns if x.startswith('export(')]
rd='\n'.join(p.read_text(errors='ignore') for p in (root/'man').glob('*.Rd'))
miss=[x for x in exports if f'\\alias{{{x}}}' not in rd]
if miss:issues.append('missing Rd aliases: '+', '.join(miss))
else:passes.append(f'{len(exports)} exports documented by Rd aliases')

rfiles=list((root/'R').glob('*.R')); rs='\n'.join(p.read_text(errors='ignore') for p in rfiles)
miss=[]
for x in exports:
    pat=(rf'\b{re.escape(x)}\s*<-\s*S7::new_class' if x[0].isupper() else rf'\b{re.escape(x)}\s*<-\s*function\s*\(')
    if not re.search(pat,rs):miss.append(x)
if miss:issues.append('missing source definitions: '+', '.join(miss))
else:passes.append('all exports have source definitions')

pairs={')':'(',']':'[','}':'{'}
for f in sorted(rfiles):
    s=f.read_text();stack=[];quote=None;esc=False;comment=False;line=1;bad=False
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
            if not stack or stack[-1][0]!=pairs[ch]:issues.append(f'delimiter mismatch {f.name}:{line}');bad=True;break
            stack.pop()
    if not bad and (stack or quote):issues.append(f'unclosed delimiter/string in {f.name}')
if not any('delimiter' in x or 'unclosed' in x for x in issues):passes.append(f'delimiter scan passed for {len(rfiles)} R files')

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
'agri_irrigation_monitoring.csv':{'sensor_id','x','y','date','soil_moisture_pct','EC_dS_m','soil_temperature_C'},
'agri_mbg_binary.csv':{'site_id','x','y','elevation_m','ndvi','clay_g_kg','soil_disease','soc_g_kg','canopy_temperature_C'}
}
for fn,cols in req.items():
    p=root/'inst/extdata'/fn
    if not p.exists():issues.append('missing '+fn);continue
    with p.open() as fh:header=set(next(csv.reader(fh)))
    if not cols<=header:issues.append(f'{fn} missing {cols-header}')
if not any(x.startswith('missing agri_') or '.csv missing' in x for x in issues):passes.append('eight frozen teaching CSVs contain required fields')

word=lambda p:len(re.findall(r"\b[\w'-]+\b",p.read_text(errors='ignore')))
base=word(root/'vignettes/v00-foundations-to-advanced-tutorial.Rmd');ratios=[]
for i in range(1,13):
    cand=list((root/'vignettes').glob(f'v{i:02d}-*.Rmd'))
    if len(cand)!=1:issues.append(f'expected exactly one v{i:02d} focused vignette, found {len(cand)}');continue
    p=cand[0];n=word(p);r=n/base;ratios.append((p.name,n,r))
    if not .50<=r<=.60:issues.append(f'vignette ratio {p.name} {r:.4f}')
if len(ratios)==12 and not any('vignette ratio' in x or 'focused vignette' in x for x in issues):passes.append('twelve focused vignettes satisfy 50-60% policy')

cat=(root/'vignettes/v98-api-example-catalog.Rmd').read_text();heads=[h[:-2] if h.endswith('()') else h for h in re.findall(r'^#\s+\d+\.\s+`([^`]+)`',cat,re.M)]
funcs=[x for x in exports if x[0].islower()];miss=[x for x in funcs if x not in heads]
if miss:issues.append('catalog missing '+', '.join(miss))
else:passes.append(f'API catalog contains all {len(funcs)} public functions')

for fn in ['references_0.7.0.bib','references_0.7.0_verified.ris']:
    if not (root/'inst/references'/fn).exists():issues.append('missing '+fn)
if all((root/'inst/references'/fn).exists() for fn in ['references_0.7.0.bib','references_0.7.0_verified.ris']):passes.append('0.7.0 BibTeX and RIS files present')

needed=['README.md','NEWS.md','validation/NUMERICAL_VALIDATION_0.7.0.md','validation/REFERENCE_AUDIT_0.7.0.md','validation/WINDOWS_LOCAL_VALIDATION_0.7.0.md','validation/run_numerical_validation_0.7.0.R','vignettes/v12-bayesian-model-based-geostatistics.Rmd']
missing=[x for x in needed if not (root/x).exists()]
if missing:issues.append('missing release files '+', '.join(missing))
else:passes.append('release documentation and runtime validation files present')

newf={'prior_spec','mesh_auto','gs_bayes','gs_prior_predictive','gs_posterior_predict','gs_pp_check','gs_loo','gs_bayes_diagnostics'}
newc={'PriorSpec','MeshSpec'}
if newf<=set(exports) and newc<=set(exports):passes.append('all formal 0.7.0 API additions are exported')
else:issues.append('formal 0.7.0 API additions incomplete')

# Bayesian adapter hardening checks.
if '.gs_bayes_engine_package' in rs:passes.append('Bayesian engine labels have explicit package-name mapping')
else:issues.append('missing Bayesian engine package mapping')
if 'spTimer::spT.time' in rs and 'time.data=time_data' in rs and 'order(tt,site_key)' in rs:passes.append('spTimer adapter records explicit time.data and time-then-site ordering')
else:issues.append('spTimer adapter contract incomplete')
if re.search(r'brms::posterior_predict\([^)]*(?<!n)\bdraws\s*=',rs):issues.append('brms posterior_predict still uses deprecated/incorrect draws= argument')
else:passes.append('brms posterior_predict adapters use ndraws= rather than draws=')
if re.search(r'package_version\s*=\s*"0\.[0-6]\.0"',rs):issues.append('hard-coded historical package version remains in provenance')
else:passes.append('no hard-coded historical provenance version remains')
if 'requires_sdmTMBextra_gate' in rs and 'posterior spatial prediction' in (root/'NEWS.md').read_text(errors='ignore'):passes.append('sdmTMB common posterior spatial prediction remains explicitly gated')
else:issues.append('sdmTMB posterior prediction gate not documented/source-marked')
if '.gs_inla_fixed_matrix' in rs and 'control.fixed' in rs:passes.append('INLA adapter uses explicit fixed-effect design translation')
else:issues.append('INLA fixed-effect adapter hardening not detected')

# No inherited parent freeze manifest in descendant source.
if (root/'FREEZE_MANIFEST_0.6.0.md').exists():issues.append('inherited FREEZE_MANIFEST_0.6.0.md remains in 0.7.0 source')
else:passes.append('no inherited 0.6.0 freeze manifest remains')

# Editorial preference: no em dash in package-authored release/vignette/validation prose.
for f in [root/'README.md',root/'NEWS.md']+list((root/'vignettes').glob('*.Rmd'))+list((root/'validation').glob('*.md')):
    if '—' in f.read_text(errors='ignore'):issues.append('em dash found in '+str(f.relative_to(root)))

va=['# Vignette length audit: agriGeoStatFlow 0.7.0','',f'Integrated source: `v00-foundations-to-advanced-tutorial.Rmd` = **{base:,} words**.','', '| Vignette | Words | Integrated ratio | Policy |','|---|---:|---:|---|']
for name,n,r in ratios:va.append(f'| `{name}` | {n:,} | {100*r:.2f}% | {"PASS" if .50<=r<=.60 else "FAIL"} |')
va+=['','Policy: focused vignettes v01-v12 must contain 50-60% of the integrated vignette source word count. `v98-api-example-catalog.Rmd` is exempt because its length is determined by API coverage.','', '**Result: PASS.**' if len(ratios)==12 and all(.50<=r<=.60 for _,_,r in ratios) else '**Result: FAIL.**']
(root/'validation/VIGNETTE_LENGTH_AUDIT_0.7.0.md').write_text('\n'.join(va)+'\n')

out=['# Static validation: agriGeoStatFlow 0.7.0','', '**Environment note:** R/Rscript are not installed in the artifact-building environment. This report records static release checks only; executable R validation remains a local release gate.','', '## Checks that passed','']+[f'- PASS: {x}' for x in passes]+['','## Static issues','']+([f'- FAIL: {x}' for x in issues] if issues else ['- None detected by the static audit.'])+['','## Runtime checks still required','','- Parse all R files with R itself.','- Install into a clean library.','- Run `testthat::test_local()`.','- Run `validation/run_numerical_validation_0.7.0.R`.','- Execute the full optional-engine Bayesian gate with `AGRIGEOSTAT_VALIDATE_ALL_BAYES=1` when the engines are installed.','- Render all vignettes.','- Inspect convergence, simulation calibration, prior sensitivity, mesh sensitivity, and spatial validation rather than relying on a single fit statistic.','- Run `R CMD build` and `R CMD check --as-cran` on Windows.','',f'**Static result:** {"PASS" if not issues else "FAIL"}.']
(root/'validation/STATIC_VALIDATION_0.7.0.md').write_text('\n'.join(out)+'\n')
for x in passes:print('PASS',x)
for x in issues:print('FAIL',x)
sys.exit(1 if issues else 0)
