# agriGeoStatFlow — Validação local completa no Windows

**Cobertura:** `0.1.0` → `0.2.0` → `0.3.0` → `0.4.0` → `0.5.0` → `0.6.0`
→ `0.7.0` → `0.8.0` → `0.9.0` → `1.0.0`  
**Sistema operacional:** Windows 10/11 64-bit  
**Objetivo:** transformar cada snapshot congelado de *source candidate,
static validation PASS* em uma release **validada localmente**, com
registro explícito do ambiente, hashes, testes, gates numéricos e
`R CMD check --as-cran`.

> **Nota de nomenclatura.** Neste manual, “0.01” é interpretado como
> `0.1.0`, que é a primeira release congelada do projeto.

------------------------------------------------------------------------

## 1. Princípio da validação sequencial

As dez releases devem ser validadas **na ordem histórica**. Não valide
apenas a `1.0.0` se o objetivo é certificar a cadeia completa de
desenvolvimento. Cada release é um snapshot independente e possui seu
próprio `FREEZE_MANIFEST`, `SHA256SUMS`, suíte de testes e script
`validation/run_numerical_validation_<versão>.R`.

A sequência obrigatória é:

``` text
0.1.0  Foundations + ESDA + Variography
  ↓
0.2.0  Pre-processing + deterministic interpolation + classical kriging
  ↓
0.3.0  Sampling design + multivariate geostatistics + advanced kriging
  ↓
0.4.0  3D soil geostatistics + depth standardisation + voxel/NetCDF
  ↓
0.5.0  Spatiotemporal geostatistics
  ↓
0.6.0  Spatial resampling + simulation + bootstrap uncertainty
  ↓
0.7.0  Bayesian model-based geostatistics
  ↓
0.8.0  Geo-machine learning + residual kriging + AOA
  ↓
0.9.0  Automation + engine registry + optional Python + provenance
  ↓
1.0.0  Consolidated Scientific Release + publication/reproducibility
```

Para cada versão, aplique oito níveis de gate:

1.  **Integridade criptográfica** do snapshot congelado.
2.  **Parsing R** de todos os arquivos `R/*.R`.
3.  **Instalação limpa** da versão em biblioteca isolada.
4.  **Testes `testthat`**.
5.  **Gate numérico específico da versão**.
6.  **Renderização das vinhetas + auditoria de extensão**.
7.  **`R CMD build` + `R CMD check --as-cran`**.
8.  **Registro de certificação local**, incluindo versões dos engines e
    hashes do build local.

Uma versão só deve receber o rótulo **LOCAL NUMERICALLY VALIDATED**
quando todos os gates obrigatórios aplicáveis tiverem passado.

------------------------------------------------------------------------

# Parte I — Preparação do Windows

## 2. Ambiente recomendado em setembro de 2026

A configuração recomendada para a validação principal é:

- Windows 10 ou Windows 11, 64-bit;
- **R 4.6.1** ou versão posterior compatível;
- **Rtools45**, que é o toolchain oficial usado com R 4.5 e posteriores,
  incluindo R 4.6;
- RStudio Desktop ou terminal R/PowerShell;
- Pandoc disponível para `rmarkdown`;
- Quarto opcional, mas recomendado para validar saídas `.qmd` da
  `1.0.0`;
- Git opcional;
- Python somente para os gates opcionais da `0.9.0` e `1.0.0`.

O package declara:

``` text
Depends: R (>= 4.3.0)
```

Portanto, uma segunda bateria em R 4.3.x/4.4.x pode ser útil para
compatibilidade, mas a certificação principal deve usar um ambiente
atual e documentado.

## 3. Instalar R

Depois da instalação, abra **PowerShell** e confirme:

``` powershell
R --version
Rscript --version
where.exe R
where.exe Rscript
```

Se `R` não estiver no `PATH`, use os executáveis completos, por exemplo:

``` powershell
$R = "C:\Program Files\R\R-4.6.1\bin\R.exe"
$RS = "C:\Program Files\R\R-4.6.1\bin\Rscript.exe"
& $R --version
& $RS --version
```

## 4. Instalar e validar Rtools45

Instale Rtools no local padrão:

``` text
C:\rtools45
```

Em R:

``` r

install.packages("pkgbuild")
pkgbuild::has_build_tools(debug = TRUE)
```

Resultado obrigatório:

``` text
TRUE
```

No Prompt de Comando ou PowerShell:

``` powershell
R CMD config CC
R CMD config CXX
R CMD config FC
```

Registre essas saídas no relatório de validação.

## 5. Verificar o subsistema geoespacial

Instale o núcleo:

``` r

install.packages(c("sf", "stars", "units", "gstat"))
```

Depois:

``` r

library(sf)
sf::sf_extSoftVersion()
```

Registre pelo menos:

- GEOS;
- GDAL;
- PROJ;
- versão de `sf`;
- versão de `stars`;
- versão de `gstat`.

## 6. Estrutura de diretórios recomendada

Use um caminho curto, ASCII e sem sincronização automática por OneDrive
durante a validação:

``` text
D:\agriGeoStatFlow_validation\
├── releases\
│   ├── 0.1.0\
│   ├── 0.2.0\
│   ├── ...
│   └── 1.0.0\
├── work\
├── libraries\
├── builds\
├── checks\
├── logs\
├── reports\
└── python\
```

Crie-a:

``` powershell
$ROOT = "D:\agriGeoStatFlow_validation"
$dirs = @("releases","work","libraries","builds","checks","logs","reports","python")
foreach ($d in $dirs) {
    New-Item -ItemType Directory -Force (Join-Path $ROOT $d) | Out-Null
}
```

Copie para `releases\<versão>` os quatro artefatos de cada versão:

``` text
agriGeoStatFlow_<versão>.tar.gz
agriGeoStatFlow_<versão>.zip
FREEZE_MANIFEST_<versão>.md
SHA256SUMS_<versão>.txt
```

## 7. Não misturar bibliotecas entre releases

Crie uma biblioteca por versão:

``` text
D:\agriGeoStatFlow_validation\libraries\0.1.0
...
D:\agriGeoStatFlow_validation\libraries\1.0.0
```

