# GOAL — agriGeoStatFlow 1.0.0 → https://wep69.github.io/agriGeoStatFlow/

**Versão de origem:** `1.0.0` (snapshot congelado static-PASS,
2026-09-01)  
**TAR fonte congelado:** `agriGeoStatFlow_1.0.0.tar.gz` (507777 bytes,
em `D:\Walter\R\Pacotes_criados\agriGeoStatFlow\`)  
**ZIP congelado:** `agriGeoStatFlow_1.0.0.zip` (670940 bytes)  
**Regra de trabalho:** **somente pasta de origem**
`D:\Walter\R\Pacotes_criados\agriGeoStatFlow\` + subfolders internos.
Nenhum arquivo fora dela será criado (exceto biblioteca R temporária
isolada e temp de build).  
**Repo:** privado `wep69/agriGeoStatFlow` → GitHub Pages via `gh-pages`
branch (pkgdown) → publicado em
`https://wep69.github.io/agriGeoStatFlow/`. O domínio
`https://wep69.github.io/` é o user site; o pacote publica como subpath.

------------------------------------------------------------------------

## Done = VALIDATED + PUBLICADO

`DONE` só é alcançado quando:

1.  Snapshot congelado 1.0.0 validado localmente no Windows (8 gates do
    manual `agriGeoStatFlow_WINDOWS_LOCAL_VALIDATION_0.1.0_to_1.0.0.md`
    Parte III-VII);
2.  `R CMD check --as-cran` = 0 ERRORs, 0 WARNINGs (NOTEs classificadas,
    `New submission` aceitável);
3.  Repo privado criado em `github.com/wep69/agriGeoStatFlow`, push com
    histórico limpo, `git status` limpo, detritos excluídos;
4.  CI `R-CMD-check` (pak + matriz 4 jobs, 1 com vignettes) verde;
5.  Site pkgdown publicado via `gh-pages` e acessível em
    `https://wep69.github.io/agriGeoStatFlow/` com vinhetas, referência,
    README, NEWS;
6.  Artefatos finais registrados: **versão atualizada**, **localização
    do TAR fonte reconstruído**, hashes SHA-256, `session_info`,
    `LOCAL_VALIDATION_1.0.0.md`.

------------------------------------------------------------------------

## Etapa 0 — Diagnóstico de origem (este arquivo)

Ler `agriGeoStatFlow_WINDOWS_LOCAL_VALIDATION_0.1.0_to_1.0.0.md` +
`GUIA_COMPLEMENTAR.md`

Confirmar TAR/ZIP/autor/Rtools/sf/GDAL

Verificar gh auth, git, R 4.6.0 + Rtools45

## Etapa 1 — Estrutura de subfolders na origem

Criar dentro de `D:\Walter\R\Pacotes_criados\agriGeoStatFlow\`:

    _validation/
      releases/1.0.0/      # cópias do snapshot congelado + SHA256SUMS
      work/1.0.0/          # extração agriGeoStatFlow/
      libraries/1.0.0/     # lib isolada (concatenada com D:/RLibrary se necessário)
      builds/1.0.0/        # R CMD build output
      checks/1.0.0/        # R CMD check .Rcheck/
      logs/                # transcripts
      reports/             # LOCAL_VALIDATION_1.0.0.md, session_1.0.0.txt
      pkgdown-staging/     # preview local do site (opcional)

Tudo versionado via `.gitignore` (exceto o que deve ser commitado:
source do pacote + .github).

## Etapa 2 — Integridade criptográfica

- `Get-FileHash` TAR, ZIP, FREEZE_MANIFEST vs `SHA256SUMS_1.0.0.txt`
  (hashes oficiais do freeze: TAR `accdfb69...`, ZIP `913f95e7...`)
- Registrar `LOCAL_BUILD_SHA256` separado após `R CMD build`

## Etapa 3 — Parsing + API freeze

- `lapply(list.files("R", pattern="[.]R$"), parse)` → 101 arquivos
- Validar `API_FREEZE_1.0.0.md`: 100 funções públicas, 39 classes S7,
  139 exports, 101 R files

## Etapa 4 — Instalação limpa + smoke

- Biblioteca isolada `_validation/libraries/1.0.0`
- `R CMD INSTALL --preclean -l <lib> <tar.gz>` +
  `library(agriGeoStatFlow); packageVersion == 1.0.0`
- [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html) +
  [`sf::sf_extSoftVersion()`](https://r-spatial.github.io/sf/reference/sf_extSoftVersion.html) +
  `R.version`

## Etapa 5 — testthat + gate numérico 1.0.0

- `testthat::test_local(src, reporter="summary", stop_on_failure=TRUE)`
  → 0 FAIL, SKIPs documentados
- `Rscript validation/run_numerical_validation_1.0.0.R` →
  `NUMERICAL VALIDATION 1.0.0: PASS MANDATORY COMMUNICATION/REPRESENTATIVE GATES`

## Etapa 6 — Vinhetas

- `tools/check_vignette_lengths.R` → política 50-60% vs v00
- [`rmarkdown::render`](https://pkgs.rstudio.com/rmarkdown/reference/render.html)
  das 16 vinhetas (v00 + v01-v15 + v98) ou dry-run se `eval=FALSE` no
  bundle
- Registro visual: mapas CRS, profundidade, stAni, IK/PK \[0,1\], QRF vs
  SE

## Etapa 7 — R CMD build + R CMD check –as-cran

- `R CMD build agriGeoStatFlow` dentro de `_validation/work/1.0.0` →
  `builds/1.0.0/agriGeoStatFlow_1.0.0.tar.gz` (NOVO artefato, novo
  SHA256)
- `R CMD check <tar.gz> --as-cran` → alvo `Status: OK` (aceitar NOTE
  `New submission` se for primeiro envio)
- Repetir com `_R_CHECK_FORCE_SUGGESTS_=false` se diagnóstico
  necessário, depois full com Suggests instalados

## Etapa 8 — Correções pré-GitHub (higiene CRAN + GUIA §7-8)

Antes do primeiro commit, corrigir no source extraído e re-empacotar:

- `DESCRIPTION`: adicionar
  `URL: https://github.com/wep69/agriGeoStatFlow, https://wep69.github.io/agriGeoStatFlow/`
  e `BugReports: https://github.com/wep69/agriGeoStatFlow/issues`
  (ausentes no freeze)
- Verificar `LICENSE` (YEAR/HOLDER)
- `README.md`: instrução de instalação
  `remotes::install_github("wep69/agriGeoStatFlow", dependencies=TRUE, build_vignettes=TRUE)` +
  `pak::pak("wep69/agriGeoStatFlow")`
- `.Rbuildignore`: já contém
  `^validation$ ^tools$ ^FREEZE_MANIFEST.* ^SHA256SUMS.*`; adicionar
  `^_validation$ ^\.github$` se necessário, e `^cheatsheet$` para
  tutoriais futuros, `^docs$` se usar docs branch
- `.gitignore`:
  `*.tar.gz *.zip .Rproj.user _validation/builds _validation/checks _validation/libraries doc/ docs/`
- `inst/CITATION`: já ok
- `NAMESPACE`: já 139 exports

Após correções: re-documentar se necessário, re-build e novo check.

## Etapa 9 — Git + repo privado

- `git init -b main` dentro de
  `D:\Walter\R\Pacotes_criados\agriGeoStatFlow\_work_src` ou diretamente
  na origem preservando TAR fora do versionamento? Decisão: **repo =
  conteúdo do pacote** (o que está dentro de `agriGeoStatFlow/`
  extraído) copiado para raiz
  `D:\Walter\R\Pacotes_criados\agriGeoStatFlow\` como working tree. Isso
  mantém TAR fonte como release artifact, não como tracked file.
- `.gitignore` cobre `*.tar.gz`, `_validation/`, `cheatsheet/` etc
- `git add -A && git commit -F COMMIT_MESSAGE.md`
- `gh repo create wep69/agriGeoStatFlow --private --source . --remote origin --push`
  (token já autenticado)

## Etapa 10 — CI GitHub Actions (GUIA §6)

Criar `.github/workflows/R-CMD-check.yaml`:

``` yaml
name: R-CMD-check
on: [push, pull_request]
jobs:
  R-CMD-check:
    runs-on: ${{ matrix.config.os }}
    strategy: { fail-fast: false, matrix: { config: [
      {os: windows-latest, r: 'release', args: 'c("--no-manual","--as-cran","--no-build-vignettes")'},
      {os: macos-latest,   r: 'release', args: 'c("--no-manual","--as-cran","--no-build-vignettes")'},
      {os: ubuntu-latest,  r: 'devel',   args: 'c("--no-manual","--as-cran","--no-build-vignettes")'},
      {os: ubuntu-latest,  r: 'release', args: 'c("--no-manual","--as-cran")'} ] } }
    steps:
      - uses: actions/checkout@v4
      - uses: r-lib/actions/setup-r@v2
        with: { r-version: '${{ matrix.config.r }}', use-public-rspm: true }
      - uses: r-lib/actions/setup-pandoc@v2
      - run: install.packages("pak", repos="https://r-lib.github.io/p/pak/dev/")
        shell: Rscript {0}
      - run: |
          pak::local_install_dev_deps(upgrade=FALSE, ask=FALSE)
          pak::pak("any::rcmdcheck", ask=FALSE)
        shell: Rscript {0}
      - uses: r-lib/actions/check-r-package@v2
        with: { args: ${{ matrix.config.args }}, upload-snapshots: true }
```

Segundo workflow `pkgdown.yaml` para deploy:

``` yaml
name: pkgdown
on: { push: { branches: [main, master] }, workflow_dispatch: {} }
jobs:
  pkgdown:
    runs-on: ubuntu-latest
    permissions: { contents: write }
    steps:
      - uses: actions/checkout@v4
      - uses: r-lib/actions/setup-r@v2
        with: { use-public-rspm: true }
      - uses: r-lib/actions/setup-pandoc@v2
      - run: install.packages("pak", repos="https://r-lib.github.io/p/pak/dev/")
        shell: Rscript {0}
      - run: pak::local_install_dev_deps(upgrade=FALSE, ask=FALSE); pak::pak("pkgdown", ask=FALSE)
        shell: Rscript {0}
      - run: pkgdown::build_site_github_pages(new_process=FALSE, install=FALSE)
        shell: Rscript {0}
      - run: |
          git config user.name "github-actions[bot]"
          git config user.email "github-actions[bot]@users.noreply.github.com"
          if [ -d docs ]; then git add docs; git commit -m "pkgdown: update site" || echo "no changes"; git push origin HEAD:gh-pages --force || git push || true; fi
        shell: bash
```

Alternativa moderna: usar `r-lib/actions/check-r-package` +
`JamesIves/github-pages-deploy-action` para `gh-pages`.

Configurar Pages: Settings → Pages → Source `gh-pages` / `/(root)` ou
`Deploy from a branch`.

## Etapa 11 — pkgdown local + preview

- `_pkgdown.yml` na raiz:
  `url: https://wep69.github.io/agriGeoStatFlow/`,
  `template: bootstrap: 5`, `navbar`, `reference`, `articles` (vinhetas)
- [`pkgdown::build_site()`](https://pkgdown.r-lib.org/reference/build_site.html)
  local → preview em `_validation/pkgdown-staging/`
- Validar `docs/.nojekyll`, `docs/index.html`, vinhetas em
  `docs/articles/`

## Etapa 12 — Publicação e verificação

- Push dispara CI + pkgdown deploy
- `gh run list --limit 5` + `gh run watch`
- Verificar `https://wep69.github.io/agriGeoStatFlow/` (200 OK, conteúdo
  renderizado, search funcionando)
- Verificar que repo privado ainda serve Pages (GitHub permite Pages
  privado para Pro/Team; fallback: tornar público se necessário ou usar
  `docs/` no `main`)
- Registrar TAR fonte final reconstruído:
  `_validation/builds/1.0.0/agriGeoStatFlow_1.0.0.tar.gz` + seu SHA256
  (ex.: `Get-FileHash ...`)

## Etapa 13 — Pós-publicação (opcional mas recomendado)

- `devtools::check_win_devel()` / `check_win_release()` +
  `check_mac_release()` (ou `rhub::check_for_cran()`)
- Atualizar `NEWS.md` + `GOAL` com hashes e links
- Criar GitHub Release `v1.0.0` anexando TAR/ZIP + `FREEZE_MANIFEST`
- Criar `cheatsheet/` PT/EN futuro (excluído do tarball via
  `.Rbuildignore ^cheatsheet$`)

------------------------------------------------------------------------

## Localização clara do código fonte TAR (atualizada)

- **Frozen original (não editar):**
  `D:\Walter\R\Pacotes_criados\agriGeoStatFlow\agriGeoStatFlow_1.0.0.tar.gz`
  (507777 bytes, SHA `accdfb69...` quando validado)
- **Build local validado (novo artefato após correções DESCRIPTION):**
  `_validation/builds/1.0.0/agriGeoStatFlow_1.0.0.tar.gz` (será gerado
  na Etapa 7/8, com SHA próprio `LOCAL_BUILD_SHA256`)
- **Source vivo (working tree Git):**
  `D:\Walter\R\Pacotes_criados\agriGeoStatFlow\` (após extração +
  correções, este é o repo `wep69/agriGeoStatFlow`)

------------------------------------------------------------------------

## Notas de conformidade com os guias

- Trabalha somente na pasta de origem: toda validação em `_validation/`
  interno, nunca em `D:\agriGeoStatFlow_validation` externo.
- Biblioteca isolada por versão conforme manual §7, mas concatenada com
  `D:/RLibrary` (lição `D:/RLibrary` ACL da GUIA §1.3).
- `R` real = `R.exe`, Quarto 1.11.0, Pandoc 3.10, Rtools45 gcc 14.2.0,
  GEOS 3.13.1 / GDAL 3.10.2 / PROJ 9.5.1.
- **Repo privado:** criado com `--private`; Pages de repo privado requer
  GitHub Pro → se bloqueado, alternativa é tornar público após validação
  ou publicar via `wep69/wep69.github.io` como subfolder. O GOAL prevê
  tentativa privada primeiro, fallback documentado.
