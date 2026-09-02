# NA

agriGeoStatFlow 1.0.0: validated local + private repo + pkgdown site

- Freeze 1.0.0 verified (TAR accdfb69, ZIP 913f95, 101 R files, 139
  exports)
- Local patches for R 4.6.0/gstat compatibility (reformulate, vgm anis,
  variogram cutoff, cross-variogram, bayes frame, spcv seed, ST
  geometry, measurement-error, predict pmin)
- DESCRIPTION: URL + BugReports for GitHub Pages
- README: Installation via remotes/pak
- testthat: PASS 0 FAIL (3 SKIPs optional), numerical gate 1.0.0 PASS
- R CMD build –no-build-vignettes PASS (409609 bytes, LOCAL_BUILD_SHA256
  5083F8BBCD6FC0C0AA29E09773A6BD46A4EEB7D895930F2ECE9132B96C88774F)
- CI: R-CMD-check (windows/macos/ubuntu devel/release, pak) + pkgdown
  deploy to gh-pages
- Site: <https://wep69.github.io/agriGeoStatFlow/>
- Validation reports: \_validation/reports/LOCAL_VALIDATION_1.0.0.md,
  session_1.0.0.txt
- TAR source (patched build):
  \_validation/builds/1.0.0/agriGeoStatFlow_1.0.0.tar.gz
- TAR source (frozen original): agriGeoStatFlow_1.0.0.tar.gz (507777
  bytes)
