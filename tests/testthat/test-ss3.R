# Stock Synthesis path (mutton snapper, SEDAR 79): the age decomposition adds
# back up to the model's own totals, and the regional shares are applied as
# configured.

cfg <- load_config(repo_root)
ss_ids <- cfg$species$species_id[cfg$species$model == "SS3" & cfg$species$include]

test_that("there is at least one included Stock Synthesis species", {
  expect_true(length(ss_ids) >= 1)
})

for (id in ss_ids) {
  sp <- cfg$species[cfg$species$species_id == id, ]
  r <- process_species(id, cfg)
  rpt <- read_ss3_report(file.path(cfg$settings$data_dir, sp$file))
  shares <- cfg$region_shares

  test_that(paste(id, "- catch and biomass at age add back up to the model totals"), {
    d <- check_max_rel_diff(r$checks)
    expect_true(all(d < 1e-3), info = paste(names(d), signif(d, 3), collapse = ", "))
  })

  test_that(paste(id, "- biomass is mid-year biomass at age times the biomass share"), {
    mid <- rpt$batage[rpt$batage$`Beg/Mid` == "M" & rpt$batage$Era == "TIME", ]
    b <- tapply(rowSums(mid[, as.character(0:rpt$accuage)]), mid$Yr, sum)
    expect_equal(as.numeric(rowSums(r$B)), as.numeric(b[rownames(r$B)]) * region_share(shares, id, "biomass"), tolerance = 1e-8)
  })

  test_that(paste(id, "- each fleet's landings are its retained catch times its share"), {
    ts <- rpt$timeseries[rpt$timeseries$Era == "TIME", ]
    for (f in cfg$fleets$bam_fleet[cfg$fleets$species_id == id]) {
      fid <- rpt$fleet_ID[rpt$FleetNames == f]
      want <- sum(ts[[paste0("retain(B):_", fid)]]) * region_share(shares, id, f)
      got <- sum(r$catch_fleet$catch_mt[r$catch_fleet$bam_fleet == f & r$catch_fleet$catch_type == "landings"])
      expect_equal(got, want, tolerance = 1e-8, info = f)
    }
  })

  test_that(paste(id, "- outputs are complete and plausible"), {
    expect_true(all(is.finite(r$B)) && all(r$B > 0))
    expect_true(all(is.finite(r$F)) && all(r$F >= 0))
    expect_true(all(is.finite(r$M)) && all(r$M > 0))
    expect_equal(r$stanza_lengths$age_start, sp$stanza_ages[[1]])
    expect_true(all(is.finite(r$alt_m$M_wtavg_yr_scaled)))
    expect_true(nrow(r$indices) > 0)
    expect_false(any(is.na(r$index_summary$cv)))
    expect_true(!is.null(r$ecopath) && "total" %in% r$ecopath$stanza)
  })
}

test_that("mutton snapper region shares match the FOSS landings file for their stated years", {
  sh <- cfg$region_shares[cfg$region_shares$species_id == "MUTSN", ]
  yy <- as.integer(strsplit(sh$years[sh$component == "biomass"], "-")[[1]])
  s <- foss_region_shares(file.path(repo_root, "data/glf_atl_landings/FOSS_landings_mutton_snapper.csv"), yy[1]:yy[2])
  expect_equal(sh$share[sh$component == "biomass"], round(s$share[s$collection == "All"], 4))
  expect_equal(sh$share[sh$component == "COM_LL"], round(s$share[s$collection == "Commercial"], 4))
  expect_equal(sh$share[sh$component == "COM_OTHER"], round(s$share[s$collection == "Commercial"], 4))
})

test_that("region_share defaults to 1 when a species has no shares", {
  expect_equal(region_share(cfg$region_shares, "BSB", "biomass"), 1)
})
