param(
    [string]$Root = "D:\agriGeoStatFlow_validation",
    [ValidateSet("0.1.0","0.2.0","0.3.0","0.4.0","0.5.0","0.6.0","0.7.0","0.8.0","0.9.0","1.0.0")]
    [string]$FromVersion = "0.1.0",
    [ValidateSet("0.1.0","0.2.0","0.3.0","0.4.0","0.5.0","0.6.0","0.7.0","0.8.0","0.9.0","1.0.0")]
    [string]$ToVersion = "1.0.0",
    [ValidateSet("core","standard","full")]
    [string]$DependencyProfile = "standard",
    [switch]$InstallDependencies,
    [switch]$RenderVignettes,
    [switch]$RunAsCran,
    [switch]$RunFullBayes,
    [switch]$ContinueOnFailure
)

$ErrorActionPreference = "Stop"
$Versions = @("0.1.0","0.2.0","0.3.0","0.4.0","0.5.0","0.6.0","0.7.0","0.8.0","0.9.0","1.0.0")
$from = [array]::IndexOf($Versions, $FromVersion)
$to   = [array]::IndexOf($Versions, $ToVersion)
if ($from -lt 0 -or $to -lt 0 -or $from -gt $to) { throw "Invalid version range." }
$Selected = $Versions[$from..$to]

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$DepScript = Join-Path $ScriptDir "install_agriGeoStatFlow_validation_dependencies.R"

$R = (Get-Command R.exe -ErrorAction SilentlyContinue)
$RS = (Get-Command Rscript.exe -ErrorAction SilentlyContinue)
if (-not $R -or -not $RS) {
    throw "R.exe/Rscript.exe not found on PATH. Add R to PATH or start from an R-enabled terminal."
}

$Dirs = @("releases","work","libraries","builds","checks","logs","reports")
foreach ($d in $Dirs) { New-Item -ItemType Directory -Force (Join-Path $Root $d) | Out-Null }

function Assert-ExitCode([string]$Stage) {
    if ($LASTEXITCODE -ne 0) { throw "$Stage failed with exit code $LASTEXITCODE" }
}

function Test-SHA256File {
    param([string]$Directory,[string]$SumFile)
    $sumPath = Join-Path $Directory $SumFile
    if (-not (Test-Path $sumPath)) { throw "Missing $sumPath" }
    $ok = $true
    Get-Content $sumPath | ForEach-Object {
        if ($_ -match '^([0-9a-fA-F]{64})\s+(.+)$') {
            $expected = $Matches[1].ToLower()
            $name = $Matches[2].Trim()
            $file = Join-Path $Directory $name
            if (-not (Test-Path $file)) {
                Write-Host "MISSING $file" -ForegroundColor Red
                $ok = $false
            } else {
                $actual = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
                if ($actual -ne $expected) {
                    Write-Host "FAIL    $name" -ForegroundColor Red
                    $ok = $false
                } else {
                    Write-Host "PASS    $name" -ForegroundColor Green
                }
            }
        }
    }
    if (-not $ok) { throw "SHA256 gate failed." }
}

$Summary = @()