Isso impede que uma dependência instalada para `0.9.0` mas não declarada
em `0.2.0` masque um erro de dependência da release antiga.

Exemplo:

``` powershell
$v = "0.3.0"
$LIB = "$ROOT\libraries\$v"
New-Item -ItemType Directory -Force $LIB | Out-Null
$env:R_LIBS_USER = $LIB
```

Em R:

``` r

.libPaths()
```

Confirme que a biblioteca isolada aparece em primeiro lugar.

------------------------------------------------------------------------

# Parte II — Integridade dos snapshots

## 8. Verificação SHA-256 obrigatória antes de extrair

Em cada pasta de release:

``` powershell
Get-FileHash .\agriGeoStatFlow_0.1.0.tar.gz -Algorithm SHA256
Get-FileHash .\agriGeoStatFlow_0.1.0.zip -Algorithm SHA256
Get-FileHash .\FREEZE_MANIFEST_0.1.0.md -Algorithm SHA256
Get-Content .\SHA256SUMS_0.1.0.txt
```

Repita para todas as versões.

### 8.1 Função PowerShell recomendada

``` powershell
function Test-SHA256File {
    param(
        [Parameter(Mandatory=$true)][string]$Directory,
        [Parameter(Mandatory=$true)][string]$SumFile
    )

    $sumPath = Join-Path $Directory $SumFile
    $ok = $true

    Get-Content $sumPath | ForEach-Object {
        if ($_ -match '^([0-9a-fA-F]{64})\s+(.+)$') {
            $expected = $Matches[1].ToLower()
            $name = $Matches[2].Trim()
            $file = Join-Path $Directory $name
            if (-not (Test-Path $file)) {
                Write-Host "MISSING  $name" -ForegroundColor Red
                $ok = $false
            } else {
                $actual = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
                if ($actual -ne $expected) {
                    Write-Host "FAIL     $name" -ForegroundColor Red
                    Write-Host " expected: $expected"
                    Write-Host " actual:   $actual"
                    $ok = $false
                } else {
                    Write-Host "PASS     $name" -ForegroundColor Green
                }
            }
        }
    }

    if (-not $ok) { throw "SHA-256 validation failed." }
}
```

Uso:

``` powershell
Test-SHA256File "$ROOT\releases\0.1.0" "SHA256SUMS_0.1.0.txt"
```

**Qualquer mismatch é bloqueador absoluto.** Não prossiga com o pacote
alterado.

## 9. Hashes congelados oficiais do projeto

| Versão | TAR.GZ SHA-256 | ZIP SHA-256 |
|----|----|----|
| 0.1.0 | `347de317ba69db3f7ad6368b2020b455bce4bd164ddfe8600d56e6e84b528df0` | `196a61857b79ce02a07e4ae0b6b9639d60660ffb831acdc735e0cd7fce1bfdfd` |
| 0.2.0 | `f5c5196b349e9dab7e8c80a60be3c59f80cebb061b72a2e180b7667217adc493` | `fe7416d155a88136e542410639654dc65ed523bd52a1c5d205ba7bfbf09d0500` |
| 0.3.0 | `a90ef6e68c369840c87325dfd737dda738ae7f3b300910360ddf360af48e7264` | `3c08577797a67fc0f45fbb00a48db32271048c531195585210ee5bb20b248119` |
| 0.4.0 | `e8aca299d8cf5cf64ea838be969ea57b1b30233a25525bf680700ff737e69c35` | `af2fa5e6dcd7f3a724d2775cc0c5233d685c01332cc8fac96ebdf7677ebf0ec0` |
| 0.5.0 | `d80165ce076412b48cb007c79d0b2a4cd376a6eae3345c1bec37ba2dc9071d24` | `0af899a39d7d3312a4d28ac1161d475fd850ac9af4d5466c03a31c7b3ccfc4cc` |
| 0.6.0 | `bb7b04b0da325bf88b010829b47618905b550735bd436e5c5f37a4edbf35b72a` | `6b80cec37f0a452db5ac52779a49196fca7589172a121ceb73245843962d8c2b` |
| 0.7.0 | `e60a345b9bbe85cd5b599cbb6ed6f8e57bf04cd0eb5ce5171753ed600bb0fa09` | `e6ee5a1da147620b9d1959098ceee40df21798ff7f0603dd18339eb76fcb0e7e` |
| 0.8.0 | `90c40f52feb394c11523c1f747f139647f68cf8852e0321c50b3d138ad42152f` | `32e4683684feaeb236ff96ffadeec282b849925b252f2c58a1ff4f42e4c0501f` |
| 0.9.0 | `9bebb6b10584cbcb5e98e53669b33a62acddd59ec4102f9934c3fe81a15e470f` | `d00601dc2a828588327c653ec1c421c6192922f8fbb6efa0acfcdb6414da4ee7` |
| 1.0.0 | `accdfb69bc95c63a140e8d0fbd4db73ac1f2594acebab470b3e2f8278b6d79dc` | `913f95e701e569eded9e23a0cec54e51803c0928779dc4ad47d9cdd18cb6d9eb` |

Não substitua esses hashes pelos hashes produzidos por `R CMD build`. Um
build local é **um novo artefato** e deve receber um checksum local
próprio.

------------------------------------------------------------------------

# Parte III — Dependências

## 10. Núcleo obrigatório para toda a série

Instale inicialmente:

``` r

install.packages(c(
  "S7", "sf", "stars", "units", "gstat", "rlang", "vctrs",
  "tibble", "ggplot2", "Matrix", "jsonlite", "digest",
  "testthat", "knitr", "rmarkdown", "sessioninfo", "pkgbuild"
))
```

Confirme:

``` r

sapply(c(
  "S7", "sf", "stars", "units", "gstat", "rlang", "vctrs",
  "tibble", "ggplot2", "Matrix", "jsonlite", "digest", "testthat"
), packageVersion)

pkgbuild::has_build_tools(debug = TRUE)
sf::sf_extSoftVersion()
R.version.string
```

## 11. Dependências incrementais por release

### 0.1.0

Para o núcleo numérico não há engine externo além de `gstat`. Para
vignettes e inspeções opcionais:

``` r

install.packages(c("deldir", "crosstalk", "plotly", "terra"))
```

