# agriGeoStatFlow: Initial Reference Metadata Audit

**Purpose:** record the first double-verification gate for references already used by the formal implementation specification.  
**Rule:** no bibliographic record is accepted from memory alone. Title, authorship, year, journal/book, volume/issue/pages/article number and DOI are checked against two independent metadata surfaces whenever those fields exist.

| # | Reference | DOI | Verification A | Verification B | Status |
|---:|---|---|---|---|---|
| 1 | Pebesma, E.J. (2004). *Multivariable geostatistics in S: the gstat package*. Computers & Geosciences 30, 683–691. | 10.1016/j.cageo.2004.03.012 | Elsevier/ScienceDirect | official `gstat` Authors & Citation / CRAN citation | VERIFIED |
| 2 | Gräler, B., Pebesma, E., Heuvelink, G. (2016). *Spatio-Temporal Interpolation using gstat*. The R Journal 8(1), 204–218. | 10.32614/RJ-2016-014 | The R Journal article/issue | official `gstat` Authors & Citation | VERIFIED |
| 3 | Lindgren, F., Rue, H., Lindström, J. (2011). *An explicit link between Gaussian fields and Gaussian Markov random fields: the stochastic partial differential equation approach*. JRSS B 73(4), 423–498. | 10.1111/j.1467-9868.2011.00777.x | Wiley Online Library | Oxford Academic article/issue | VERIFIED |
| 4 | Minasny, B., McBratney, A.B. (2006). *A conditioned Latin hypercube method for sampling in the presence of ancillary information*. Computers & Geosciences 32(9), 1378–1388. | 10.1016/j.cageo.2005.12.009 | Elsevier/ScienceDirect | CRAN `clhs` documentation/package metadata | VERIFIED |
| 5 | Stevens, D.L. Jr., Olsen, A.R. (2004). *Spatially Balanced Sampling of Natural Resources*. Journal of the American Statistical Association 99(465), 262–278. | 10.1198/016214504000000250 | Taylor & Francis JASA | U.S. EPA HERO/archive bibliographic record | VERIFIED |
| 6 | Pantalone, F., Benedetti, R., Piersimoni, F. (2022). *Spbsampling: An R Package for Spatially Balanced Sampling*. Journal of Statistical Software 103(c02). | 10.18637/jss.v103.c02 | Journal of Statistical Software | CRAN `Spbsampling` package metadata | VERIFIED |
| 7 | Bishop, T.F.A., McBratney, A.B., Laslett, G.M. (1999). *Modelling soil attribute depth functions with equal-area quadratic smoothing splines*. Geoderma 91(1–2), 27–45. | 10.1016/S0016-7061(99)00003-8 | Elsevier/ScienceDirect | OpenAIRE + CRAN soil-depth documentation | VERIFIED |
| 8 | Chen, C., Hu, K., Li, H., Yun, A., Li, B. (2015). *Three-Dimensional Mapping of Soil Organic Carbon by Combining Kriging Method with Profile Depth Function*. PLOS ONE 10(6), e0129038. | 10.1371/journal.pone.0129038 | PLOS ONE | PubMed Central | VERIFIED |
| 9 | Helfenstein, A., Mulder, V.L., Heuvelink, G.B.M., Hack-ten Broeke, M.J.D. (2024). *Three-dimensional space and time mapping reveals soil organic matter decreases across anthropogenic landscapes in the Netherlands*. Communications Earth & Environment 5, 130. | 10.1038/s43247-024-01293-y | Springer Nature | Wageningen University & Research portal | VERIFIED |

## Implementation policy

1. The audit expands version by version.
2. A reference enters a vignette only after the same two-source check.
3. Package manuals and current engine versions are checked again immediately before each frozen release.
4. If two sources disagree, the record is marked `PENDING` and is not silently reconciled.
5. DOI normalization is case-insensitive, but the canonical form used in package metadata is stored once.
6. `.RIS` and `.bib` files are generated only from records that passed the gate.
7. The state-of-the-art vignette receives a fresh audit immediately before 1.0.0.

## Known correction retained from the audit

The canonical DOI for Gräler, Pebesma & Heuvelink (2016) is `10.32614/RJ-2016-014`.

## Initial web surfaces consulted

- Elsevier/ScienceDirect
- The R Journal
- official `gstat` pkgdown/CRAN citation metadata
- Wiley Online Library
- Oxford Academic
- Taylor & Francis
- Journal of Statistical Software
- CRAN package metadata/documentation
- PLOS ONE
- PubMed Central
- Springer Nature
- Wageningen University & Research research portal
- OpenAIRE

This file is an initial audit artifact, not the final 1.0.0 bibliography.
