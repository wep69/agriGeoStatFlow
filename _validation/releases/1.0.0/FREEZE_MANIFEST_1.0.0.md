# agriGeoStatFlow 1.0.0 Freeze Manifest
## Release identity
- Package: `agriGeoStatFlow`
- Version: **1.0.0**
- Release block: **Consolidated Scientific Release + Communication + Reproducibility**
- Freeze date: **2026-09-01**
- Parent release: **0.9.0**
- Parent TAR.GZ SHA-256: `9bebb6b10584cbcb5e98e53669b33a62acddd59ec4102f9934c3fe81a15e470f`
- Parent ZIP SHA-256: `d00601dc2a828588327c653ec1c421c6192922f8fbb6efa0acfcdb6414da4ee7`
- Parent manifest SHA-256: `44ca9391587bd5d317bff9b406add5d95724d72d98b051ccee09a4bd35322a4b`
- Parent aggregate tree digest: `a3ce672bbc4c1a1b474fa7ac4ef38f7cc336d8455c5398e44072b480da348a15`

## Frozen API state
- NAMESPACE exports: **139**
- Public functions: **100**
- Exported S7 classes: **39**
- R source files: **101**
- Frozen synthetic agronomic datasets: **9**
- Focused pedagogical vignettes: **15**
- Integrative vignette source words: **9,252**
- Focused-vignette policy: **PASS**, range 50.01%-57.06%

### Functions introduced in 1.0.0

`gs_table()`, `gs_plot()`, `gs_report()`, `gs_reproducibility_bundle()`, and `gs_tour()`.

## Final scientific and release gates

- Public API frozen at exactly 100 functions.
- The communication layer does not silently refit statistical models.
- Tables and plots consume stored authoritative outputs; formatting does not alter stored numerical values.
- Reproducibility bundles exclude raw observations by default; data inclusion requires explicit `include_data = TRUE`.
- Bundle content includes SHA-256 manifests and provenance records.
- Python remains optional; `reticulate` remains in `Suggests`, not `Imports`.
- Architecture, engine-contract, interoperability, 3D, sampling-inference, benchmark, reproducibility, validation, roadmap, and API-freeze documents are included.
- Final API example catalog covers all 100 public functions with three agronomic applications per function.

## Validation state at freeze

- Static source audit: **PASS, 147 gates, 0 failures**.
- Final API freeze audit: **PASS**.
- R parser/testthat: **NOT EXECUTED in build environment because R/Rscript is unavailable**.
- Numerical backend validation: **prepared, pending local R execution**.
- Vignette rendering: **pending local R execution**.
- `R CMD check --as-cran`: **pending local R execution**.

This snapshot is therefore a **frozen 1.0.0 source candidate with static validation PASS**, not a claim of runtime numerical certification.

## Aggregate source-tree digest

- Files included in tree digest: **273**
- Aggregate SHA-256 tree digest: `583b6810c3f07c9fb555a30ec1ff6ef36f0849244fa744491f7b0cf4939796a9`
- Digest construction: sort relative paths; calculate SHA-256 for every file except this manifest; create one line `FILE_SHA256  relative/path` per file with a final newline; calculate SHA-256 of that byte stream.
- This manifest itself is excluded from the aggregate digest to avoid self-reference.

## Source inventory