### 0.2.0

``` r

install.packages(c("fields", "expint", "MASS"))
```

### 0.3.0

``` r

install.packages(c(
  "BalancedSampling", "clhs", "spsann", "spbal", "Spbsampling", "mvtnorm"
))
```

`BalancedSampling` e `clhs` são importantes para o gate completo. O
método DK permanece experimental nesta release e não deve ser promovido
a “certificado” apenas porque o smoke test passou.

### 0.4.0

``` r

install.packages(c("mpspline2", "aqp", "ncdf4"))
```

### 0.5.0

``` r

install.packages(c("sp", "spacetime", "sftime"))
```

### 0.6.0

``` r

install.packages(c("sperrorest", "CAST", "future.apply"))
```

### 0.7.0 — Bayesian

CRAN:

``` r

install.packages(c(
  "brms", "posterior", "loo", "spBayes", "spTimer", "sdmTMB",
  "tmbstan", "rstan", "coda"
))
```

INLA deve ser instalado do repositório oficial do projeto, e não
presumido como package CRAN:

``` r

install.packages(
  "INLA",
  repos = c(
    getOption("repos"),
    INLA = "https://inla.r-inla-download.org/R/stable"
  ),
  dep = TRUE
)
```

Depois registre:

``` r

packageVersion("INLA")
INLA::inla.version()
```

Para os gates Stan, confirme também:

``` r

rstan::rstan_options(auto_write = TRUE)
options(mc.cores = max(1L, parallel::detectCores() - 1L))
```

### 0.8.0 — Geo-ML

``` r

install.packages(c("ranger", "CAST", "ingredients", "DALEX", "mlr3"))
```

Os gates fundamentais são `ranger` + `CAST`; os demais são
complementares.

### 0.9.0 — Python opcional

O gate R-native **não requer Python**. Somente depois dele passar:

``` r

install.packages("reticulate")
```

O próprio package oferece:

``` r

gs_py_status()
gs_py_install(
  envname = "r-agrigeostatflow",
  method = "virtualenv",
  packages = c(
    "numpy", "pykrige", "gstools", "scikit-gstat", "gstatsim", "pymc"
  )
)
```

Reinicie a sessão R após alterar o ambiente Python.

### 1.0.0 — comunicação/reprodutibilidade

``` r

install.packages(c("flextable", "quarto"))
```

`quarto` é opcional para o package, mas o **Quarto CLI** deve existir se
a renderização `.qmd` também fizer parte da certificação.

------------------------------------------------------------------------

# Parte IV — Procedimento padrão aplicado a cada versão

## 12. Passo A — iniciar log/transcript

``` powershell
$v = "0.1.0"
$ROOT = "D:\agriGeoStatFlow_validation"
$LOG = "$ROOT\logs\validation_$v.txt"
Start-Transcript -Path $LOG -Force
```

Ao terminar:

``` powershell
Stop-Transcript
```

## 13. Passo B — verificar hashes

``` powershell
Set-Location "$ROOT\releases\$v"
Test-SHA256File "." "SHA256SUMS_$v.txt"
```

Resultado esperado: três `PASS` para TAR.GZ, ZIP e manifesto.

## 14. Passo C — extrair o snapshot congelado

``` powershell
$WORK = "$ROOT\work\$v"
Remove-Item $WORK -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $WORK | Out-Null

tar -xzf ".\agriGeoStatFlow_$v.tar.gz" -C $WORK
$SRC = "$WORK\agriGeoStatFlow"
Set-Location $SRC
```

Confirme a versão:

``` powershell
Select-String -Path .\DESCRIPTION -Pattern '^Version:'
```

Em R:

``` r

d <- read.dcf("DESCRIPTION")
print(d[, c("Package", "Version")])
```

A versão deve coincidir **exatamente** com `$v`.

## 15. Passo D — parsing R

``` powershell
Rscript -e "fs <- list.files('R', pattern='[.]R$', full.names=TRUE); invisible(lapply(fs, parse)); cat('R_PARSE: PASS -', length(fs), 'files\n')"
```

Qualquer erro de parser é bloqueador.

## 16. Passo E — instalar em biblioteca isolada

``` powershell
$LIB = "$ROOT\libraries\$v"
Remove-Item $LIB -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $LIB | Out-Null
$env:R_LIBS_USER = $LIB

R CMD INSTALL --preclean --clean -l "$LIB" "$ROOT\releases\$v\agriGeoStatFlow_$v.tar.gz"
```

Teste:

``` powershell
Rscript -e ".libPaths(c('$($LIB -replace '\\','/')', .libPaths())); library(agriGeoStatFlow); stopifnot(as.character(packageVersion('agriGeoStatFlow'))=='$v'); cat('INSTALL_LOAD: PASS\n')"
```

## 17. Passo F — `testthat`

Execute a suíte **a partir do source extraído**:

``` powershell
Rscript -e "testthat::test_local('$($SRC -replace '\\','/')', reporter='summary', stop_on_failure=TRUE)"
```

Regras:

- `FAIL`: bloqueador;
- `ERROR`: bloqueador;
- `WARNING` inesperado: investigar;
- `SKIP` por engine opcional ausente: permitido apenas se o módulo não
  estiver sendo certificado;
- nunca transformar um `SKIP` em `PASS` no relatório.

## 18. Passo G — gate numérico

``` powershell
Rscript ".\validation\run_numerical_validation_$v.R"
```

A mensagem final deve corresponder à versão. Exemplos:

``` text
NUMERICAL_VALIDATION_0.1.0: PASS
ALL NUMERICAL CONTRACTS PASSED                       # 0.2.0
ALL 0.3.0 NUMERICAL CONTRACTS PASSED
ALL 0.4.0 NUMERICAL CONTRACTS PASSED
All executable 0.5.0 numerical contracts passed.
NUMERICAL VALIDATION 0.6.0: PASS
NUMERICAL VALIDATION 0.7.0: PASS ...
NUMERICAL VALIDATION 0.8.0: PASS CORE
NUMERICAL VALIDATION 0.9.0: PASS MANDATORY AVAILABLE GATES
NUMERICAL VALIDATION 1.0.0: PASS MANDATORY COMMUNICATION/REPRESENTATIVE GATES
```