foreach ($v in $Selected) {
    $status = "PASS"
    $stage = "START"
    $log = Join-Path $Root "logs\validation_$v.txt"
    Start-Transcript -Path $log -Force | Out-Null
    try {
        Write-Host "`n============================================================" -ForegroundColor Cyan
        Write-Host "Validating agriGeoStatFlow $v" -ForegroundColor Cyan
        Write-Host "============================================================`n" -ForegroundColor Cyan

        $rel = Join-Path $Root "releases\$v"
        $tar = Join-Path $rel "agriGeoStatFlow_$v.tar.gz"
        $sum = "SHA256SUMS_$v.txt"
        if (-not (Test-Path $tar)) { throw "Missing frozen TAR.GZ: $tar" }

        $stage = "HASH"
        Test-SHA256File $rel $sum

        $stage = "EXTRACT"
        $work = Join-Path $Root "work\$v"
        Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force $work | Out-Null
        & tar.exe -xzf $tar -C $work
        Assert-ExitCode "tar extraction"
        $src = Join-Path $work "agriGeoStatFlow"
        if (-not (Test-Path (Join-Path $src "DESCRIPTION"))) { throw "Extracted source root not found." }
        $descVersion = (Select-String -Path (Join-Path $src "DESCRIPTION") -Pattern '^Version:\s*(.+)$').Matches.Groups[1].Value.Trim()
        if ($descVersion -ne $v) { throw "DESCRIPTION version $descVersion != expected $v" }

        $lib = Join-Path $Root "libraries\$v"
        Remove-Item $lib -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force $lib | Out-Null
        $env:R_LIBS_USER = $lib
        $env:TZ = "UTC"

        if ($InstallDependencies) {
            $stage = "DEPENDENCIES"
            if (-not (Test-Path $DepScript)) { throw "Dependency helper not found: $DepScript" }
            & $RS.Path $DepScript $v $DependencyProfile
            Assert-ExitCode "dependency installation"
        }

        $stage = "PARSE"
        & $RS.Path -e "fs <- list.files('$($src.Replace('\','/'))/R', pattern='[.]R$', full.names=TRUE); invisible(lapply(fs, parse)); cat('R_PARSE PASS', length(fs), 'files\n')"
        Assert-ExitCode "R parse"

        $stage = "INSTALL"
        & $R.Path CMD INSTALL --preclean --clean -l $lib $tar
        Assert-ExitCode "R CMD INSTALL"
        & $RS.Path -e ".libPaths(c('$($lib.Replace('\','/'))', .libPaths())); library(agriGeoStatFlow); stopifnot(as.character(packageVersion('agriGeoStatFlow'))=='$v'); cat('LOAD PASS\n')"
        Assert-ExitCode "load test"

        $stage = "TESTTHAT"
        & $RS.Path -e ".libPaths(c('$($lib.Replace('\','/'))', .libPaths())); testthat::test_local('$($src.Replace('\','/'))', reporter='summary', stop_on_failure=TRUE)"
        Assert-ExitCode "testthat"

        $stage = "NUMERICAL"
        Push-Location $src
        if ($RunFullBayes -and $v -eq "0.7.0") { $env:AGRIGEOSTAT_VALIDATE_ALL_BAYES = "1" }
        & $RS.Path ".\validation\run_numerical_validation_$v.R"
        $numExit = $LASTEXITCODE
        Remove-Item Env:AGRIGEOSTAT_VALIDATE_ALL_BAYES -ErrorAction SilentlyContinue
        Pop-Location
        if ($numExit -ne 0) { throw "numerical validation failed with exit code $numExit" }

        if ($RenderVignettes) {
            $stage = "VIGNETTES"
            Push-Location $src
            if (Test-Path ".\tools\check_vignette_lengths.R") {
                & $RS.Path ".\tools\check_vignette_lengths.R"
                Assert-ExitCode "vignette length audit"
            }
            & $RS.Path -e "fs <- list.files('vignettes', pattern='[.]Rmd$', full.names=TRUE); for(f in fs){message('Rendering ',f); rmarkdown::render(f,quiet=FALSE,clean=TRUE)}; cat('VIGNETTES PASS\n')"
            Assert-ExitCode "vignette rendering"
            Pop-Location
        }

        $stage = "BUILD"
        $buildDir = Join-Path $Root "builds\$v"
        Remove-Item $buildDir -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force $buildDir | Out-Null
        Push-Location $buildDir
        & $R.Path CMD build $src
        Assert-ExitCode "R CMD build"
        $built = Get-ChildItem -Path $buildDir -Filter "agriGeoStatFlow_*.tar.gz" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $built) { throw "R CMD build did not create a tar.gz" }
        $localHash = (Get-FileHash $built.FullName -Algorithm SHA256).Hash.ToLower()
        Set-Content -Path (Join-Path $buildDir "LOCAL_BUILD_SHA256.txt") -Value "$localHash  $($built.Name)"
        Pop-Location

        if ($RunAsCran) {
            $stage = "CHECK"
            $checkDir = Join-Path $Root "checks\$v"
            Remove-Item $checkDir -Recurse -Force -ErrorAction SilentlyContinue
            New-Item -ItemType Directory -Force $checkDir | Out-Null
            Push-Location $checkDir
            & $R.Path CMD check $built.FullName --as-cran
            $checkExit = $LASTEXITCODE
            Pop-Location
            if ($checkExit -ne 0) { throw "R CMD check --as-cran failed with exit code $checkExit" }
        }

        $stage = "SESSION"
        & $RS.Path -e ".libPaths(c('$($lib.Replace('\','/'))', .libPaths())); sessionInfo(); if(requireNamespace('sessioninfo',quietly=TRUE)) print(sessioninfo::session_info()); if(requireNamespace('sf',quietly=TRUE)) print(sf::sf_extSoftVersion())" *> (Join-Path $Root "reports\session_$v.txt")

        Write-Host "VERSION $v: MECHANICAL GATES PASS" -ForegroundColor Green
    }
    catch {
        $status = "FAIL:$stage"
        Write-Host "VERSION $v FAILED AT $stage" -ForegroundColor Red
        Write-Host $_ -ForegroundColor Red
        if (-not $ContinueOnFailure) {
            $Summary += [pscustomobject]@{Version=$v; Status=$status; Log=$log}
            Stop-Transcript | Out-Null
            $Summary | Export-Csv (Join-Path $Root "reports\validation_summary.csv") -NoTypeInformation
            throw
        }
    }
    finally {
        try { Stop-Transcript | Out-Null } catch {}
    }
    $Summary += [pscustomobject]@{Version=$v; Status=$status; Log=$log}
}

$Summary | Export-Csv (Join-Path $Root "reports\validation_summary.csv") -NoTypeInformation
$Summary | Format-Table -AutoSize
Write-Host "`nMechanical validation sequence completed. Scientific/manual optional-engine gates still require review as documented in the consolidated manual." -ForegroundColor Yellow