| SHA-256 | Bytes | Relative path |
|---|---:|---|
| `7e0568cd018a79f802da23e77be5587c2914cf6431ccf24fe9101181fdc8b47a` | 95 | `.Rbuildignore` |
| `53b07ba4e9d5d2ae1e27136c55b9da82f86e3b64adc7ac59ff4a9014fb27c164` | 361 | `API_FREEZE_1.0.0.md` |
| `07eecf4bfd03e85b34c85cf18936bb956384df2a875b50b7210eed23d7d3f9e8` | 893 | `ARCHITECTURE.md` |
| `8d9b0eb2aefff90e145cb407349ebc2a5a2509ad139753f6a9c6e9550a376112` | 357 | `BENCHMARK_PROTOCOL.md` |
| `c903f85a1d80510c79735b66b1cc610d1453d84de099dd1b24e8b913ba50823b` | 227 | `CODE_OF_CONDUCT.md` |
| `5831f327a14376fbb5171ffc51aa42e9206056b57a05bc30b11c847198e8589f` | 358 | `CONTRIBUTING.md` |
| `52ab9d90d4519dcee73159f3c312a641419ad0a189bdf501ea815b0a8cdb5683` | 2251 | `DESCRIPTION` |
| `ecb361c5c9e0d6cbac686f4df3fc74f7b97e1126a0fa00f54a223e241887bd99` | 557 | `ENGINE_CONTRACT.md` |
| `ecf4424b950118e75f0c447835420af33ca4bf17f489c8e35765d95b0f048658` | 328 | `INTEROPERABILITY.md` |
| `decd3b5d9c8ab1d58bcbbb4406ca4b828605647e0a7ad11105dc7ed47dc6e6fc` | 69 | `LICENSE` |
| `340c7f04a438c218a7a465a294bb088b65f8b914b5cc39071c8fcb4ab373fe87` | 3048 | `NAMESPACE` |
| `72924307f69b4436344e12ff974b1e6f255f400718f45167aa23d20426934a8e` | 21684 | `NEWS.md` |
| `4305ff15f0f724214b909f870326fcb7319772b20a95b5c5a82d50f87b38f41f` | 357 | `PYTHON_ENGINE_POLICY.md` |
| `4bad0c2f41594953cf30b6e303b2981e9381f3091737243cc7fa8e758c6988dd` | 673 | `R/agriGeoStatFlow-package.R` |
| `569c2b3d8b19a4eb1bae8194bebebbcc1cfc1231fc2ee83d1626fd59db030b47` | 786 | `R/anisotropy-3d.R` |
| `37400b8bc9cad0b70f0b7b00b7e61f8c2cdf49e87441b31310a632acf6d82616` | 172 | `R/anisotropy.R` |
| `e89fa9fe4ba2612a2c8b460098629ea21b7d01decb763af64700c57455b06a2d` | 2705 | `R/aoa.R` |
| `a5450c5659b5b5c2852ee3946dfc7765dd4882b77410fb337fc05b4669e0b35c` | 3664 | `R/auto-spec.R` |
| `921fca9b7b22d32cdd5e46321f0a3f8f5cdc18459c23de67a00e6376d08ce820` | 7393 | `R/auto.R` |
| `d09e1c7730b2dbd0e0ecbc35307ba9c23a21b471da7ff7d4c1143693baa64ab5` | 5671 | `R/bayes-diagnostics.R` |
| `567ce1f2cc701bb9088964ff0901333725e2ec7ab08e90004fee0165d571edee` | 7252 | `R/bayes-fit.R` |
| `726030d560ac5c2087b7f558170909760ce098e25f40807ce4f8cee6833a9915` | 4363 | `R/bayes-predict.R` |
| `57e1769a40a3abad74faaeb020225a2ed73d3710c8db8bfc6e6b02162573af83` | 5648 | `R/bayes-utils.R` |
| `401c2d4c02be053cc8f98da2062cb331e08af35f11fb45993898db7f62bea241` | 3695 | `R/bootstrap.R` |
| `7593b8e1486f734fb67c05ba67b2ea05adda964fe58113d3c39073111e4fd841` | 2726 | `R/capabilities.R` |
| `e7462987c3b5646ee3923dff5e2f209ce16d7dd1b3d538bb5ab211f6035a6b9b` | 19346 | `R/classes.R` |
| `8a8f5ef7ef6a00bbc106fe6947c24869c91f2b94ddf28c43452610bcebbc8cf0` | 1369 | `R/cokriging.R` |
| `eb3d6fa2018c617208011269e882ece9ec4335cbd82ee70f5fd34a19932c931f` | 990 | `R/compare.R` |
| `35921da21ada04afc9b791c7d9deac85c702ace072fb57e17458f591a12d76be` | 162 | `R/conditions.R` |
| `8059ba482c66ba43fed86f30319f8055f7aa83a208349510fe9bab36926dd49a` | 1557 | `R/cross-variogram.R` |
| `95785e3835eb8fbfe2c49bc7e0d61947071781170151ffdd1d74e3d3ffee2cab` | 947 | `R/crs.R` |
| `8dc5a1ee9a944dd1bbacfdc797f427222f016b38d56493436106151bcd954e24` | 7616 | `R/cv.R` |
| `31e8a108ab9f6d71c9621f7797a31dae24a553e950a417926ddff1d840be45fa` | 960 | `R/data-validation.R` |
| `e39c4c4839c477b9078b05cae802f668e3b83b77c5c61cfc909f944b4ac1b425` | 1308 | `R/data.R` |
| `5dd7d3475436b19da3131de690827a1d1b7b12568f384cb46b3b0c3b7efbe2bc` | 1309 | `R/decluster.R` |
| `225b55d7e7253a8aed48bd309e1c6b5e66351fd33213be881fd43c8a8ce95b43` | 598 | `R/depth-function.R` |
| `a6c9e2eda9da2163f02292fb0e0be2ad23c49e8d6d08af7ed1c49d18bc2bf34d` | 3266 | `R/depth-standardise.R` |
| `db60afa7fe1a889ca359c848a662e5381a6c80860ddca02e08c54f7b16ce9ac2` | 733 | `R/deterministic-utils.R` |
| `87d73796bc27aa983d57b9aa9e56870eb4facc5b0e8e43c5845a247c7b92e8ee` | 970 | `R/detrend.R` |
| `5e3ae405035bb0288ab1f7b3478edebf202f761ce3be0809b53475c57ccdabb4` | 723 | `R/diagnostics.R` |
| `146e2bcbb5370060b83ff3030f784a147948cd34b0cf50a2066eacebeb87af98` | 358 | `R/directions-3d.R` |
| `fc0ee936f3b70b75307a55e8088c4f0ada1cd26efca0ebc751c7cb916056cebe` | 2212 | `R/disjunctive-diagnostics.R` |
| `5661b86388fb3ac331c1f8fd3a89f18f7e0c458836d4c215434cc0f881e3b693` | 2606 | `R/disjunctive.R` |
| `765aa27572980a8377233871532245cad67265b4012bac6dce8ff3e600058fe2` | 290 | `R/engine-extract.R` |
| `113749e5262209b289e945a4154f4180f3bd211f02238229bb2c09297d9284ef` | 2695 | `R/engines.R` |
| `59609ab8aa61b29d5037ebf1709733ed21fb79345bd7dd7b72ab00198e9d684b` | 652 | `R/esda-hist.R` |
| `0bc6c826e63fc4bef80cfc66416a5b38b9c2453ac5a7d874c59408ac289f4347` | 779 | `R/esda-qq.R` |
| `4bd1bdecd3651f89e9c7d56303f0d4e95568331591ef52931f32b0db82265767` | 422 | `R/esda-trend.R` |
| `1f2774b3ee107a10ea39ebac4cbe06ed4fbfd7fc21b1635f28f8dffda5b26643` | 338 | `R/esda-vario-cloud.R` |
| `17610b149a58d6a190d8d48c051ae25f7dccf61fc010cf43fd1bb65e01266c5a` | 856 | `R/esda-voronoi.R` |
| `1684dc4222b69c1da43c0a9df16986dc1d97869cc63b2b601bfb894d3210a9c9` | 501 | `R/esda.R` |
| `284342438b926b2d1e9b3d3fd71062075cb15d14229fc2d417d1774aee17f156` | 2943 | `R/explain.R` |
| `2097eec822f34d7ed76cb1e83224a6adafa7703b55535288facb98282ac3b065` | 2273 | `R/fit-st.R` |
| `4e848d5fe0742df41c25332e8a11832520026e2d0e6096bc6ade6468fe3994a6` | 2139 | `R/fit.R` |
| `41f45e2ab5256944000845d7fb638be2ad3f1dd3bbafacf8daacba983d831b9d` | 2418 | `R/geometry-3d.R` |
| `88a52f37739912607fdba3c187a91f100f9c32385029909aa1d658345ab8e181` | 355 | `R/geometry.R` |
| `f6d6aba04a5199a04f76e67e67dc08b24eaafaae171433c2172ba3826c02d110` | 878 | `R/grid.R` |
| `826b5806cfade2bf5bc3ef6f7e6b2290fd462a9ef4a1e1627e87e8b0acc2944b` | 580 | `R/idw.R` |
| `d44b76ab02d618e2ee8a0305e57368ca8b54ac1ca5711d2da13658eded246426` | 1490 | `R/inclusion-probs.R` |
| `abafbac14f40857001a7cc499b8e56e25697fac1ae7820851d5d1c26fdebfd14` | 1714 | `R/indicator-utils.R` |
| `f27f2773e58f9e5f243bb14e33c5bd50764759a97d2d6fe3053c8a3abba56ae6` | 918 | `R/indicator.R` |
| `860602d9d60c5f3d791b12442556d31551b9fc06e34a7511dd592f6e2926effd` | 604 | `R/interpolate.R` |
| `277cd27f720a7f4e7a93fb37a8b0ea78a1f69542d28ab738b5761a7781310626` | 2627 | `R/lmc.R` |
| `20ad0e8920c84264ebe698936010117f5c62c6e13e8954fb6bb76f2adf822830` | 391 | `R/measurement-error.R` |
| `db07a3688dc25469ff68cc5b7e3f8f48393ddaef115029ab5d7daae5115c281d` | 1118 | `R/mesh-bayes.R` |
| `7e1aff27382b2defdb3dc6d645edc9204def3572d939fdf06fdfcb8ba29cec74` | 1919 | `R/ml-spec.R` |
| `97de22b007014e476e74491c304f6c9f375d81f10770c04986463a402af7fb02` | 2616 | `R/ml-tune.R` |
| `fa37c8ab600a003d48db7db655a72d4a5b31132169c5604f0bfa96717cfd2732` | 7481 | `R/ml.R` |
| `88944f9fb76e4298f5ed391dbd0e9bd5bbbdd1b9cbc035e077de321dd9fdc46d` | 465 | `R/neighborhood.R` |
| `5998be50926ab6bc1303e7a1bfce75d891cd9806787c9ae8f304d167a7c4a0b9` | 1543 | `R/netcdf.R` |
| `9fe0af3df2f446a714c3bee8db15d1e8a7ea2fa0c67f8dc739aa1b9f1567ddbb` | 1678 | `R/next-campaign.R` |
| `396fb11b6bea0ce2004fb498541ae12d96925bc8f930abd7d1bbf3076a75e263` | 1947 | `R/nst.R` |
| `d4d841693da308555d3f1bd137aa7ae6d3cbe4381d1b509eac12069bb5418104` | 1131 | `R/partition.R` |
| `889dc68a3a484eaaae8271b889d32d3ade951daa7d54dc870fe693dd171bb88f` | 4814 | `R/plot.R` |
| `7b4b48451419cb1e2a836322b78e6cea4677dffca1a4290a17a52859c71ce2a1` | 1508 | `R/polynomial.R` |
| `9bed56a6fe6e25514dc9c7df1afb82d295b2bafe9493034969afadcdae8c46f9` | 2231 | `R/predict-st.R` |
| `e88b49fea846996c22537d35abdb61f0c99cba84d5f6c9c1f917d8c2f88873cb` | 8738 | `R/predict.R` |
| `68fab34950c22597fc862bb1798050a058bf9f1a3ec08c91c14037cbb596cda9` | 2020 | `R/prior.R` |
| `00f929f32a5a22412a74853495498927d4374833b0202fa3d0ee53726a4cc6a1` | 1716 | `R/probability-kriging.R` |
| `687f185f397ce7acf6f76d668f77bff64c6b9d2d72e6aa0d19ed41a874ffb5e7` | 3335 | `R/provenance.R` |
| `4326d43c4183a5ee8aa7c2d6c926eb9e9c25e4eabe8088ca2788be453cf51c14` | 5582 | `R/python.R` |
| `ac1492a9dbfcff20584abbe21887e220b8292db637a6ace504ebae2cb2bdb35b` | 3148 | `R/rank-models.R` |
| `85e6a1034ed116d229e2dc363519f11a31123a149e885cb775c1997ed790e1f6` | 2612 | `R/rbf.R` |
| `0da2b6bbdff498c42c730d4ee094935fabc8fb41ac99d62dd78b76d4eb27f411` | 986 | `R/registry.R` |
| `8979ba1afa4b11db20dbe3cce0abef84307883cbe817b081b820b205a1ec9506` | 3542 | `R/report.R` |
| `ddc25110645c9d3c0089a972535f1da64be8db9c700061bbe338aad7a007443b` | 4655 | `R/reproducibility.R` |
| `3c185ef8782ef949778bb3a364e2113700ee1d12af09b4ddf3d7a23bd9b27603` | 1920 | `R/residual-kriging.R` |
| `2b0b8f93cdc20434adcbb6c06935aec9f740098dcb0a0a6ef41fa1faebda90be` | 1539 | `R/sampling-diagnostics.R` |
| `4bcd8ee588b490a69943b70e730b158f6464071ad5f9c72518afa872f19b50a5` | 1376 | `R/sampling-spec.R` |
| `0ecbbf36746bbc75ea0bd60c9ce05d7cf84fa71ef053c3e975622ce72cbb0097` | 3234 | `R/sampling-utils.R` |
| `27e1fdba41a4ebe356f75480f09879c7ce1523392e17b426f7607fc2a1f976d0` | 7448 | `R/sampling.R` |
| `ee946fc9252bde332990d0e33fe9449bbb9bbba339a52ac83a726f670eb4d8b0` | 5169 | `R/simulate.R` |
| `ad85dd1459b6c51dd91d2338f17c40e451dbf66904efc825d35a5103274a1814` | 7242 | `R/spcv.R` |
| `e6977570492c5cd3b71e71f9cba3c054bd75792ee5b7d94873cd5b9f3384b6dd` | 2753 | `R/spec.R` |
| `3bcb4a7701c7ad17760a6390bbbd019c2ffca6f06a0be46ecf70513f2551a0a4` | 3248 | `R/st-covariance.R` |
| `64fd8238cdcb60a48ddba4b6926569280d5313c71c9801338706ab39a77e4044` | 2783 | `R/st-spec.R` |
| `f40c723245b87e17b89ed8e7b74811429066dff3ac4446a980035df28502c5ff` | 1505 | `R/subset.R` |
| `fd4b49ab41be8b70f5972ca2123e5c6e879943a8c365d09495e79ea15d1ff326` | 6236 | `R/table.R` |
| `a7a4e53558aa69ffd91bf182b14fbbc25a94dddf6da4a635c459cc58b55d95fe` | 1799 | `R/temporal-grid.R` |
| `46ed2c3d555e158b3099c43b252d980de319044752f2d4d48c161a780f9d5120` | 3457 | `R/tour.R` |
| `11f95f52af07e9c55c72299749aa4693ce637100f66ea777cb83a4a35bad5702` | 954 | `R/transform-spec.R` |
| `e03a7f2c26ea56dea10db73958ce7509e6e10e6fb5d8587039af5f9ddde124f5` | 1957 | `R/transform.R` |
| `98af6210836092132fd02ff68f5139c4c57d4f3c564b890ac5f0835be57e625e` | 2494 | `R/uncertainty.R` |
| `24b74d1d8d94ba3467d0016bd223de7aa5509eefe0b4a789870df0b647a4832b` | 2088 | `R/utils.R` |
| `617a8abef8876c40f7b97a4dff7ddb6918ded47b461c0d3b37c0328a8af29fe2` | 1064 | `R/validate-3d.R` |
| `82ec04fafbe1fa238f11b1db04be7b0ac0c79d92c57fe13b4663e67535380a8c` | 1374 | `R/validate.R` |
| `3a1c29319f11965730a3eef7b9c76e5a53f4ecc3c4760a7e7254c9ee8a2bb6ea` | 1985 | `R/variogram-fit.R` |
| `1cf855ab6f47779c112e3c027c352680db02720167df751527a25a07f19809f6` | 961 | `R/variogram-spec.R` |
| `3949ee166e7c97ebd3fd3117a8be0a0458d9b1b0be7aa244f005882db2446290` | 1565 | `R/variogram-st.R` |
| `9c271056d40eb6587926b6b9de35e23b9ed56c60ee91cb73fd046f975bdae9f7` | 1636 | `R/variogram.R` |
| `d7d588cc4ddd8872c366b9038f54015e83aa6b86f3c59ef1244ee86b436f0436` | 1533 | `R/voxel-grid.R` |
| `2b146b238f21252b150bfc42cfdea00ffe1b59d107b85067f8e4ad6377e43a98` | 806 | `R/voxel-section.R` |
| `542bc87aff37e7fdc425678b7429611dc0aff7072fb13f14b402f008a0518e7a` | 609 | `R/voxel-slice.R` |
| `54e19beaa78670e08d8f86f3c3c752091b8559c681c3928e53a18f19cf15df56` | 53 | `R/zzz.R` |
| `5432c01c6b825792e3581f01a3d2f39eb3c664976281c7b8e7b7d5354782afc3` | 15540 | `README.md` |
| `6aee37f10374fce9aac1bc1cd5e610d305635f49b0a1584960c9ea1088b9dba7` | 403 | `REPRODUCIBILITY.md` |
| `1340e016346943b9006a3c1098c732e55b74d912275fcc5ff9dc6753dd303846` | 383 | `ROADMAP.md` |
| `047cd95e68d4faa806f09e939d9ce934cdbf1f6dff54133a3eeeeefd0c80c196` | 341 | `SAMPLING_INFERENCE.md` |
| `7ee7a3ac7936fd783999cecd39f92cad612443079231f4be4991be6be84ffd84` | 418 | `THREE_D_CONVENTIONS.md` |
| `c753f2d07aad3dfdf0d23d309336d2df72eb6a2e02395cf08c62a4a91af85476` | 339 | `VALIDATION_WINDOWS.md` |
| `7102e27af7efd3005053c6c83a91c9298eb9b3466c50d3cfae5f83135e60e2dd` | 507 | `inst/CITATION` |
| `b435a01814383ea008defda8e490d21e4a9dc1f9387a5fa9c1fcbf448db38e2d` | 193 | `inst/extdata/README.md` |
| `6172db049d0e7ec0ad9ad51ea60c93717fdd948d90094f9b8471e75cde756c69` | 21580 | `inst/extdata/agri_irrigation_monitoring.csv` |
| `659775e2cb5266547425c16cc9f5b8a6302618ce759e48ea48c80b1dd0c069f4` | 12199 | `inst/extdata/agri_mbg_binary.csv` |
| `279d57f8aa7bcdaa8520dd784e30249810b33f2c81f656b6d642c6ef5ac80318` | 36545 | `inst/extdata/agri_ml_mapping.csv` |
| `07b8170f4862913b5392dcf296173671311d77eb75f59556931ff334d86597b9` | 3440 | `inst/extdata/agri_pest_points.csv` |
| `f51a959c145e1e52af4a59fa4a80bc8bda412f171f614261f5fa5e9cb5d85b51` | 3493 | `inst/extdata/agri_salinity_points.csv` |
| `2e7c99f22928adf0e528107f8a161528b1810de1ad4d69ee0db764f11851f904` | 53980 | `inst/extdata/agri_sampling_covariates.csv` |
| `538bfdf3642cf2ddffe061b69c5b274a5ab0a4ad9719153e9c36c1c905bcf66c` | 4504 | `inst/extdata/agri_soil_grid.csv` |
| `8e1ea769a7a647149491052f6213ccca9b577932de583fcb6ed6fbda950057e8` | 14946 | `inst/extdata/agri_soil_profiles.csv` |
| `1c2823d77dd78fb2f06858ac1a2e44699a0d910c846e197756c08bb5c9f62b7b` | 4922 | `inst/extdata/agri_yield_field.csv` |
| `a9ab38a9bea92ca787eeebb4e6cccd328a9ed2c8c25a6c01a9e870ea23173e29` | 10959 | `inst/references/agriGeoStatFlow_verified.bib` |
| `c048bffc67a244ed8254fcae71571c12778b90b5d57af206d780294533c4fd12` | 4313 | `inst/references/agriGeoStatFlow_verified.ris` |
| `d2c90d08fcfed881b23c537d7aa3e99a72ab112e54ef2aebfd4a8684a56c7dd9` | 533 | `inst/references/references_0.1.0_verified.ris` |
| `17e97de15ced133050f959dd1f759ce352fb76e739c6bc17586fb95ee5e2be26` | 1295 | `inst/references/references_0.2.0.bib` |
| `c6912bd52d73e310cf2c1624e4502528448cc64bfabaec333bcd3298152b5ffc` | 969 | `inst/references/references_0.2.0_verified.ris` |
| `9cad0fbb1d0f52ccad0402ad2c72b6dc678f7d78b41a45558a13be7cbfa87cde` | 2655 | `inst/references/references_0.3.0.bib` |
| `8dcb051e445953391e7808535eeb4343489f1997449c83e5774435ea35f07d79` | 2028 | `inst/references/references_0.3.0_verified.ris` |
| `8a88180e8f0d8a9c0d5480c7faa638b3c2373762a42b135f11bd1c6727c98acb` | 3767 | `inst/references/references_0.4.0.bib` |
| `d325c70d97a1af3c333f210c345ace989829bf474a1c2f18a2ae216f049a8420` | 2983 | `inst/references/references_0.4.0_verified.ris` |
| `e5c64f0021b2540eb505c621efc42cb3e6917dc3e057e9203b63ba5a2a97e124` | 993 | `inst/references/references_0.5.0.bib` |
| `03af52268de82ad1f3e0305e86e5bf20b02cd39cb9ff858192ad03fadbfff43c` | 812 | `inst/references/references_0.5.0_verified.ris` |
| `5070bd1704e224683f4c34ddd441896d170ae632dd6a51d37e112da516dea644` | 1632 | `inst/references/references_0.6.0.bib` |
| `93a61487724828e2696a56bfdbf99447daa8044ceefa16fdd2f7c0c7bad3c9df` | 1449 | `inst/references/references_0.6.0_verified.ris` |
| `a620c1a9e699d3fe528c911338e80651bbbb50c335abfd312c856bb86219fee8` | 8289 | `inst/references/references_0.7.0.bib` |
| `9d3999d83709457da2d5d940187b5fb01a6c974e68679f952f0c6656bbdbc4d7` | 2105 | `inst/references/references_0.7.0_verified.ris` |
| `632b77b9129c889bed544d4063d787b0c9881b8d1889a5d07a3938511a581023` | 9173 | `inst/references/references_0.8.0.bib` |
| `3a83cd88576e9fc0b9b29e9b04b4081d583acf9c0fa08096e4ba12cfd0e8d241` | 2816 | `inst/references/references_0.8.0_verified.ris` |
| `5e6bc2077546ad05334095188981bae24214525b0b8b50eee96c3daabf90c96e` | 10236 | `inst/references/references_0.9.0.bib` |
| `47cad21d350254433d507d71ab93e2f8a8c5ecc21a88a43800cac309b3171f50` | 3723 | `inst/references/references_0.9.0_verified.ris` |
| `a9ab38a9bea92ca787eeebb4e6cccd328a9ed2c8c25a6c01a9e870ea23173e29` | 10959 | `inst/references/references_1.0.0.bib` |
| `c048bffc67a244ed8254fcae71571c12778b90b5d57af206d780294533c4fd12` | 4313 | `inst/references/references_1.0.0_verified.ris` |
| `0400c31932e1f3208b41280905a9a2f8a8c4be2badb42f5542c53d26c7246ae0` | 182534 | `inst/spec/IMPLEMENTATION_SPEC_0.1.0_to_1.0.0.md` |
| `cd3c6d6cfe84cc76e607d96ea013e47ea953451724d4b5bfb4e226550c596e68` | 4234 | `inst/spec/REFERENCE_AUDIT_INITIAL.md` |
| `daf4b87354ba498eb9b3b66a6e447fde7ee44f512f90dfc22e53a82d4ea36553` | 5310 | `inst/spec/VIGNETTE_ARCHITECTURE.md` |
| `770fb2abebb021cfdead63b945677a6ebf5f96490314d743781e5ad9cbb569e4` | 2831 | `man/agriGeoStatFlow-api.Rd` |
| `f067b63ec94dccf637b01ebf5ceb831a30abd0b4561c0cd19d93d06a7fac1f0b` | 1831 | `man/agriGeoStatFlow-classes.Rd` |
| `529c5d51346edef5222332bba9c5870d31b12a1ec180efdad4182c6fe852cb24` | 718 | `man/agriGeoStatFlow-package.Rd` |
| `cf22930e09e38010457833389b4788838da19b8cbb3c17c9f33d1961a9e15745` | 3138 | `man/automation-python.Rd` |
| `8f868377aef08d0b1d87ad78737fbb3f3e8da262ffa9776b26338db3c5a9b323` | 1462 | `man/bayesian-geostatistics.Rd` |
| `f65ed85de838ebb0c970502ea12b76ddc1f8704ac02c8d87ddeb62734ef23e48` | 1997 | `man/geo-ml.Rd` |
| `962fc529ec2910ccd8cef2e7fbef19b524b4d8fea51021e770d59fe08dbe5937` | 658 | `man/gs_plot.Rd` |
| `20c2f2ae932b4c1b103dbf278d9dc5b1892ae5b715552e426ab1e141e3aa47c5` | 683 | `man/gs_report.Rd` |
| `505c64ba1f1219dd42a91affa22074fb7e9ba2fe068ac34c6829cb053edf2440` | 851 | `man/gs_reproducibility_bundle.Rd` |
| `529d7bfdc1f99cb9c87dfbd096d028e2c580e82e1000138e65c12d3f54f76103` | 686 | `man/gs_table.Rd` |
| `95561d02003352bdf54c490dff0fbb3f2b5d87c1ff6566a7e8d1e15c6e5979fc` | 567 | `man/gs_tour.Rd` |
| `4a4326dda3c694748b37b8c1253150e4ecf835455e79ea6f307a13bfd7c3723b` | 1520 | `man/spatial-resampling-simulation.Rd` |
| `21c1f7b2ae90605a869b4c729afeed298859b7b477b747179eeaa83a822ebb93` | 73 | `tests/testthat.R` |
| `0a27aba45c82c2411ed9d564ef7896c554ddd1880388eb106b4ad5290471e29b` | 303 | `tests/testthat/helper-data.R` |
| `323a813970730a48549d0d344d30c1c2866ebdc36cf74a982c170c028b087a88` | 1022 | `tests/testthat/test-3d-0.4.R` |
| `a1d07e7352be11adebc2e10856262a5f808a8baf814b840aebbdc5359d602d8d` | 1325 | `tests/testthat/test-advanced-kriging-0.3.R` |
| `1098a1ee29de21d1d0242a5563e97b7d95459d6c72c264c4a3b911628f25e6e0` | 3089 | `tests/testthat/test-automation-python-0.9.R` |
| `8c1b516316db37793891675e423cc462d448001f08b0b5416ccfd2a68639db70` | 2048 | `tests/testthat/test-bayesian-0.7.R` |
| `882047f0029e891489bdfff45021a9725892b121ca520c952cc472ef56c6c3f1` | 773 | `tests/testthat/test-classes-and-data.R` |
| `71d63dfb035abfb05a874e0e9fad8f39181c79877af6f5261bf8bead9c93135e` | 2734 | `tests/testthat/test-communication-reproducibility-1.0.R` |
| `9803b8e85f76524ed355b5bd735dd523209579f1409082771bf166dda380d711` | 460 | `tests/testthat/test-cv-engine.R` |
| `9b809a033db087cb7a82b94786b42ba324ce8a8c6518d463ce287ca2ad0d357e` | 565 | `tests/testthat/test-decluster-detrend.R` |
| `ba83e49e5bc04039f7d4bdc0179c358bcf1fa3c27de917825c7c3e07176ba0cf` | 783 | `tests/testthat/test-deterministic.R` |
| `2ba908da2ff3f9973a9d5caed20be95a5800b1bd920da1e48c17424ec4168899` | 3775 | `tests/testthat/test-geo-ml-0.8.R` |
| `aee0c07c995d22770612d7a760dfd716454bba37c94daccf0e156c1d52d60947` | 1241 | `tests/testthat/test-multivariate-0.3.R` |
| `d74daf528c4675e6d1507919af817654c8d590a4fe42631ded7b4ca7226e7564` | 1643 | `tests/testthat/test-resampling-simulation-0.6.R` |
| `b9ad435ab166ab33722bd58da51d93d7b6ec1768efea8ad55105b68f67e7b126` | 2245 | `tests/testthat/test-sampling-0.3.R` |
| `f29553f2de2e5a0e26ac2ac84985b518efd98a2e75a91cc53ccf3b6975607978` | 1390 | `tests/testthat/test-spatiotemporal-0.5.R` |
| `f02636a90fab56a66e4c23d0ab954f6570352547529ddf571f22b8f6e08e00a1` | 1277 | `tests/testthat/test-transform.R` |
| `1623d66cce59a559df96294107e19e855ea9642475a2adff45a80607175c24f7` | 838 | `tests/testthat/test-validation.R` |
| `1c0282e85cf95e3dbf4f963e6f72a265a84c138e20495a02dfcf850bfff4189c` | 1401 | `tests/testthat/test-variogram-kriging.R` |
| `d3f18408f985c6ffe4ad3c5b791c2e66700ea0e698601685b3ff212eb0e6b031` | 895 | `tools/check_vignette_lengths.R` |
| `65146a2ef17b835b393b60d164e9bb5bd1ce61e0fed19298ab56225fd9ac9af4` | 6534 | `tools/static_audit.py` |
| `024377afdf2e11a1ee8f2a5de559661dee87d7e7466ff26fd125e6b88e380ee5` | 7468 | `tools/static_audit_0.6.0.py` |
| `ef1220a96ccd0145ddbf627410d460bc396bc3f8c7c142d0408f3d08cf78b1d1` | 9506 | `tools/static_audit_0.7.0.py` |
| `9112bd987a580a18931a56e3dc64f23989a4a90b13dd959161e52e7fe1b8a023` | 9780 | `tools/static_audit_0.8.0.py` |
| `42f68ae356cf8171114915c17b33a38f622847fc8e4f09f7be42e7b44d96f94f` | 5899 | `tools/static_audit_1.0.0.py` |
| `fee0ecb570ecb2aa1eec1168bebdec9f26751e35a7011a28ff0ef8be707e6f3b` | 2203 | `validation/API_FREEZE_AUDIT_1.0.0.md` |
| `3e5797785c07e81fe1f28871fe57756163558bde943ffcb2af9c9d374639868d` | 2848 | `validation/NUMERICAL_VALIDATION_0.1.0.md` |
| `227090d116fe3d5204e7438c5768d0b42bb735dd298fb9bbf618b57c26a1f528` | 2249 | `validation/NUMERICAL_VALIDATION_0.2.0.md` |
| `a8ab9ed44a86c6a73cb4cc686c112c5194bc2c1fd5c46492c57b1d2dadc84963` | 3219 | `validation/NUMERICAL_VALIDATION_0.3.0.md` |
| `7e589c9150e715a342274ebcb7aa30d410f7cf485bb9c51e28c2f9550935fb3a` | 3440 | `validation/NUMERICAL_VALIDATION_0.4.0.md` |
| `ba73439d434a48036eb85ff4f1119a9428db18b5fd989d3639c3e604da4a9c1e` | 1863 | `validation/NUMERICAL_VALIDATION_0.5.0.md` |
| `e2458ea1fa38eac868f0cdfeb7edb986f7df769c791f7827a98a4cd305ffba4d` | 3329 | `validation/NUMERICAL_VALIDATION_0.6.0.md` |
| `01ae775991a31f1322f122b8f12f7668fa40965610e5d36932b2fac06a18e658` | 5229 | `validation/NUMERICAL_VALIDATION_0.7.0.md` |
| `42a9c25183b52957f96c1dd6d0c91dd278465b95764732a345787ef70ca170be` | 5237 | `validation/NUMERICAL_VALIDATION_0.8.0.md` |
| `21e693a861148e44a463e4e70673084e559e1869036ebbcd7fa4b1065e7a05da` | 4509 | `validation/NUMERICAL_VALIDATION_0.9.0.md` |
| `f8c31ea498bfba5e7dd218bf28c6e90eb855b204643033553c3d40133d3b6585` | 3533 | `validation/NUMERICAL_VALIDATION_1.0.0.md` |
| `8708a27c69b9eddc1a5a2f3bf18aa28f0047d61e5d754b49acd3f1bdc76d3fdc` | 3980 | `validation/REFERENCE_AUDIT_0.1.0.md` |
| `a85b0ceccab7cbe0e222f5c6848d1e2d136dff68d3085d6d1304c2509eed8068` | 3016 | `validation/REFERENCE_AUDIT_0.2.0.md` |
| `8afae426d23d793d84132fb431409dd1dd9924dc686e2d7efd72cdade3b7f20f` | 3006 | `validation/REFERENCE_AUDIT_0.3.0.md` |
| `fcb79a41ce3d8df1da800ee51590a70d4747d1a6b622a26e94ec45f5d93a4530` | 4830 | `validation/REFERENCE_AUDIT_0.4.0.md` |
| `dee842449a867e137ad54527e62eff3788eb20ed7711dccfa79f7c6f5c8b98d8` | 2119 | `validation/REFERENCE_AUDIT_0.5.0.md` |
| `deffe78c559e16f315c238b0e87c722fed0120406e536ace65c02b64cd5382ec` | 3108 | `validation/REFERENCE_AUDIT_0.6.0.md` |
| `645163860f8ec314a7826001c91091a2bda425a69a462bc40e87354925eab8cf` | 5279 | `validation/REFERENCE_AUDIT_0.7.0.md` |
| `56191ab43f8bbfdfdde39765829b3c813cf83fa5ba249a29f740a9de67774c7e` | 3927 | `validation/REFERENCE_AUDIT_0.8.0.md` |
| `4ba7451d978413684ea9b494f0a361ada20c4313a8f154d120df1a0b8721b242` | 5798 | `validation/REFERENCE_AUDIT_0.9.0.md` |
| `9e454e65fa42f2604dc6ea3915df3c7b4bbaf963c7833622db76331fc484cf90` | 2630 | `validation/REFERENCE_AUDIT_1.0.0.md` |
| `93511343cb99716904f1fee820d01e890a579f4e8cd9856ad8a51d65298b9a04` | 4145 | `validation/STATIC_VALIDATION_0.1.0.md` |
| `0fd7b1840ec546c01fc73d9b7ecdfe90ed8a2ef38f01846831c5e70ee3232ecd` | 1105 | `validation/STATIC_VALIDATION_0.2.0.md` |
| `3eb4578992d252b70cf2abb6b56a938b5047ee069ba26a54cdb19e17afb68192` | 1261 | `validation/STATIC_VALIDATION_0.3.0.md` |
| `c038746e2b1870fc18082519b94fdb2562e01e3529a2679eb44d506de47ce366` | 1372 | `validation/STATIC_VALIDATION_0.5.0.md` |
| `eb217634ad490b4b78484500f0799480e6553c48f71b9719c0de9d4b2f358fc5` | 1259 | `validation/STATIC_VALIDATION_0.6.0.md` |
| `1b6994708a122a5600adf644105279fb443bfc2c3b8683861416777b9115f9d2` | 1907 | `validation/STATIC_VALIDATION_0.7.0.md` |
| `1de5573a41782244d860b6d92bc156005d123cc1397ac4611ea45e999f7f2b36` | 1959 | `validation/STATIC_VALIDATION_0.8.0.md` |
| `e12dfe8cd9af0438068ca9f19b78c94039e96857b5e03fd2ddb9c2daacadc344` | 8549 | `validation/STATIC_VALIDATION_0.9.0.md` |
| `201510176e2b8188068c5ba01ae10bb03f99ebddcd79597049ff90beacc587f2` | 7587 | `validation/STATIC_VALIDATION_1.0.0.md` |
| `afbcda88e689fafbc96c08a7f3d6895b0768cd16de0bdadd0637b3091b3ee860` | 1674 | `validation/VIGNETTE_LENGTH_AUDIT_0.1.0.md` |
| `17b45f1fe5b95e8a925516218e1a8df9fff44a238c40b7900c199b5e9f3dbaa6` | 828 | `validation/VIGNETTE_LENGTH_AUDIT_0.2.0.md` |
| `53b18b7a387ecccd13ba735cb762bec6eef3c70a1c8c218943a26ab1b646e007` | 956 | `validation/VIGNETTE_LENGTH_AUDIT_0.3.0.md` |
| `b3907dcc02f0062d6c9bc79bca738823722ef9ec752d21ac7b8645b401064195` | 1015 | `validation/VIGNETTE_LENGTH_AUDIT_0.4.0.md` |
| `3b8ff904031fd9733226ae5457d484772bb3ee60176aaf2bfdf718b098ee533e` | 987 | `validation/VIGNETTE_LENGTH_AUDIT_0.5.0.md` |
| `b75809c8d66c153883e945c163e40314fc85207ba23e7d98b170dc03c2b13489` | 1159 | `validation/VIGNETTE_LENGTH_AUDIT_0.6.0.md` |
| `3fa6d8c3440a36e7c9a5d58023b86c9e64a868250fdff3398fa77f96da270549` | 1232 | `validation/VIGNETTE_LENGTH_AUDIT_0.7.0.md` |
| `6470bd2a647a41c846a97f608d24dec9727420a2c4099bf9b1edd30f3e6082e0` | 1291 | `validation/VIGNETTE_LENGTH_AUDIT_0.8.0.md` |
| `1d1141e8b81f743086d111873724f29835b77e6977c19a665cc4487b59e776a5` | 1620 | `validation/VIGNETTE_LENGTH_AUDIT_0.9.0.md` |
| `ee2c5923cf4654b6d4c0a28db0a283183b58c42f335f763a7b550ea6dd2fe01e` | 1494 | `validation/VIGNETTE_LENGTH_AUDIT_1.0.0.md` |
| `b7e81f105fbfc121ca46123bd08dd1baf1a795815ad7ccba5d6fa3c62fde55cb` | 6345 | `validation/WINDOWS_LOCAL_VALIDATION_0.1.0.md` |
| `e155b92932ef8bcee9e36fc1d48f4f285732ae087cde959095ac28d81895cc9e` | 6268 | `validation/WINDOWS_LOCAL_VALIDATION_0.2.0.md` |
| `0976f07a1ef17b3bdad323804a5e58e5e353d7133e3062d3605a45e4ee414b84` | 10763 | `validation/WINDOWS_LOCAL_VALIDATION_0.3.0.md` |
| `a63e1f338aa4ae24f3c8d4ced26c6584dfe08d4f69112b9a212c48677e467359` | 6158 | `validation/WINDOWS_LOCAL_VALIDATION_0.4.0.md` |
| `604c770a8da9b70f6ccc634d290dffff62cdc4d7191d61e76513bcba22407df4` | 2646 | `validation/WINDOWS_LOCAL_VALIDATION_0.5.0.md` |
| `f8a905ce16b02ecdef74a97e2d9ed001bc0f633370a53950e949862749ed2a52` | 4122 | `validation/WINDOWS_LOCAL_VALIDATION_0.6.0.md` |
| `1e8e858919ce29c3b3b8d327a8b6a5b0f53cbb6d840fa246c115ce83e9399717` | 6289 | `validation/WINDOWS_LOCAL_VALIDATION_0.7.0.md` |
| `dac3e57cb999f9fb7ada303b0350918dff829aec7de7bde18c428f5abe9c7c85` | 6300 | `validation/WINDOWS_LOCAL_VALIDATION_0.8.0.md` |
| `b43bb47c20ee8719acc24c96985ffa3cd659805c3804148a80c1c1b6cb99e8b2` | 8136 | `validation/WINDOWS_LOCAL_VALIDATION_0.9.0.md` |
| `b5d3da0146144b0a8a6abb5457f08bfd708c34f129fe2ded79af7901414967f4` | 7792 | `validation/WINDOWS_LOCAL_VALIDATION_1.0.0.md` |
| `baf38f9e561b4183f1da77fe69ddd238a562f4414917da95c24e24ca7f5f6d9f` | 1191 | `validation/run_numerical_validation_0.1.0.R` |
| `38c2cd45046c422ffa49fa3420f47edae314742b9a1b89c9f33d34f4425d89e8` | 4659 | `validation/run_numerical_validation_0.2.0.R` |
| `781c76c6a36cfdf959352bf434adc41f29fb298ad25b1f03cd136dd8184f1907` | 7566 | `validation/run_numerical_validation_0.3.0.R` |
| `393a3ef3382e2146364ce522dad322ff83e7d1b907386f54c44458e345583ff8` | 7273 | `validation/run_numerical_validation_0.4.0.R` |
| `3b2b784c51bb41805d932272580136f098f7c818cfcf25086a26c14a0d1900b3` | 3079 | `validation/run_numerical_validation_0.5.0.R` |
| `bcbe49c57526716efbcaa4f78bead296e6dbc73bf2ddead3481524c58dce1ca9` | 3016 | `validation/run_numerical_validation_0.6.0.R` |
| `423abafc902a6d642d2c2987185d9b0448949074503a99a6a9c242a56ddce78e` | 6046 | `validation/run_numerical_validation_0.7.0.R` |
| `3915f675cde1c405512d37852ac5271c74adce7e54ae7121fc840e4eee377bfa` | 5129 | `validation/run_numerical_validation_0.8.0.R` |
| `111effe0f0c80d9f97c77269efe0f45573eeba3b860f62c8788e8758cb0df01b` | 5327 | `validation/run_numerical_validation_0.9.0.R` |
| `4d40a41fe6357ad43ffb0de99b715547a7b67c9ac86a20b0a229f989f44988e5` | 3631 | `validation/run_numerical_validation_1.0.0.R` |
| `48bd94fd0f52ed2923613b44844e2a5b891b511dbcc0309522cb07c602f340e6` | 5378 | `validation/run_static_audit_0.9.0.py` |
| `42f68ae356cf8171114915c17b33a38f622847fc8e4f09f7be42e7b44d96f94f` | 5899 | `validation/run_static_audit_1.0.0.py` |
| `2d3cd436882709385c3429a6c1480e8ec5cc9ba68751e065882f9b5ed358380d` | 6556 | `validation/static_audit_0.9.0.log` |
| `89bc77bc973e3c05e1d98f556d4380b3aeeab93eefde0337c7bee62c40606eb9` | 6361 | `validation/static_audit_1.0.0.log` |
| `28e5558ebdd0ebc3ba075e806355dbcdff8a6d37f041236c896cc4a9e1f30628` | 69980 | `vignettes/v00-foundations-to-advanced-tutorial.Rmd` |
| `7ec151796625f3c726c038b8585f0825f65292dd11844054f254426d6d79d264` | 34210 | `vignettes/v01-data-geometry-crs-units.Rmd` |
| `4c5abe2ef21a1eab217611713abf8903777fabf4566619070b795d0026085163` | 34361 | `vignettes/v02-esda-and-spatial-structure.Rmd` |
| `d0f617ce0fa31e0f5b2eb5e28a2736610a5a34f13b7852b9110b4185cddec7bf` | 34423 | `vignettes/v03-variography-basic-to-advanced.Rmd` |
| `b9bdb00122a3b84d8740c337405e3442e2d4fec1b6d6d98f6f98aecda5c64560` | 36535 | `vignettes/v04-deterministic-and-classical-kriging.Rmd` |
| `7f0e7dd1796c8787aa7f69f8e9e982e0cadf379132d6fdfa00eab9725999e592` | 35072 | `vignettes/v05-transformations-declustering-detrending.Rmd` |
| `2e18cba3948dcdb0711e204ea9d3ab6bac1649f023142f9e06750e8eba57dd95` | 34812 | `vignettes/v06-validation-comparison-neighborhoods.Rmd` |
| `9f4e5157008557516d7389b95f17bdd8075b042ae206159bebbdd131d035580a` | 34764 | `vignettes/v07-spatial-sampling-design.Rmd` |
| `9fe98f4a9644bddd269222e7f0a3c40a839bd01a4d76f31bf237b47985dddc1a` | 34747 | `vignettes/v08-multivariate-advanced-kriging.Rmd` |
| `0b302df60fb77a8d7b0a989ff99fe520ce447ce65c2d7e09d6cc9feb5f86d12f` | 33123 | `vignettes/v09-soil-geostatistics-3d.Rmd` |
| `2fd8260cde66b54824ddb42fbf0d892ec6b9276f98e6b2db69c8ec79f163a95d` | 35446 | `vignettes/v10-spatiotemporal-geostatistics.Rmd` |
| `2a4992029761ffcfdeca97fff7346a04afab086d3165e548a88a25ef939db1a0` | 37414 | `vignettes/v11-simulation-resampling-uncertainty.Rmd` |
| `48a2e0b7c781b0bc1a36c343b3c1730e9f518088f6ef5cda874edeba398577f3` | 39346 | `vignettes/v12-bayesian-model-based-geostatistics.Rmd` |
| `4364e008f64ad5e4fae30f0c5388e8aa5c830bd781f2bce14294ff01d69bbe41` | 33666 | `vignettes/v13-geo-machine-learning.Rmd` |
| `c21d82d14af4ca7cb7d941a462c606e7120db2a047c25f4ced021890d1a6f5c5` | 34106 | `vignettes/v14-automation-python-provenance.Rmd` |
| `537f894a61490214adcb332ff5b739d2905e2ae4a1fcce2f746a0b15b1abbe5d` | 34124 | `vignettes/v15-publication-reproducibility-teaching.Rmd` |
| `2511fc6eea7d8bc0c96b0db7192dfe18fb6efacf85818f1270dc480ff1a39500` | 39605 | `vignettes/v98-api-example-catalog.Rmd` |

## Aggregate digest reproduction

Equivalent shell procedure from the package root (excluding this manifest):

```bash
find . -type f ! -name 'FREEZE_MANIFEST_1.0.0.md' -printf '%P\n' | LC_ALL=C sort | while IFS= read -r f; do printf '%s  %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f"; done | sha256sum
```