Os detalhes científicos específicos de cada versão são descritos na
Parte V deste manual.

## 19. Passo H — vinhetas

Primeiro audite a proporção de extensão:

``` powershell
if (Test-Path .\tools\check_vignette_lengths.R) {
    Rscript .\tools\check_vignette_lengths.R
}
```

Depois renderize:

``` powershell
Rscript -e "fs <- list.files('vignettes', pattern='[.]Rmd$', full.names=TRUE); for (f in fs) { message('Rendering: ', f); rmarkdown::render(f, quiet=FALSE, clean=TRUE) }; cat('VIGNETTES: PASS\n')"
```

Inspecione manualmente:

- equações;
- tabelas;
- figuras;
- mensagens de engine;
- referências;
- código que deve permanecer `eval = FALSE`;
- eventuais warnings de métodos avançados;
- clareza das distinções entre SE, bootstrap, posterior e QRF.

## 20. Passo I — `R CMD build`

Não altere o snapshot congelado. Construa um artefato local novo:

``` powershell
Set-Location (Split-Path $SRC -Parent)
R CMD build .\agriGeoStatFlow
```

O resultado deve ser `agriGeoStatFlow_<versão>.tar.gz`.

Copie-o para:

``` text
D:\agriGeoStatFlow_validation\builds\<versão>\
```

Gere um **novo** hash:

``` powershell
Get-FileHash .\agriGeoStatFlow_$v.tar.gz -Algorithm SHA256
```

Registre-o como **LOCAL_BUILD_SHA256**, não como freeze hash.

## 21. Passo J — `R CMD check --as-cran`

``` powershell
$CHECKDIR = "$ROOT\checks\$v"
New-Item -ItemType Directory -Force $CHECKDIR | Out-Null
Set-Location $CHECKDIR
R CMD check "$ROOT\builds\$v\agriGeoStatFlow_$v.tar.gz" --as-cran
```

O alvo ideal é:

``` text
Status: OK
```

Se houver NOTE/WARNING, classifique cada item:

1.  erro real do package;
2.  limitação de serviço/rede;
3.  optional Suggests não instalado;
4.  aviso de ambiente Windows;
5.  questão de documentação;
6.  problema científico/numérico.

Nenhum ERROR é aceitável para certificação.

### 21.1 Check R-native sem forçar Suggests opcionais

Para diagnosticar o núcleo antes do check completo:

``` powershell
$env:_R_CHECK_FORCE_SUGGESTS_ = "false"
R CMD check "$ROOT\builds\$v\agriGeoStatFlow_$v.tar.gz" --as-cran
Remove-Item Env:_R_CHECK_FORCE_SUGGESTS_ -ErrorAction SilentlyContinue
```

Para a certificação completa do módulo escolhido, instale os Suggests
correspondentes e repita sem essa variável.

## 22. Passo K — salvar session info e engines

``` powershell
Rscript -e "sessionInfo(); if(requireNamespace('sessioninfo',quietly=TRUE)) sessioninfo::session_info(); if(requireNamespace('sf',quietly=TRUE)) print(sf::sf_extSoftVersion())" > "$ROOT\reports\session_$v.txt"
```

## 23. Passo L — certificado local da versão

Crie `reports\LOCAL_VALIDATION_<versão>.md` contendo:

``` text
Version:
Date/time:
Windows edition/build:
CPU/RAM:
R version:
Rtools version/toolchain:
GDAL/GEOS/PROJ:
Frozen TAR SHA-256 verified: PASS/FAIL
Frozen ZIP SHA-256 verified: PASS/FAIL
Manifest SHA-256 verified: PASS/FAIL
R parse: PASS/FAIL
Install/load: PASS/FAIL
testthat: PASS/FAIL + skips
Numerical gate: PASS/FAIL
Vignette length audit: PASS/FAIL
Vignette render: PASS/FAIL
R CMD build: PASS/FAIL
R CMD check --as-cran: OK / notes / warnings / errors
Optional engines certified:
Optional engines skipped:
Local build SHA-256:
Final classification:
```

Classificação sugerida:

``` text
LOCAL_VALIDATED_CORE
LOCAL_VALIDATED_FULL
LOCAL_VALIDATED_WITH_OPTIONAL_SKIPS
FAILED
```

------------------------------------------------------------------------

# Parte V — Gates científicos por versão

## 24. Versão 0.1.0 — Foundations + ESDA + Variography

### Dependências essenciais

`S7`, `sf`, `stars`, `units`, `gstat`.

### Gates numéricos obrigatórios

