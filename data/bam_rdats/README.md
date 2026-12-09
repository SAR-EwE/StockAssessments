# BAM assessment output files (`.rdat`)

Output files from the Beaufort Assessment Model (BAM) for South Atlantic SEDAR
stock assessments. Each `.rdat` is a text file written with R's `dput()` and is
read with `dget()`.

These are copies of the files in the OneDrive folder
`SAR EwE UF/BAM2EwE/BAM rdats/`, copied 2026-11-05 (checksums verified).
Older versions superseded by updates (SEDAR 56 black sea bass, SEDAR 41 gray
triggerfish, non-FES SEDAR 53 red grouper, SEDAR 73 red snapper, non-FES
SEDAR 55 vermilion snapper) are not in the repo and stay on OneDrive under
`old BAM files/`.

| File | Species (`info$species` in file) | SEDAR | Model years | Ages | Used in EwE |
|---|---|---|---|---|---|
| `BSB_SEDAR76.rdat` | Black sea bass | 76 | 1978–2021 | 0–11 | yes |
| `BTLF_SEDAR50.rdat` | SA Blueline Tilefish | 50 | 1970–2015 | 1–20 | no |
| `GAG_SEDAR71.rdat` | SA Gag Grouper | 71 | 1962–2019 | 1–16 | yes |
| `GAJ_SEDAR59.rdat` | SA Greater Amberjack | 59 | 1980–2017 | 1–10 | yes |
| `GTF_SEDAR82.rdat` | SA gray triggerfish | 82 | 1982–2021 | 1–8 | yes |
| `GTLF_SEDAR89.rdat` | Tilefish (golden tilefish) | 89 | 1972–2022 | 1–20 | yes (replaced SEDAR 66, 2026-12-09) |
| `RGRP_SEDAR53_FESupdate.rdat` | SA Red Grouper | 53, FES update | 1976–2015 | 1–16 | yes |
| `RPGY_SEDAR60.rdat` | Red Porgy | 60 | 1972–2017 | 1–14 | yes |
| `RSN_SEDAR73_update.rdat` | SA Red Snapper | 73 update | 1950–2023 | 1–20 | yes |
| `SCMP_SEDAR68.rdat` | **SA Red Grouper** (mislabeled; this is scamp) | 68 | 1969–2017 | 1–20 | no |
| `SMACK_SEDAR78.rdat` | SA Spanish Mackerel | 78 | 1986–2020 | 0–10 | yes (added 2026-12-09) |
| `SNWY_SEDAR36_update.rdat` | SA Snowy Grouper | 36 update | 1974–2018 | 1–25 | yes |
| `VSN_SEDAR55_FESupdate.rdat` | SA Vermilion Snapper | 55, FES update | 1946–2016 | 1–12 | yes |

To add or replace an rdat, follow "Updating to a new assessment" in the main
README, then update the table below.

## Provisional

| File | Species | SEDAR | Model years | Ages | Status |
|---|---|---|---|---|---|
| `KMACK_SEDAR38_update.rep` | South Atlantic king mackerel | 38 update (2020) | 1900–2017 | 0–11+ | In the pipeline as `SS3_REP`. **Provisional; will be replaced.** See below |

`GTLF_SEDAR89.rdat` has no `wgt.mt` column; weight in mt is taken as
`wgt.klb` × 0.453592.

Mutton snapper (SEDAR 79) Stock Synthesis output is in `../SS_output/MUTSN_SEDAR79/`.
The pipeline uses the base model (`BaseModel_SRFS`), cut to the South
Atlantic with `config/region_shares.csv`. The sensitivity run
(`Sensitivity_Run_MRIP_origFES`) is kept for reference. `covar.sso` files are
not kept in git.

### King mackerel: provisional

`KMACK_SEDAR38_update.rep` is not an rdat. It is the short report that Stock
Synthesis 3.24 writes beside `Report.sso`, from the SEDAR 38 update base model.
It has spawning biomass, recruitment, F by fleet and selectivity, but no
at-age tables. The pipeline rebuilds numbers at age from it plus the
assessment report's life history (`R/read_ss3_rep.R`, with parameters in
`config/provisional/KMACK_SEDAR38_update.yml`). The original prototype is
`docs/kmack_rebuild_prototype.R`, and the method, assumptions and checks are
in `docs/kmack_sedar38_update.html`. Rebuilt SSB is 0.91–0.93 of
the reported values, and fleet landings match poorly after 1990.

Use it only for **provisional inputs to build out the EwE model**. It will be
replaced when the full model output (`Report.sso`, or the files to rerun the
model) is available. Its EwE stanzas are age 0 and 1+
(`ewe_stanza_ages = "0,1"`).

## Notes

- **Scamp:** the species name stored in `SCMP_SEDAR68.rdat` is
  "SA Red Grouper". Code must identify species by file name, never by
  `info$species`.
- **Mutton snapper:** the old SEDAR 15A update file (ASAP3 output) is not in
  the repo. SEDAR 79 Stock Synthesis output is in `../SS_output/` (above).
- **Units differ between assessments** (gutted vs. whole weight, `1000 lb` vs.
  metric tons, and different spawning-output units). See `info$units.*` in each
  file, or `tests/baseline/BAM list.csv`.
- The files are stored byte-for-byte (`*.rdat -text -diff` in
  `.gitattributes`), keeping their original CRLF line endings.

## Citations

TODO: add the full SEDAR report citation (and the update/FES report, where
one applies) for each file.