1.  variograma empírico contra
    [`gstat::variogram()`](https://r-spatial.github.io/gstat/reference/variogram.html);
2.  retenção do modelo variográfico ajustado;
3.  ordinary kriging contra
    [`gstat::krige()`](https://r-spatial.github.io/gstat/reference/krige.html);
4.  SE como `sqrt(var1.var)`;
5.  LOOCV contra
    [`gstat::krige.cv()`](https://r-spatial.github.io/gstat/reference/krige.cv.html);
6.  IDW;
7.  workflow integrado `data → variogram → fit → CV → prediction`.

Execute:

``` powershell
Rscript .\validation\run_numerical_validation_0.1.0.R
```

Resultado obrigatório:

``` text
NUMERICAL_VALIDATION_0.1.0: PASS
```

### Smoke adicional

``` r

library(agriGeoStatFlow)
s <- gs_data("agri_soil_grid", "pH", coords = c("x", "y"), crs = 31985)
e <- gs_variogram(s, "pH")
vf <- gs_fit_variogram(vgm_spec("Sph"), e)
f <- gs_fit(gs_spec(s, "pH", variogram = vf, method = "ok"))
cv <- gs_cv(f)
print(cv@metrics)
```

------------------------------------------------------------------------

## 25. Versão 0.2.0 — preprocessing + deterministic + classical kriging

Além dos gates herdados da 0.1.0, certifique:

1.  round-trip de transformação;
2.  Box-Cox/log sem adição silenciosa de constante;
3.  declustering sem exclusão oculta de observações;
4.  detrending com tendência e resíduo separados;
5.  IDW;
6.  polynomial interpolation;
7.  RBF nativo e/ou `fields`;
8.  SK exigindo média conhecida;
9.  UK exigindo covariáveis na predição;
10. block kriging com suporte explícito;
11. holdout refit sem leakage;
12. LOOCV equivalente ao `gstat`.

``` powershell
Rscript .\validation\run_numerical_validation_0.2.0.R
```

Final esperado:

``` text
ALL NUMERICAL CONTRACTS PASSED
```

------------------------------------------------------------------------

## 26. Versão 0.3.0 — sampling + multivariate + advanced kriging

### Dependências importantes

``` r

install.packages(c("BalancedSampling", "clhs", "spsann", "mvtnorm"))
```

### Gates

1.  probabilidades de inclusão;
2.  design espacialmente balanceado via `BalancedSampling::lpm2()`;
3.  cLHS;
4.  adapter simulated annealing quando instalado;
5.  cross-variogram;
6.  LMC e matrizes positive-semidefinite;
7.  cokriging;
8.  indicator kriging com probabilidades em `[0,1]`;
9.  monotonicidade das probabilidades cumulativas por limiar;
10. probability kriging;
11. `GeoStatDesign@inference` coerente com
    design-based/calibration/geometric.

``` powershell
Rscript .\validation\run_numerical_validation_0.3.0.R
```

### DK

O gate contém identidades de Hermite e smoke test, mas a própria release
declara que **disjunctive kriging permanece experimental** até validação
independente de truncamento e caso de referência externo. Portanto,
registre:

``` text
DK: experimental gate passed / not promoted to certified production method
```

------------------------------------------------------------------------

## 27. Versão 0.4.0 — 3D soil geostatistics

### Dependências

``` r

install.packages(c("mpspline2", "aqp", "ncdf4"))
```

### Gates obrigatórios

1.  profundidade positiva para baixo convertida corretamente para
    geometria interna;
2.  unidades verticais explícitas;
3.  rejeição de CRS geográfico para full-3D;
4.  CRS horizontal em metros;
5.  [`dirs_3d()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
6.  anisotropia 3D e gate do terceiro ângulo;
7.  depth standardisation;
8.  voxel prediction;
9.  horizontal slice;
10. vertical section;
11. NetCDF round-trip;
12. atributo CF `positive = "down"`;
13. unidade `z` preservada;
14. `Conventions = "CF-1.8"`;
15. metadata da versão.

``` powershell
Rscript .\validation\run_numerical_validation_0.4.0.R
```

Final esperado:

``` text
ALL 0.4.0 NUMERICAL CONTRACTS PASSED
```

------------------------------------------------------------------------

## 28. Versão 0.5.0 — spatiotemporal geostatistics

### Dependências

``` r

install.packages(c("sp", "spacetime", "sftime"))
```

### Gates

1.  unidade temporal obrigatória;
2.  conversão temporal;
3.  ausência de duplicatas x-y-time;
4.  [`gs_variogram_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
    contra
    [`gstat::variogramST()`](https://r-spatial.github.io/gstat/reference/variogramST.html);
5.  famílias separable/product-sum/metric/sum-metric/simple-sum-metric;
6.  [`gs_fit_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
    contra
    [`gstat::fit.StVariogram()`](https://r-spatial.github.io/gstat/reference/fit.StVariogram.html);
7.  [`gs_predict_st()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
    contra
    [`gstat::krigeST()`](https://r-spatial.github.io/gstat/reference/krigeST.html);
8.  grade `x × y × t`;
9.  preservação de `stAni`;
10. distinção interpolação versus extrapolação temporal.

``` powershell
Rscript .\validation\run_numerical_validation_0.5.0.R
```

------------------------------------------------------------------------

## 29. Versão 0.6.0 — spatial resampling + simulation + uncertainty

### Dependências

``` r

install.packages(c("sperrorest", "CAST", "future.apply"))
```

### Gates

1.  [`spcv_blocks()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
2.  [`spcv_kmeans()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
3.  [`spcv_buffer()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
4.  [`spcv_ltlo()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
5.  refit por fold em
    [`gs_cv()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md);
6.  seed reproduzível;
7.  exclusão correta por buffer;
8.  simulação condicional;
9.  simulação incondicional no escopo certificado;
10. covariance-refit variogram bootstrap;
11. full parametric bootstrap;
12. delete-block refits;
13. intervalos derivados da fonte correta;
14. coverage identity;
15. distinção entre kriging SE, simulation e bootstrap uncertainty.

``` powershell
Rscript .\validation\run_numerical_validation_0.6.0.R
```

Resultado obrigatório:

``` text
NUMERICAL VALIDATION 0.6.0: PASS
```

------------------------------------------------------------------------

## 30. Versão 0.7.0 — Bayesian model-based geostatistics

Esta é a primeira versão que deve ser validada em **dois níveis**.

### 30.1 Core gate

Sem obrigar todos os engines Bayesian:

``` powershell
Rscript .\validation\run_numerical_validation_0.7.0.R
```

Pode terminar como:

``` text
NUMERICAL VALIDATION 0.7.0: PASS CORE; OPTIONAL BAYES ENGINES MAY BE SKIPPED
```

Isso certifica o core, **não** todos os engines.

### 30.2 Full Bayesian gate

No PowerShell:

``` powershell
$env:AGRIGEOSTAT_VALIDATE_ALL_BAYES = "1"
Rscript .\validation\run_numerical_validation_0.7.0.R
Remove-Item Env:AGRIGEOSTAT_VALIDATE_ALL_BAYES
```

Instale previamente os engines que deseja certificar.

### 30.3 INLA-SPDE

Registre:

``` r

packageVersion("INLA")
INLA::inla.version()
```

Valide:

- mesh;
- priors;
- latent field;
- posterior response mean;
- CPO/WAIC/DIC quando aplicáveis;
- mesh sensitivity;
- prior sensitivity.

### 30.4 brms/HSGP

Registre:

``` r

packageVersion("brms")
packageVersion("posterior")
packageVersion("loo")
```

Inspecione:

- divergences;
- treedepth;
- R-hat;
- bulk ESS;
- tail ESS;
- prior predictive;
- posterior predictive;
- PSIS-LOO e Pareto-k quando aplicável.

Não reduza chains/iterations apenas para “fazer passar”.

### 30.5 spBayes

Validar Gaussian GP MCMC e posterior prediction.

### 30.6 spTimer

Use painel completo site × time e confirme:

- ordenação por tempo e depois local;
- `spT.time()`;
- `time.data`;
- número correto de coordenadas únicas;
- rejeição de painel incompleto no adapter comum.

### 30.7 sdmTMB + tmbstan

O fitting Bayes/NUTS pode ser certificado, mas
[`gs_posterior_predict()`](https://wep69.github.io/agriGeoStatFlow/reference/agriGeoStatFlow-api.md)
deve permanecer bloqueado onde a release o declara ainda não validado.
**Não remova o gate para forçar uma predição.**

### 30.8 Calibração científica

Para artigo/publicação, além do smoke gate execute simulação congelada
avaliando:

- bias de efeitos fixos;
- recuperação de range/sigma;
- cobertura do latent field;
- cobertura preditiva;
- calibração binária;
- prior sensitivity;
- mesh sensitivity;
- spatial holdout.

------------------------------------------------------------------------

## 31. Versão 0.8.0 — Geo-Machine Learning

### Dependências

``` r

install.packages(c("ranger", "CAST"))
```

### Gates

1.  identidade do `MLSpec` e fit `ranger`;
2.  QRF quantiles contra `ranger` direto;
3.  identidade dos folds espaciais;
4.  tuning sob os mesmos folds;
5.  cross-fitted residuals;
6.  additivity do residual kriging;
7.  `CAST` DI/AOA;
8.  explanation summaries;
9.  reproducibilidade;
10. `gs_cv(fit, scheme="stored")` idêntico ao CV armazenado;
11. spatial refit CV para nova specification.

``` powershell
Rscript .\validation\run_numerical_validation_0.8.0.R
```

### Gates científicos adicionais

Execute sensibilidade a diferentes partitions, calibração dos quantis
QRF e inspeção da AOA antes de usar os resultados em publicação.

------------------------------------------------------------------------

## 32. Versão 0.9.0 — Automation + Python opcional + provenance

### 32.1 Primeiro, certifique sem Python

Não instale/ative Python nesta etapa.

``` r

library(agriGeoStatFlow)
geostat_engines(python = FALSE)
gs_capabilities()
```

Carregar o package **não pode**:

- procurar interpretador Python;
- criar ambiente Python;
- instalar módulos;
- falhar porque `reticulate` não existe.

### 32.2 Gate obrigatório

``` powershell
Rscript .\validation\run_numerical_validation_0.9.0.R
```

Deve validar:

1.  enumeração determinística de candidatos;
2.  pruning semantics;
3.  common validation design;
4.  ranking determinístico;
5.  Pareto;
6.  operação Python-free;
7.  provenance determinístico;
8.  registry.

### 32.3 Leakage

Confirme que NST e Box-Cox com parâmetro estimado são podados do
automated CV enquanto não houver refit fold-local completo.

### 32.4 Python opcional

Depois do core PASS:

``` r

install.packages("reticulate")
library(agriGeoStatFlow)
gs_py_status()

gs_py_install(
  envname = "r-agrigeostatflow",
  method = "virtualenv",
  packages = c("numpy", "pykrige", "gstools", "scikit-gstat", "gstatsim", "pymc")
)
```

Reinicie R e registre:

``` r

reticulate::py_config()
gs_py_status()
```

### 32.5 Round-trip

Rode novamente o gate. O contrato R → NumPy → R exige:

``` text
max absolute error < 1e-10
```

### 32.6 PyKrige adapter

O teste verifica o wrapper contra uma chamada direta ao **mesmo
PyKrige** com argumentos equivalentes. Isso não deve ser descrito como
equivalência universal `gstat == PyKrige`.

------------------------------------------------------------------------

## 33. Versão 1.0.0 — Consolidated Scientific Release

A 1.0.0 deve validar **todo o contrato final** e, além disso, provar que
a camada de publicação não altera resultados.

### 33.1 API freeze

Do source:

``` r

src <- "D:/agriGeoStatFlow_validation/work/1.0.0/agriGeoStatFlow"
rfiles <- list.files(file.path(src, "R"), pattern = "[.]R$", full.names = TRUE)
stopifnot(length(rfiles) == 101L)
for (f in rfiles) parse(f)
```

Valide as contagens documentadas no
`validation/API_FREEZE_AUDIT_1.0.0.md`:

``` text
100 public functions
39 S7 classes
139 exports
101 R files
```

### 33.2 Python-free gate

Obrigatório mesmo que você pretenda validar Python depois:

``` r

library(agriGeoStatFlow)
gs_capabilities()
geostat_engines(python = FALSE)
gs_tour("soil_mapping")
```

### 33.3 Gate numérico final

``` powershell
Rscript .\validation\run_numerical_validation_1.0.0.R
```

Resultado esperado:

``` text
NUMERICAL VALIDATION 1.0.0: PASS MANDATORY COMMUNICATION/REPRESENTATIVE GATES
```

### 33.4 No-hidden-refit

Teste que:

- [`gs_table()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_table.md)
  não altera o objeto;
- [`gs_plot()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_plot.md)
  não altera valores autoritativos;
- [`gs_report()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_report.md)
  apenas produz fonte de relatório;
- [`gs_reproducibility_bundle()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_reproducibility_bundle.md)
  não refaz modelos;
- [`gs_tour()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_tour.md)
  é determinístico com seed congelada.

### 33.5 Bundle privacy

Por padrão:

``` r

gs_reproducibility_bundle(fit, path = tempfile())
```

não deve incluir dados brutos.

Somente:

``` r

include_data = TRUE
```

pode autorizar essa inclusão.

Recalcule independentemente todos os hashes internos do bundle com:

``` r

digest::digest(file = arquivo, algo = "sha256", serialize = FALSE)
```

ou PowerShell:

``` powershell
Get-FileHash arquivo -Algorithm SHA256
```

### 33.6 Reexecutar protocolos especializados usados na publicação

Se um artigo utilizar apenas OK + Geo-ML, não é necessário afirmar que
INLA e PyMC foram certificados naquela máquina. Certifique e registre
exatamente os módulos realmente executados.

Se o objetivo for declarar **FULL 1.0.0 ALL-ENGINE CERTIFICATION**,
então execute também os gates 0.3–0.9 correspondentes aos engines
opcionais.

------------------------------------------------------------------------

# Parte VI — Validação das vinhetas

## 34. Regra editorial

A vinheta integradora é a referência de 100%. Cada vinheta temática deve
permanecer entre **50% e 60%** da extensão da integradora segundo o
contador do projeto.

Não use apenas `wc -w` para substituir o checker congelado se
`tools/check_vignette_lengths.R` estiver disponível.

## 35. Renderização limpa

Antes de renderizar:

``` r

unlink(list.files("vignettes", pattern = "\\.(html|md)$", full.names = TRUE))
```

Depois:

``` r

fs <- list.files("vignettes", pattern = "[.]Rmd$", full.names = TRUE)
for (f in fs) {
  message("Rendering ", f)
  rmarkdown::render(f, quiet = FALSE, clean = TRUE)
}
```

Para a `1.0.0`, se desejar certificar também `.qmd`, confirme:

``` powershell
quarto --version
```

## 36. O que inspecionar visualmente

Em especial:

- mapas sem CRS incorreto;
- eixos de profundidade corretamente orientados;
- unidades verticais;
- tempo e `stAni` explícitos;
- probabilidades IK/PK em `[0,1]`;
- diferenciação entre predição e uncertainty;
- intervalos Bayesianos identificados como
  posterior/credible/predictive;
- QRF não descrito como kriging SE;
- AOA distinta de uncertainty;
- automação descrita como busca auditável, não “melhor modelo
  universal”.

------------------------------------------------------------------------

# Parte VII — Verificação das referências

## 37. Conferência bibliográfica local

Cada versão possui:

``` text
validation/REFERENCE_AUDIT_<versão>.md
inst/references/references_<versão>.bib
inst/references/references_<versão>_verified.ris
```

Quando presentes, compare:

- autores;
- ano;
- título;
- periódico;
- volume/número;
- páginas/article number;
- DOI;
- versão de software, quando o item é package/software.

**Não misture versão atual do software com metadata histórica do
artigo.**

Para a validação local, registre se a auditoria congelada foi apenas
revisada ou se foi novamente verificada on-line.

------------------------------------------------------------------------

# Parte VIII — Protocolo de logs e reprodutibilidade

## 38. Variáveis que devem ser congeladas no relatório

``` r

Sys.info()
R.version
sessionInfo()
parallel::detectCores()
sf::sf_extSoftVersion()
```

Quando aplicável:

``` r

INLA::inla.version()
rstan::rstan_version()
reticulate::py_config()
gs_py_status()
```

## 39. Seeds

Não substitua arbitrariamente os seeds congelados dos testes. O pacote
utiliza seeds didáticos e de validação fixos. Se executar uma bateria
adicional com outras seeds, registre-a como **supplementary
validation**, não como substituta do gate oficial.

## 40. Locale e timezone

Para máxima reprodutibilidade:

``` r

Sys.setenv(TZ = "UTC")
Sys.setlocale("LC_NUMERIC", "C")
```

Não force `LC_ALL = C` se isso quebrar UTF-8 da documentação. Registre a
locale real com:

``` r

Sys.getlocale()
```

------------------------------------------------------------------------

# Parte IX — Automação prática

## 41. Script PowerShell fornecido

O bundle acompanha:

``` text
validate_agriGeoStatFlow_all_versions_windows.ps1
```

Ele automatiza:

- criação das pastas;
- verificação SHA-256;
- extração;
- parsing;
- instalação isolada;
- `testthat`;
- gate numérico;
- renderização opcional;
- `R CMD build`;
- `R CMD check --as-cran` opcional;
- captura de logs.

Ele **não** substitui os gates científicos manuais de Bayes,
calibration, AOA, DK experimental ou interpretação de NOTE/WARNING.

Exemplo:

``` powershell
Set-ExecutionPolicy -Scope Process Bypass
.\validate_agriGeoStatFlow_all_versions_windows.ps1 `
  -Root "D:\agriGeoStatFlow_validation" `
  -FromVersion "0.1.0" `
  -ToVersion "1.0.0" `
  -RenderVignettes `
  -RunAsCran
```

Para primeiro teste mais conservador:

``` powershell
.\validate_agriGeoStatFlow_all_versions_windows.ps1 `
  -Root "D:\agriGeoStatFlow_validation" `
  -FromVersion "0.1.0" `
  -ToVersion "0.6.0"
```

------------------------------------------------------------------------

# Parte X — Matriz de aceitação

## 42. Critério mínimo por versão

| Versão | Gate numérico | Engines opcionais necessários para core | Observação crítica |
|----|----|----|----|
| 0.1.0 | obrigatório | nenhum além de gstat | equivalência básica |
| 0.2.0 | obrigatório | fields opcional para rota específica | leakage de preprocessing |
| 0.3.0 | obrigatório | BalancedSampling/clhs para gate completo | DK continua experimental |
| 0.4.0 | obrigatório | mpspline2/ncdf4 | 3D + NetCDF |
| 0.5.0 | obrigatório | spacetime/sftime | unidade temporal obrigatória |
| 0.6.0 | obrigatório | sperrorest/CAST conforme gate | distinguir fontes de incerteza |
| 0.7.0 | core obrigatório; full por engine | INLA/brms/spBayes/spTimer/sdmTMB | MCMC/INLA não são equivalentes |
| 0.8.0 | obrigatório | ranger/CAST | spatial CV, QRF, AOA |
| 0.9.0 | R-native obrigatório; Python opcional | reticulate/Python apenas se certificado | package deve funcionar sem Python |
| 1.0.0 | obrigatório | depende dos módulos a certificar | API freeze + no-hidden-refit |

## 43. Classificação final recomendada

### `LOCAL_VALIDATED_CORE`

Todos os gates R-native obrigatórios passaram, mas engines opcionais não
foram todos instalados.

### `LOCAL_VALIDATED_FULL`

Todos os gates obrigatórios e todos os engines declarados no escopo da
certificação passaram.

### `LOCAL_VALIDATED_WITH_OPTIONAL_SKIPS`

O core passou e existem SKIPs documentados para engines opcionais. Use
essa classificação apenas se os módulos omitidos não forem usados
cientificamente.

### `FAILED`

Qualquer um destes casos:

- hash congelado divergente;
- parser error;
- install/load error;
- testthat failure;
- numerical gate failure;
- `R CMD check` ERROR;
- alteração silenciosa de resultados;
- provenance inconsistente;
- leakage confirmado.

------------------------------------------------------------------------

# Parte XI — Checklist final 0.1.0 → 1.0.0

## 44. Checklist mestre

Para **cada** versão:

SHA-256 TAR.GZ confere.

SHA-256 ZIP confere.

SHA-256 manifesto confere.

`DESCRIPTION` possui a versão correta.

todos os `R/*.R` fazem parse.

instalação em library limpa passa.

package carrega.

`testthat` passa.

gate numérico passa.

SKIPs opcionais são documentados.

vinhetas respeitam a política 50–60%.

vinhetas renderizam.

datasets congelados carregam.

engines usados têm versão registrada.

GDAL/GEOS/PROJ registrados.

`R CMD build` passa.

build local recebe SHA-256 próprio.

`R CMD check --as-cran` não possui ERROR.

NOTE/WARNING foram classificados.

relatório `LOCAL_VALIDATION_<versão>.md` foi salvo.

Para **1.0.0**, adicionalmente:

API = exatamente 100 funções públicas.

39 classes S7.

139 exports.

101 arquivos R.

Python-free gate passa.

[`gs_table()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_table.md)
preserva valores.

[`gs_plot()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_plot.md)
não altera o objeto.

[`gs_report()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_report.md)
não refaz modelos.

bundle não inclui dados por default.

checksums internos do bundle conferem.

[`gs_tour()`](https://wep69.github.io/agriGeoStatFlow/reference/gs_tour.md)
é determinístico sob seed fixa.

os módulos usados em manuscritos passaram seus gates especializados.

------------------------------------------------------------------------

# Parte XII — Ordem operacional recomendada

## 45. Sessão 1 — infraestrutura

1.  Instalar R.
2.  Instalar Rtools.
3.  Validar toolchain.
4.  Criar diretórios.
5.  Copiar releases.
6.  Verificar os 30 hashes congelados: 10 TAR.GZ + 10 ZIP + 10
    manifestos.

## 46. Sessão 2 — 0.1.0 a 0.3.0

Validar em sequência:

``` text
0.1.0 → 0.2.0 → 0.3.0
```

Não prosseguir se algum gate herdado falhar sem explicação.

## 47. Sessão 3 — 0.4.0 a 0.6.0

``` text
0.4.0 → 0.5.0 → 0.6.0
```

Concentrar atenção em:

- unidades/CRS 3D;
- NetCDF;
- tempo/stAni;
- spatial CV;
- simulation/bootstrap uncertainty.

## 48. Sessão 4 — 0.7.0

Execute primeiro core, depois engines Bayes um a um. Não instale/depure
todos simultaneamente se surgir erro de compilação. Registre versão e
resultado por backend.

## 49. Sessão 5 — 0.8.0

Validar `ranger`, QRF, residual kriging, spatial CV e AOA.

## 50. Sessão 6 — 0.9.0

1.  Python-free gate.
2.  Automação/ranking/provenance.
3.  Somente então Python opcional.

## 51. Sessão 7 — 1.0.0

1.  API freeze.
2.  full testthat.
3.  numerical final gate.
4.  publication layer.
5.  reproducibility bundle.
6.  vignettes.
7.  `R CMD check --as-cran`.
8.  certificado final.

------------------------------------------------------------------------

# Parte XIII — Modelo do certificado final

## 52. `AGRI_GEOSTATFLOW_WINDOWS_CERTIFICATION.md`

``` markdown
# agriGeoStatFlow Windows Local Certification

Date:
Machine:
Windows:
R:
Rtools:
CPU/RAM:
GDAL:
GEOS:
PROJ:

## Release results

| Version | Hash | Parse | Install | testthat | Numeric | Vignettes | R CMD check | Status |
|---|---|---|---|---|---|---|---|---|
| 0.1.0 | PASS | PASS | PASS | PASS | PASS | PASS | OK | VALIDATED |
| 0.2.0 | ... |
| ... | ... |
| 1.0.0 | ... |

## Optional engines

### Bayesian
INLA:
brms:
spBayes:
spTimer:
sdmTMB+tmbstan:

### Geo-ML
ranger:
CAST:

### Python
Python:
reticulate:
GSTools:
PyKrige:
SciKit-GStat:
GStatSim:
PyMC:

## Exceptions / skips

...

## Final classification

LOCAL_VALIDATED_FULL / LOCAL_VALIDATED_CORE / FAILED
```

Esse arquivo deve ser mantido junto do bundle final de validação e dos
logs brutos.

------------------------------------------------------------------------

# Conclusão

A validação local completa do `agriGeoStatFlow` não consiste apenas em
instalar a `1.0.0`. O procedimento correto reconstrói a evidência de
cada incremento científico, desde a equivalência direta com `gstat` na
`0.1.0`, passando por amostragem, 3D, espaço-tempo, simulação, Bayes,
Geo-ML e interoperabilidade, até provar na `1.0.0` que a camada de
publicação e reprodutibilidade não altera os objetos numéricos
autoritativos.

O resultado final deve ser uma cadeia documental em que, para cada
release, seja possível responder objetivamente:

1.  **O arquivo validado é exatamente o snapshot congelado?**
2.  **O código faz parse e instala em uma biblioteca limpa?**
3.  **Os testes unitários passam?**
4.  **Os resultados coincidem com os engines/referências definidos pelo
    contrato?**
5.  **As extensões científicas específicas daquela versão passaram seus
    próprios gates?**
6.  **As vinhetas renderizam e preservam o contrato pedagógico?**
7.  **O package passa pelo check CRAN-style no Windows?**
8.  **O ambiente, versões, skips e hashes foram registrados de forma
    reproduzível?**

Somente quando essas respostas estiverem documentadas é apropriado
promover o snapshot de *source candidate* para **release localmente
validada**.
